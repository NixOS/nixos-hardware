{
  config,
  lib,
  pkgs,
  ...
}:

# Reliable reboot for the MT7988.
#
# WHY
# ---
# PSCI SYSTEM_RESET works on this board: mtk_plat_system_reset() sets
# WDT_SWSYSRST_EN before WDT_SWRST (see ./patches/), and hardware confirms the
# SoC resets and returns.  What is unreliable is the kernel's route to it --
# the request is sometimes never carried out and the box needs the cord pulled.
#
# So /dev/reboot lets a unit issue exactly that call, at the one safe moment in
# shutdown.
#
# WHAT THIS DEVICE CAN EXPRESS
# ----------------------------
# /dev/reboot accepts SYSTEM_RESET / SYSTEM_OFF and nothing else: no function
# number, no arguments.  It cannot express an arbitrary SMC, so installing it
# adds no attack surface beyond the reboot(2) syscall that already exists --
# which is why it is the only SMC-adjacent device this module ships.
#
# (A diagnostic /dev/smc that forwarded a caller-chosen function id and six
# arguments to BL31 was removed before submission: MediaTek's SIP range is
# dispatched by BL31 without validation and its handlers reach eFuses, devapc
# and secure-boot state, so a wrong call can brick the SoC permanently.  It is
# a debugging primitive, not a hardware-quirk workaround, and does not belong
# in a profile that users are expected to enable and keep.)
#
# SSD SAFETY (reboot device)
# --------------------------
#   after  = [ "umount.target" "final.target" ]
#   before = [ "systemd-reboot.service" ]
#
# systemd-reboot.service itself runs After=shutdown.target umount.target
# final.target.  Both have completed by the time this unit runs, so every
# filesystem is unmounted or read-only and sync(2) has happened -- cutting the
# SoC here cannot lose writes.  Ordering this any earlier (e.g. at
# shutdown.target) would reset a mounted, dirty btrfs and is NOT safe.
#
# SCOPE: reboot only.  PSCI SYSTEM_OFF is a panic() stub in this ATF
#
#     static void __dead2 mtk_plat_system_off(void)
#     {
#             ERROR("MTK System Off: operation not handled.\n");
#             panic();
#     }
#
# so `poweroff` still needs BL31 to drive the PMIC; userspace cannot fix it.
# The unit is bound to reboot.target only, so poweroff is left alone rather
# than silently turned into a reboot.
let
  cfg = config.hardware.bananapi.bpi-r4-pro;
  kernel = config.boot.kernelPackages.kernel;

  # KBUILD's ARCH name for the kernels this profile supports.  Only arm64 is
  # meaningful here (the board is aarch64-only); anything else is a mistake we
  # want to see at eval time rather than as a confusing missing-Makefile error.
  kernelArch =
    if kernel.stdenv.hostPlatform.isAarch64 then
      "arm64"
    else
      throw "bananapi/bpi-r4-pro: the board kernel must be arm64, got ${kernel.stdenv.hostPlatform.system}";

  moduleVersion = "1";

  # Sources only: *.nix must not end up inside the module build tree.
  src = pkgs.runCommandLocal "bpi-r4-pro-smc-src" { } ''
    mkdir -p $out
    cp ${./dev_reboot.c} $out/dev_reboot.c
    cp ${./rebootctl.c} $out/rebootctl.c
    cp ${./Makefile} $out/Makefile
  '';

  buildIt =
    pname: tools: extra:
    pkgs.stdenv.mkDerivation ({
      inherit pname src;
      version = moduleVersion;

      # The module is built by KBUILD, which on a cross build must be told the
      # target ARCH (it otherwise defaults to the build machine's, and then
      # looks for arch/x86/Makefile inside an arm64 kernel) and the toolchain
      # prefix. `targetPrefix` is empty on a native aarch64 host, so one command
      # works for both.
      nativeBuildInputs = [
        # Build-side tools: they run on the build machine, so take them from
        # buildPackages (an aarch64 `make`/`pahole` would only run under
        # emulation during a cross build).
        pkgs.buildPackages.gnumake
        pkgs.buildPackages.binutils
        # The board kernel is built with DEBUG_INFO_BTF, so kbuild's
        # Makefile.modfinal runs `pahole` to generate BTF for this out-of-tree
        # module (BTF [M] dev_reboot.ko).  Without it the module build dies:
        #   sh: line 1: pahole: command not found
        #   Makefile.modfinal:57: dev_reboot.ko] Error 127
        # which failed dev_reboot -> linux-6.18.55-modules -> the whole closure.
        pkgs.buildPackages.pahole
        # nixpkgs 26.11 signs modules with kmodigest (`cmd_sign` in
        # common-flags.nix) and `build.nix` concatenates each module's
        # `<module>.ko.cer` into the tree's modules.cer:
        #   sed 's/$/\.cer/' modules.order | xargs cat > modules.cer
        # An out-of-tree module built here is in modules.order but kbuild never
        # ran cmd_sign for it, so the concatenation fails with
        #   cat: kernel/drivers/misc/dev_reboot.ko.cer: No such file or directory
        # and the whole linux-*-modules derivation dies (exit 123). Generate the
        # same certificate here and install it beside the .ko.
        pkgs.buildPackages.kmodigest
      ];

      buildPhase = ''
        runHook preBuild
        make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
          ARCH=${kernelArch} \
          CROSS_COMPILE=${pkgs.stdenv.cc.targetPrefix} \
          M=$PWD ${pname}.ko
        # The userspace tools are NOT kernel modules and the kbuild Makefile
        # (obj-m only) never produces them.  Compile them here with the stdenv
        # toolchain; without this the install below failed with
        #   install: cannot stat 'rebootctl'
        # which broke the whole s-nodus closure on the kernel-modules chain.
        ${lib.concatMapStringsSep "\n" (t: ''
          $CC -O2 -Wall -o ${t} ${t}.c
        '') tools}
        # Emit the per-module kmodigest certificate (dev_reboot.ko.cer) that the
        # kernel-modules merge expects for every module in modules.order.
        kmodigest ${pname}.ko
        runHook postBuild
      '';

      installPhase = ''
        runHook preInstall
        install -Dm644 ${pname}.ko \
          $out/lib/modules/${kernel.modDirVersion}/kernel/drivers/misc/${pname}.ko
        install -Dm644 ${pname}.ko.cer \
          $out/lib/modules/${kernel.modDirVersion}/kernel/drivers/misc/${pname}.ko.cer
        ${extra}
        runHook postInstall
      '';
    });

  # Restricted: no arguments, two verb choices.  Safe to install permanently.
  devReboot = buildIt "dev_reboot" [ "rebootctl" ] ''
    install -Dm755 rebootctl $out/bin/rebootctl
  '';
in
{
  options.hardware.bananapi.bpi-r4-pro = {
    # Restoring a dead board is a hands-on job, so this stays opt-in.
    smcReboot.enable = lib.mkEnableOption ''
      the /dev/reboot device and a shutdown unit that resets the MT7988 via PSCI
      instead of relying on the kernel's own reset path
    '';
  };

  config = lib.mkIf cfg.enable (
    lib.mkIf cfg.smcReboot.enable {
      boot.extraModulePackages = [ devReboot ];
      boot.kernelModules = [ "dev_reboot" ];

      systemd.services.mt7988-smc-reboot = {
        description = "Reset the MT7988 via BL31 after filesystems are down";
        wantedBy = [ "reboot.target" ];
        after = [
          "umount.target"
          "final.target"
        ];
        before = [ "systemd-reboot.service" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${devReboot}/bin/rebootctl reset";
          # The SMC does not return on success; if it does, do not hold up the
          # normal path for long.
          TimeoutStartSec = "20s";
        };
      };
    }
  );
}

{
  config,
  lib,
  modulesPath,
  pkgs,
  ...
}:

let
  dt = config.hardware.deviceTree;
in
{
  imports = [
    "${modulesPath}/profiles/base.nix"
    "${modulesPath}/installer/sd-card/sd-image.nix"
    ./default.nix
  ];

  hardware.enableAllHardware = lib.mkForce false;
  boot.supportedFilesystems.zfs = lib.mkForce false;

  fileSystems."/" = lib.mkForce {
    device = "/dev/disk/by-partlabel/nixos-rootfs";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  image.fileName = "${config.image.baseName}-milkv-titan.img";

  sdImage = {
    expandOnBoot = true;
    firmwarePartitionOffset = 1;
    firmwarePartitionName = "ESP";
    firmwareSize = 512;

    populateFirmwareCommands =
      let
        systemdBoot = "${pkgs.systemd}/lib/systemd/boot/efi/systemd-bootriscv64.efi";
        kernel = "${config.system.build.kernel}/${config.system.boot.loader.kernelFile}";
        initrd = "${config.system.build.initialRamdisk}/${config.system.boot.loader.initrdFile}";
        kernelParams = lib.concatStringsSep " " config.boot.kernelParams;
      in
      ''
        mkdir -p firmware/EFI/BOOT firmware/EFI/systemd firmware/EFI/nixos
        mkdir -p firmware/loader/entries

        cp ${systemdBoot} firmware/EFI/BOOT/BOOTRISCV64.EFI
        cp ${systemdBoot} firmware/EFI/systemd/systemd-bootriscv64.efi

        cp ${kernel} firmware/EFI/nixos/kernel.efi
        cp ${initrd} firmware/EFI/nixos/initrd
      ''
      + lib.optionalString dt.enable ''
        cp ${dt.package}/${dt.name} firmware/EFI/nixos/milkv-titan.dtb
      ''
      + ''
        cat > firmware/loader/loader.conf <<EOF
        default nixos
        timeout 3
        console-mode auto
        EOF

        cat > firmware/loader/entries/nixos.conf <<EOF
        title NixOS
        linux /EFI/nixos/kernel.efi
        initrd /EFI/nixos/initrd
        ${lib.optionalString dt.enable "devicetree /EFI/nixos/milkv-titan.dtb"}
        options init=${config.system.build.toplevel}/init ${kernelParams}
        EOF

        cat > firmware/startup.nsh <<EOF
        @echo -off
        for %i in 0 1 2 3 4 5
          if exist FS%i:\EFI\BOOT\BOOTRISCV64.EFI then
            FS%i:\EFI\BOOT\BOOTRISCV64.EFI
          endif
        endfor
        EOF
      '';
    populateRootCommands = "";

    postBuildCommands = ''
      eval $(${pkgs.buildPackages.util-linux}/bin/partx $img -o START,SECTORS --nr 1 --pairs)
      ESP_START=$START
      ESP_SECTORS=$SECTORS
      eval $(${pkgs.buildPackages.util-linux}/bin/partx $img -o START,SECTORS --nr 2 --pairs)
      ROOTFS_START=$START
      ROOTFS_SECTORS=$SECTORS

      truncate -s '+2M' $img

      ${pkgs.buildPackages.util-linux}/bin/sfdisk $img <<EOF
          label: gpt
          unit: sectors
          sector-size: 512

          start=$ESP_START,    size=$ESP_SECTORS,    name="ESP",          type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B
          start=$ROOTFS_START, size=$ROOTFS_SECTORS, name="nixos-rootfs", type=0FC63DAF-8483-4772-8E79-3D69D8477DE4
      EOF
    '';
  };
}

{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../../../common/cpu/intel/comet-lake
    ../../../common/gpu/nvidia/prime.nix
    ../../../common/gpu/nvidia/turing
    ../../../common/pc/laptop
    ../../../common/pc/ssd
  ];

  hardware.nvidia = {
    # Saves the dGPU state across suspend and hibernation; without it, resume freezes.
    powerManagement.enable = lib.mkDefault true;

    prime = {
      # All external outputs (DP-1 to DP-4) are wired to the NVIDIA GPU, only the internal panel
      # (eDP-1) to the iGPU. Only matters on X11.
      reverseSync.enable = lib.mkDefault true;
      intelBusId = lib.mkDefault "PCI:0:2:0";
      nvidiaBusId = lib.mkDefault "PCI:1:0:0";
    };
  };

  # With wakeup enabled on the PCIe ports, the machine turns itself back on about a minute after
  # hibernating. Only the chipset xHCI controller (0000:00:14.0) keeps wakeup, so USB keyboards and
  # mice can still end suspend. `bind` is matched too because e1000e enables wakeup again when it
  # probes. Wake-on-LAN is also turned off in the NIC firmware.
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="pci", KERNEL!="0000:00:14.0", TEST=="power/wakeup", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="net", DRIVERS=="e1000e", RUN+="${pkgs.ethtool}/bin/ethtool -s $name wol d"
  '';

  # With NVIDIA 620.73.04, resuming from hybrid sleep oopses in nvidia_modeset and hangs with a
  # black screen. Suspend, hibernation and suspend-then-hibernate work. UPower hybrid-sleeps on a
  # critical battery by default, so hibernate instead.
  systemd.sleep.settings.Sleep.AllowHybridSleep = lib.mkDefault false;
  services.upower.criticalPowerAction = lib.mkDefault "Hibernate";

  # Before sleep, disconnect Bluetooth and unload two drivers; load them again afterwards:
  # - Connected Bluetooth devices can hang hibernation while systemd freezes the user session.
  # - iwlwifi (CNVi 8086:06f0) sometimes fails to suspend with EBUSY.
  # - rtsx_pci_sdmmc (RTS524A card reader) fires a card-detect wakeup while devices freeze, which
  #   aborts hibernation with EBUSY.
  # rmmod because modprobe -r fails on the iwlwifi remove script. bluetoothctl hangs without
  # bluetoothd, hence the check and the timeouts.
  systemd.services.fujitsu-celsius-h7510-sleep = {
    description = "Disconnect Bluetooth, unload iwlwifi and rtsx_pci_sdmmc before sleep";
    before = [ "sleep.target" ];
    wantedBy = [ "sleep.target" ];
    unitConfig.StopWhenUnneeded = true;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      TimeoutSec = "30s";
      ExecStart =
        lib.optional config.hardware.bluetooth.enable "-${pkgs.writeShellScript "bluetooth-disconnect" ''
          ${pkgs.systemd}/bin/systemctl is-active --quiet bluetooth.service || exit 0
          for dev in $(${pkgs.coreutils}/bin/timeout 5 ${config.hardware.bluetooth.package}/bin/bluetoothctl devices Connected | ${pkgs.gawk}/bin/awk '{print $2}'); do
            ${pkgs.coreutils}/bin/timeout 5 ${config.hardware.bluetooth.package}/bin/bluetoothctl disconnect "$dev"
          done
        ''}"
        ++ [
          "-${pkgs.kmod}/bin/rmmod iwlmvm"
          "-${pkgs.kmod}/bin/rmmod iwlwifi"
          "-${pkgs.kmod}/bin/rmmod rtsx_pci_sdmmc"
        ];
      ExecStop = [
        "-${pkgs.kmod}/bin/modprobe iwlwifi"
        "-${pkgs.kmod}/bin/modprobe rtsx_pci_sdmmc"
      ];
    };
  };
}

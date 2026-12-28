{
  config,
  lib,
  pkgs,
  ...
}:

{
  boot = {
    consoleLogLevel = lib.mkDefault 7;

    kernelPackages = lib.mkDefault (pkgs.linuxPackagesFor (pkgs.callPackage ./linux.nix { }));

    kernelParams = [
      "earlycon=sbi"
      "console=tty0"
      "console=ttyS0,115200n8"
      "clk_ignore_unused"
    ]
    # riscv prefers firmware ACPI tables over any DTB as soon as they exist
    ++ lib.optional config.hardware.deviceTree.enable "acpi=off";

    initrd.availableKernelModules = [
      "nvme"
      "xhci_pci"
      "usb_storage"
      "uas"
      "usbhid"
    ];

    loader = {
      systemd-boot.enable = lib.mkDefault true;
      efi.canTouchEfiVariables = lib.mkDefault false;
      generic-extlinux-compatible.enable = lib.mkDefault false;
    };
  };

  hardware.deviceTree = {
    enable = lib.mkDefault true;
    name = lib.mkDefault "ultrarisc/dp1000-milkv-titan.dtb";
  };

  system.nixos-init.enable = lib.mkDefault true;
  system.etc.overlay.enable = lib.mkDefault true;
  services.userborn.enable = lib.mkDefault true;

  systemd.services."serial-getty@ttyS0" = {
    enable = true;
    wantedBy = [ "getty.target" ];
  };
}

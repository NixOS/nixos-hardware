{
  imports = [
    ./audio.nix
    ./config-txt.nix
    ./config-txt-defaults.nix
    ./firmware.nix
    ./fkms-3d.nix
  ];

  boot.initrd.availableKernelModules = [
    "usb-storage"
    "usbhid"
    "vc4"
  ];
}

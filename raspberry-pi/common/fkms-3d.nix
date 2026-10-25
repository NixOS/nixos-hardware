{
  config,
  lib,
  options,
  ...
}:

let
  cfg = config.hardware.raspberry-pi.fkms-3d;
in
{
  options.hardware.raspberry-pi.fkms-3d.enable =
    lib.mkEnableOption "Fake Kernel Mode Setting (FKMS)"
    // {
      description = ''
        Enable Fake Kernel Mode Setting (FKMS) to let the firmware set the display mode on Raspberry Pi 2, 3, and 4.
        By default, the kernel sets the display mode through Kernel Mode Setting (KMS).
      '';
    };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.hardware.deviceTree.overlays == [ ];
        message = ''
          hardware.raspberry-pi.fkms-3d.enable uses the firmware-provided device tree.
          Move hardware.deviceTree.overlays to hardware.raspberry-pi.configtxt.deviceTreeOverlays before enabling FKMS.
        '';
      }
      {
        assertion = !config.boot.loader.generic-extlinux-compatible.useGenerationDeviceTree;
        message = ''
          hardware.raspberry-pi.fkms-3d.enable requires
          boot.loader.generic-extlinux-compatible.useGenerationDeviceTree = false.
          Remove the conflicting override so U-Boot keeps the firmware's FKMS overlay.
        '';
      }
      {
        assertion = config.hardware.raspberry-pi.firmware.enable || (options ? sdImage);
        message = ''
          Outside SD-image builds, hardware.raspberry-pi.fkms-3d.enable requires
          hardware.raspberry-pi.firmware.enable = true to install the firmware configuration.
          See "Firmware install" in raspberry-pi/README.md.
        '';
      }
    ];

    # Omit FDT/FDTDIR so U-Boot keeps the firmware's FKMS overlay.
    boot.loader.generic-extlinux-compatible.useGenerationDeviceTree = lib.mkDefault false;
    services.xserver.videoDrivers = lib.mkBefore [
      "modesetting" # Prefer the modesetting driver in X11
      "fbdev" # Fallback to fbdev
    ];
    hardware.raspberry-pi.configtxt =
      let
        boards = [
          "pi2"
          "pi3"
          "pi4"
        ];
      in
      {
        settings = lib.genAttrs boards (_: {
          # Autodetection can load DSI panel overlays that require full KMS.
          display_auto_detect = false;
        });
        deviceTreeOverlays = lib.genAttrs boards (_: [ { vc4-fkms-v3d = { }; } ]);
      };
  };
}

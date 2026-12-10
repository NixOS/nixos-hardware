{
  config,
  lib,
  options,
  ...
}:

let
  cfg = config.hardware.raspberry-pi.fkms-3d;
  fkmsOverlay = cmaMiB: [
    { vc4-fkms-v3d = lib.optionalAttrs (cmaMiB != null) { cma-size = cmaMiB * 1048576; }; }
  ];
in
{
  options.hardware.raspberry-pi.fkms-3d = {
    enable = lib.mkEnableOption "Fake KMS (FKMS) on Raspberry Pi 2, 3, and 4" // {
      description = ''
        Enable Fake KMS (FKMS) to let the firmware set the display mode on Raspberry Pi 2, 3, and 4.
        By default, the kernel sets the display mode through Kernel Mode Setting (KMS).
      '';
    };
    cma = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = ''
        Contiguous memory to reserve for FKMS, in MiB.
        With `null`, Pi 4 keeps the 512 MiB default from the original Pi 4 FKMS module.
        Pi 2 and 3 use the firmware overlay's default unless you set a size.
      '';
    };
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
      "modesetting"
      "fbdev"
    ];
    hardware.raspberry-pi = {
      configtxt = {
        settings = lib.genAttrs [ "pi2" "pi3" "pi4" ] (_: {
          # Autodetection can load DSI panel overlays that require full KMS.
          display_auto_detect = false;
        });
        deviceTreeOverlays = {
          pi2 = fkmsOverlay cfg.cma;
          pi3 = fkmsOverlay cfg.cma;
          pi4 = fkmsOverlay (if cfg.cma == null then 512 else cfg.cma);
        };
      };
    };
  };
}

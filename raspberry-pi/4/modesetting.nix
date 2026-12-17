{ lib, ... }:

{
  imports = [
    ../common
    (lib.mkRenamedOptionModule
      [ "hardware" "raspberry-pi" "4" "fkms-3d" "enable" ]
      [ "hardware" "raspberry-pi" "fkms-3d" "enable" ]
    )
    (lib.mkRemovedOptionModule [ "hardware" "raspberry-pi" "4" "fkms-3d" "cma" ] ''
      The Pi 4 module previously reserved 512 MiB.
      Without an override, FKMS now uses the firmware overlay's default.

      To keep 512 MiB with FKMS enabled, set cma-size in bytes:

        { lib, ... }:
        {
          hardware.raspberry-pi.configtxt.deviceTreeOverlays.pi4 = lib.mkForce [
            { vc4-fkms-v3d.cma-size = 512 * 1024 * 1024; }
          ];
        }

      Replace 512 with the size you want in MiB.
      lib.mkForce replaces the entire pi4 list, so include any other Pi 4 overlays you need.
    '')
  ];
}

{ lib, ... }:

{
  imports = [
    (lib.mkRemovedOptionModule [ "hardware" "raspberry-pi" "4" "bluetooth" ] ''
      To enable onboard Bluetooth and keep the firmware's UART pin settings, use:

        {
          hardware.bluetooth.enable = true;
          boot.loader.generic-extlinux-compatible.useGenerationDeviceTree = false;
        }

      Before switching, see "Device tree overlays" in raspberry-pi/README.md
      for overlay migration and firmware installation.
    '')
  ];
}

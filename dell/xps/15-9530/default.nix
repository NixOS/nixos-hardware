{ lib, ... }:
{
  imports = [
    ../../../common/cpu/intel
    ../../../common/pc/laptop
    ../../../common/pc/ssd
  ];

  # This will save you money and possibly your life!
  services.thermald.enable = lib.mkDefault true;

  # Enable power saving on the Intel Wi-Fi 6E AX211.
  boot.extraModprobeConfig = ''
    options iwlwifi power_save=1
  '';
}

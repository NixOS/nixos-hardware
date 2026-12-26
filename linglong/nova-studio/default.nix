{
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../../common/cpu/amd/strix-halo
    ../../common/cpu/amd/zenpower.nix
    ../../common/pc/ssd
  ];

  boot.kernelPackages = lib.mkIf (lib.versionOlder pkgs.linux.version "6.14") (
    lib.mkDefault pkgs.linuxPackages_latest
  );
  boot.kernelModules = [ "amdgpu" ];

  hardware.enableRedistributableFirmware = lib.mkDefault true;
}

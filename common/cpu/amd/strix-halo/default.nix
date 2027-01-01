# Common settings for AMD Strix Halo (Ryzen AI Max 300 series) systems.
{
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ../.
    ../pstate.nix
    ../../../gpu/amd
  ];

  # gfx1151 needs a recent amdgpu driver (6.15+), and AMD requires
  # 6.18.4+ for the Strix Halo KFD/ROCm fixes.
  boot.kernelPackages = lib.mkIf (lib.versionOlder pkgs.linux.version "6.18.4") (
    lib.mkDefault pkgs.linuxPackages_latest
  );

  hardware.enableRedistributableFirmware = lib.mkDefault true;
}

{ lib, config, ... }:
{
  imports = [
    ../../.
  ];

  # Add Motorcomm YT6801 Driver if available and kernel version is below 7.0
  boot.extraModulePackages =
    with config.boot;
    lib.lists.optional (
      (lib.versionOlder kernelPackages.kernel.version "7.0") && (kernelPackages ? yt6801)
    ) kernelPackages.yt6801;

  # Samsung NVMe SSDs in the Gen9 platform can draw up to 4 W in s2idle due
  # to the "Simple Suspend" quirk; TUXEDO's prescribed workaround until the
  # "Force No Simple Suspend" kernel patch lands is nvme.noacpi=1.
  # https://www.tuxedocomputers.com/en/FAQ-TUXEDO-InfinityBook-Pro-14-Gen9-Intel.tuxedo
  # https://www.tuxedocomputers.com/en/FAQ-TUXEDO-InfinityBook-Pro-14-Gen9-AMD.tuxedo
  boot.kernelParams = [ "nvme.noacpi=1" ];
}

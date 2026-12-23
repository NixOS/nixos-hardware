{ lib, config, ... }:
{
  # The mainline dwmac-motorcomm driver for the Motorcomm YT6801 Ethernet
  # controller causes significantly increased power draw during suspend on
  # Intel-based devices, so TUXEDO temporarily switched affected devices
  # (InfinityBook Pro Gen9 and Gen10, among others) back to their DKMS
  # driver. Swap in the packaged out-of-tree driver for kernels >= 7.0 and
  # keep the mainline module from claiming the device. Kernels < 7.0 are
  # already covered by the shared profiles.
  # https://www.tuxedocomputers.com/en/Motorcomm-Driver-Temporarily-Returns-to-DKMS.tuxedo
  boot.extraModulePackages =
    with config.boot;
    lib.lists.optional (
      (lib.versionAtLeast kernelPackages.kernel.version "7.0") && (kernelPackages ? yt6801)
    ) kernelPackages.yt6801;
  boot.blacklistedKernelModules = [ "dwmac_motorcomm" ];
}

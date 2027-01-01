{
  imports = [
    ../.
    ../../../../../common/cpu/amd
  ];

  # On the AMD variants the device would wake up from suspend immediately;
  # the fix TUXEDO shipped with Tomte 2.39.0 corresponds to the boot
  # parameter acpi.ec_no_wakeup=1.
  # https://www.tuxedocomputers.com/en/FAQ-TUXEDO-InfinityBook-Pro-14-Gen9-AMD.tuxedo
  boot.kernelParams = [ "acpi.ec_no_wakeup=1" ];
}

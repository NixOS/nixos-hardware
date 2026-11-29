{ lib, ... }:

{
  imports = [
    ../../../../common/cpu/qualcomm/snapdragon-x
    ../../../../common/pc/laptop
    ../../../../common/pc/ssd
  ];

  hardware.deviceTree.name = lib.mkDefault "qcom/x1e80100-lenovo-yoga-slim7x.dtb";

  boot = {
    # Avoid simpledrm holding the display before msm initializes the OLED panel.
    kernelParams = [ "initcall_blacklist=simpledrm_platform_driver_init" ];

    # Expose CPU frequency scaling via SCMI.
    kernelModules = [ "scmi-cpufreq" ];

    # USB-C retimer needed alongside pmic_glink_altmode during early boot.
    initrd.availableKernelModules = [ "ps883x" ];
  };
}

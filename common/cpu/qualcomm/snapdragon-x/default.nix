{ lib, pkgs, ... }:

{
  boot = {
    # Snapdragon X laptops depend on recent mainline kernel drivers and device trees.
    kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

    # Keep UEFI-initialized clocks and power domains enabled until drivers probe,
    # and disable pointer authentication on current EL1 firmware boots.
    kernelParams = [
      "clk_ignore_unused"
      "pd_ignore_unused"
      "arm64.nopauth"
    ];

    initrd = {
      availableKernelModules = [
        "nvme"
        "phy_qcom_qmp_pcie"
        "pcie_qcom"
        "i2c_core"
        "i2c_hid"
        "i2c_hid_of"
        "i2c_qcom_geni"
        "qrtr"
        "pmic_glink_altmode"
        "gpio_sbu_mux"
        "phy_qcom_qmp_combo"
        "dispcc_x1e80100"
        "gpucc_x1e80100"
        "tcsrcc_x1e80100"
        "phy_qcom_edp"
        "panel_edp"
        "msm"
      ];

      # Mainline Linux does not support the Qualcomm fTPM on Snapdragon X laptops yet.
      systemd.tpm2.enable = lib.mkDefault false;
    };
  };

  hardware.deviceTree.enable = lib.mkDefault true;
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  systemd.tpm2.enable = lib.mkDefault false;
}

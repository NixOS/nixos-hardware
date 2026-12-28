{
  buildLinux,
  fetchFromGitHub,
  lib,
  ...
}@args:

buildLinux (
  args
  // {
    version = "7.5-unstable-2026-12-28";
    modDirVersion = "7.4.0";

    src = fetchFromGitHub {
      owner = "torvalds";
      repo = "linux";
      rev = "a79543c10b2022bbe6bc557a4c2f945f3b959e9e";
      hash = "sha256-Y151qiCLap9ppbc5JmktmUKNF53qUtcqWe+TP4oo8LQ=";
    };

    defconfig = "defconfig";

    kernelPatches = [
      {
        name = "riscv-cpuinfo-model-name";
        patch = ./patches/0001-riscv-cpuinfo-model-name.patch;
      }
      {
        name = "hwmon-ultrarisc-dp1000-corepvt";
        patch = ./patches/0002-hwmon-ultrarisc-dp1000-corepvt.patch;
      }
    ]
    ++ (args.kernelPatches or [ ]);

    structuredExtraConfig = with lib.kernel; {
      ARCH_ULTRARISC = yes;
      CLK_ULTRARISC_DP1000 = yes;
      PINCTRL_ULTRARISC_DP1000 = yes;
      GPIO_DWAPB = yes;
      PCIE_ULTRARISC = yes;
      BLK_DEV_NVME = yes;
      SERIAL_8250 = yes;
      SERIAL_8250_CONSOLE = yes;
      SERIAL_8250_DW = yes;
      STMMAC_ETH = module;
      DWMAC_ULTRARISC = module;
      SENSORS_COREPVT_ULTRARISC = module;
      ACPI = yes;
      EFI = yes;
      EFI_STUB = yes;
    };

    extraMeta.branch = "7.5";
  }
  // (args.argsOverride or { })
)

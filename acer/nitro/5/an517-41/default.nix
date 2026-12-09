{ lib, ... }:
{
  imports = [
    ../../../../common/pc/laptop
    ../../../../common/pc/ssd
    ../../../../common/cpu/amd
    ../../../../common/gpu/nvidia/ampere
    ../../../../common/gpu/nvidia/prime.nix
  ];

  # Enable NVIDIA GPU + offload
  hardware.nvidia = {
    open = true;
    prime = {
      amdgpuBusId = "PCI:5@0:0:0";
      nvidiaBusId = "PCI:1@0:0:0";
    };
    powerManagement = {
      enable = lib.mkDefault true;
      finegrained = lib.mkDefault true;
    };
    dynamicBoost.enable = lib.mkDefault true;
  };
}

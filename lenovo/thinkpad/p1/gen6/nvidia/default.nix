{ lib, ... }:
{
  imports = [
    ../.
    ../../../../../common/gpu/nvidia/ampere
    ../../../../../common/gpu/nvidia/prime.nix
  ];

  hardware = {
    graphics = {
      enable = lib.mkDefault true;
    };
    nvidia = {
      modesetting.enable = lib.mkDefault true;
      prime = {
        intelBusId = lib.mkDefault "PCI:0:2:0";
        nvidiaBusId = lib.mkDefault "PCI:1:0:0";
      };
    };
  };
}

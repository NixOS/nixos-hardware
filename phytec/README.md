# Phycore SOM support

## 1. Supported devices
  - [phyCORE AM64x](https://www.phytec.com/product/phycore-am64x/)

## 2. Usage

### 2.1 phyCORE AM64x
Supports building an sd-image when the sd-image module is imported.

Minimal configuration:
```
{ nixos-hardware, nixpkgs }: nixpkgs.lib.nixosSystem {
  modules = [
    nixos-hardware.nixosModules.phycore-am64x
    "${nixpkgs}/nixos/modules/installer/sd-card/sd-image.nix"
  ];
}
```

## 3. Upstream Documentation
- [phyCORE AM64x Developer Wiki](https://docs.phytec.com/projects/yocto-phycore-am64x/en/latest/)
- [AM64x U-Boot Documentation](https://docs.u-boot-project.org/en/latest/board/ti/am64x_evm.html)

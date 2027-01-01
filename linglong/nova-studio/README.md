# Linglong Nova Studio

This is a configuration for [Linglong Nova Studio (玲珑星核)](https://www.firstarpc.com/).

## Configuration

import `<nixos-hardware/linglong/nova-studio>` (using configurations), or add `nixos-hardware.nixosModules.linglong-nova-studio` in modules (using Flakes).

This configuration uses the shared [Strix Halo profile](../../common/cpu/amd/strix-halo), which selects `linuxPackages_latest` when nixpkgs' default kernel is older than 6.18.4.

## OpenCL and ROCm support

To setup OpenCL and ROCm environment, please add the following configuration:

```
# Tell packages that supports ROCm to enable the related supports.
nixpkgs.config.rocmSupport = true;

# Install ROCm and enable
hardware.amdgpu.opencl.enable = true;

# These tools can show the info related to ROCm and OpenCL.
environment.systemPackages = with pkgs; [
  rocmPackages.rocminfo
  clinfo
];
```

After switching, to check whether the environment has been correctly setup, please run

```
clinfo
```

and

```
rocminfo
```

# Qualcomm Snapdragon X (X1E / X1P)

Shared baseline configuration for `aarch64-linux` laptops powered by Qualcomm Snapdragon X1 SoCs (`x1e80100`, `x1e78100`, `x1p42100`, `x1p64100`).

## Bootloader and device trees

Device profiles importing this module set `hardware.deviceTree.name` to the laptop's mainline device tree blob.
Using `boot.loader.systemd-boot.enable = true` automatically installs that DTB to the ESP and passes it to the kernel via `devicetree` in each boot entry.

## Vendor-signed DSP and GPU firmware

Mainline `linux-firmware` does not redistribute every OEM-signed DSP (`adsp`, `cdsp`) or GPU zap-shader binary required by Snapdragon X laptops.
You can stage missing firmware files referenced by the running device tree using [`wudrivers`](https://github.com/birkskyum/wudrivers) (either from Windows Update or from an existing Windows `DriverStore`) and load them through `hardware.firmware`:

```bash
nix run github:birkskyum/wudrivers -- firmware install -o ./qcom-firmware
```

```nix
{ pkgs, ... }:
{
  hardware.firmware = [
    (pkgs.runCommand "qcom-vendor-firmware" { } ''
      mkdir -p "$out/lib/firmware"
      cp -r ${./qcom-firmware}/. "$out/lib/firmware/"
    '')
  ];
}
```

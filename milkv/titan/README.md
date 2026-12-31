# Milk-V Titan

NixOS support for the [Milk-V Titan](https://milkv.io/titan) Mini-ITX board,
built around the UltraRISC UR-DP1000 SoC.

## Hardware

| Component | Detail |
| --------- | ------ |
| SoC | UltraRISC UR-DP1000 |
| CPU | 8× UR-CP100 @ 2.0 GHz, two 4-core clusters |
| ISA | RV64GCBH (RVA22, RVA23 without `V`), Sv48 |
| Cache | 64 KB I + 64 KB D L1 and 512 KB L2 per core, 4 MB L3 per cluster, up to 16 MB SLC |
| Memory | 2× DDR4 UDIMM, up to 64 GB, 3200 MT/s, ECC |
| Storage | M.2 M-key PCIe Gen4 ×4 (NVMe, boot medium) |
| Expansion | Full-size PCIe Gen4 ×16 slot (GPU capable) |
| Network | 1× 1GbE, plus a separate BMC port |
| Firmware | UEFI (EDK II) with SMBIOS, stored in SPI flash |
| Console | Debug USB-C next to the DC jack (onboard CH340), `ttyS0` at 115200 8N1 |

The host RJ45 is the single one next to the debug USB-C and the DC jack.
The other RJ45, with a USB-A port below it, belongs to the BMC. It stays
powered in ATX standby, so it shows a link even when the host is off.

## Usage

Add the module to your configuration:

```nix
{
  imports = [
    "${nixos-hardware}/milkv/titan"
  ];
}
```

The kernel is a pinned mainline snapshot from the Linux 7.5 merge window,
built with the upstream `defconfig`. The DP1000 device tree and its drivers
(clock, pinctrl, PCIe, GMAC) are all upstream. Two patches are carried:

- one exposes the CPU name in `/proc/cpuinfo` (`model name`), for tools
  like btop;
- one adds the DP1000 PVT sensor (`corepvt_ultrarisc` hwmon, from the
  vendor RVCK kernel), with the core temperatures and cluster voltages.

The vendor image also sends the core temperature to the EC on `ttyS1`,
which drives the fan from it. This module does not.

### Building a disk image

```nix
{
  imports = [
    "${nixos-hardware}/milkv/titan/disk-image.nix"
  ];

  # Set a password or add an SSH key so you can log in
  # users.users.nixos.password = "changeme";
  # users.users.nixos.openssh.authorizedKeys.keys = [ "ssh-ed25519 ..." ];
}
```

```sh
nix build .#nixosConfigurations.titan.config.system.build.sdImage
zstd -d result/sd-image/*.img.zst -o titan.img
dd if=titan.img of=/dev/nvme0n1 bs=4M status=progress conv=fsync
```

The image is GPT with an ESP and an ext4 root. Write it to the NVMe SSD,
the same way as the vendor Ubuntu image. The root partition grows to fill
the disk on first boot.

## Device tree or ACPI

Milk-V advertises ACPI and CPPC, but the current firmware (BIOS build
0x00010000U, June 2026) publishes no ACPI tables, only SMBIOS. The mainline
drivers for this SoC only bind through the device tree, so the module:

- installs `ultrarisc/dp1000-milkv-titan.dtb` through systemd-boot;
- adds `acpi=off` to the kernel command line.

On RISC-V, Linux uses the firmware ACPI tables as soon as they exist, even
when the bootloader also passes a DTB, so `acpi=off` keeps the device tree
in charge if a later firmware adds them.

To boot from firmware ACPI tables instead, with a firmware that publishes
them, set:

```nix
hardware.deviceTree.enable = false;
```

`acpi=off` is then dropped. In device tree mode there is no CPPC, so the
CPU stays at the frequency the firmware set.

## Firmware

The boot firmware sits in a socketed Winbond W25Q128JW (16 MB, 1.8 V) SPI
flash. It is a vendor binary from
[milkv-titan/titan-firmware](https://github.com/milkv-titan/titan-firmware/releases),
and it is flashed offline with an external programmer. See
[SPI Flash Firmware Update](https://milkv.io/docs/titan/getting-started/firmware).
This module does not build or flash firmware.

## Toolchain

The CP100 has no vector extension. Binaries built with `-march=rva23u64`
or RVV enabled can fail with `SIGILL`. The default nixpkgs `riscv64-linux`
target (rv64gc) works.

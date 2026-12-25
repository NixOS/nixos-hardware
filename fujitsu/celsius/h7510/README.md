# Fujitsu Celsius H7510

## Hardware Configuration

- Intel Core i7-10850H (Comet Lake)
- Intel UHD Graphics
- NVIDIA Quadro T1000 (Turing)

Tested with BIOS 1.14.

## BIOS settings

- Enable "Modern Standby Support".

Reason: The firmware's ACPI S3 resume freezes the machine; with Modern Standby, suspend uses s2idle and works.

## What the profile does

- Imports the Comet Lake CPU and GPU, NVIDIA Turing PRIME offload, laptop and SSD modules, and sets the PCI bus IDs (`PCI:0:2:0` Intel, `PCI:1:0:0` NVIDIA). Check them with `lspci` on variants with a different GPU.
- Enables reverse PRIME (`hardware.nvidia.prime.reverseSync`), because all external display outputs are wired to the NVIDIA GPU. This only matters on X11.
- Enables NVIDIA power management, needed for suspend and hibernation.
- Disables wakeup on all PCI devices except the chipset USB controller, and Wake-on-LAN on the wired NIC. Otherwise the machine powers itself back on about a minute after entering hibernation.
- Disconnects Bluetooth devices before sleep (if `hardware.bluetooth.enable` is set); with devices still connected, hibernation can hang.
- Disables hybrid sleep and makes UPower hibernate instead of hybrid-sleeping on a critical battery: with NVIDIA 620.73.04, resuming from hybrid sleep oopses in `nvidia_modeset`.
- Unloads `iwlwifi` and `rtsx_pci_sdmmc` before sleep and loads them again on resume; either can abort hibernation with EBUSY.

## Known issues

- `HibernateMode=shutdown` (`systemd.sleep.settings.Sleep.HibernateMode`) does not power the machine off with NVIDIA driver 580.105.08 and later: the image is written, but fans and power LED stay on until the power button is held. Keep the default `platform` mode. See the [NVIDIA forum thread](https://forums.developer.nvidia.com/t/580-105-08-regression-hibernate-s4-no-longer-powers-off-fans-stay-on-resume-still-works/351504).

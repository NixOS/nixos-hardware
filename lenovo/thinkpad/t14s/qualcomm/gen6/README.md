# Lenovo ThinkPad T14s Gen 6 (Qualcomm Snapdragon X)

Snapdragon X Elite (`x1e78100`) ThinkPad T14s Gen 6 profile.

## Variants

- `lenovo-thinkpad-t14s-qualcomm-gen6` (`qcom/x1e78100-lenovo-thinkpad-t14s.dtb`): IPS LCD display models.
- `lenovo-thinkpad-t14s-qualcomm-gen6-oled` (`qcom/x1e78100-lenovo-thinkpad-t14s-oled.dtb`): OLED display models.

## Recommended configuration

Enable `boot.loader.systemd-boot.enable = true` so NixOS installs `hardware.deviceTree.name` to the ESP automatically.
See [common/cpu/qualcomm/snapdragon-x/README.md](../../../../../common/cpu/qualcomm/snapdragon-x/README.md) for staging OEM-signed DSP and GPU zap-shader firmware via `hardware.firmware`.

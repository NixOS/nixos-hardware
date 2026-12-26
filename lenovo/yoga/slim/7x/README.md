# Lenovo Yoga Slim 7x (14Q8X9 / 83ED)

Snapdragon X Elite (`x1e80100`) laptop profile using the mainline `qcom/x1e80100-lenovo-yoga-slim7x.dtb` device tree.

## Recommended configuration

Enable `boot.loader.systemd-boot.enable = true` so NixOS installs `hardware.deviceTree.name` to the ESP automatically.
See [common/cpu/qualcomm/snapdragon-x/README.md](../../../../common/cpu/qualcomm/snapdragon-x/README.md) for staging OEM-signed DSP and GPU zap-shader firmware (`qcom/x1e80100/LENOVO/83ED/qcdxkmsuc8380.mbn`, `qcadsp8380.mbn`, `qccdsp8380.mbn`) via `hardware.firmware`.

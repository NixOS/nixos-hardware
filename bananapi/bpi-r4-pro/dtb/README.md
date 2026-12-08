# Device tree for the BPI-R4 Pro 4E (SD boot)

`mt7988a-bananapi-bpi-r4-pro-4e-sd.dts` is the device tree this profile builds
with `dtc` (see `dtbSource` in `../default.nix`) and installs for the
bootloader. It is **not** built from the kernel tree: `../linux.nix` sets
`buildDTBs = false`, because a stock aarch64 `linux_6_18` builds ~1570 DTBs
(~118 MiB) for boards this SoC cannot be, and the 4E DTS is not in 6.18 at all.

## Why a resolved, self-contained file

The board DTS only landed upstream in Linux 6.19, and that version does not
compile against the 6.18 `mt7988a.dtsi` this profile pins — symbol drift such
as `ssusb0` means `dtc`/`cpp` fails on the includes. So the file here is a
single flattened tree with no `#include`s and no labels: it is what
`dtc -I dtb -O dts` prints for the 4E devicetree the vendor kernel tree ships
(the OpenWrt 24.10-based BSP for this board), which is the same hardware
description that upstream 6.19 landed.

That trade-off is deliberate and has a cost: phandles are numbers rather than
labels, so a hand edit is harder to review than a patch against `dtsi` sources.
It is recorded here rather than in a comment so that a reviewer can see the
provenance and the regeneration path at once.

## Regenerating

From a compiled 4E devicetree (vendor BSP build, or a future mainline build
that matches this SoC revision):

```sh
# flatten: dtc output is self-contained, no includes, no labels
dtc -I dtb -O dts -o mt7988a-bananapi-bpi-r4-pro-4e-sd.dts \
    <path-to>/mt7988a-bananapi-bpi-r4-pro-4e-sd.dtb
```

Then check that it still compiles standalone, which is what the profile does:

```sh
dtc -I dts -O dtb -o /tmp/check.dtb mt7988a-bananapi-bpi-r4-pro-4e-sd.dts
```

After replacing the file, boot the board over the serial console and confirm
the parts that come from the DT rather than from discovery: the
`mxl862xx`-attached LAN ports, the SFP+ cages, NVMe (`pci=pcie_bus_perf`), and
the MT7996 radios. `dtc` compiling is not evidence; the board booting is.

## Moving to a future kernel

If a later kernel's `mt7988a.dtsi` compiles the upstream 4E DTS, the better
form is to drop this file and use the kernel tree's own DTB (i.e. clear the
`dtbSource`/`name` defaults in `../default.nix` and stop forcing
`buildDTBs = false`). That removes the auditability problem entirely; it is the
preferred direction, and this file is the stopgap until it is possible.

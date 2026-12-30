# Flashing U-Boot to the Librem 5

This document describes how to write the U-Boot built by this project
(`u-boot.imx`, found in `./result` after the build) to the Librem 5's
internal [eMMC](https://en.wikipedia.org/wiki/MultiMediaCard#eMMC), and how
to verify that it is in place. It was tested on a Librem 5r4, once running PureOS Crimson and once
running NixOS.

Only U-Boot is written. The installed operating system, its data and the
rest of the eMMC are left untouched. Installing or replacing the operating
system itself is out of scope for this document.

> **Warning**
>
> Flashing U-Boot writes raw bytes to the eMMC: not to a partition from
> the partition table, and not inside a file system. A mistake here can
> render the device unbootable. Make the backup as instructed in the
> U-Boot writing procedure below before writing anything.

## Where the boot ROM looks for U-Boot

The [i.MX 8M](https://en.wikipedia.org/wiki/I.MX) boot ROM does not read a
file system. It reads the Image Vector Table (IVT) at a fixed offset of
33 KiB (0x8400) from the start of the eMMC location it is configured to
boot from, and starts whatever is there.
This is why U-Boot is written as raw bytes at that offset rather than
placed there as a regular file.

An eMMC device has a large *user area* (where regular partitions live) and
separate *hardware boot partitions* (`mmcblk0boot0` and `mmcblk0boot1`).
Which of these the boot ROM reads is stored in the eMMC's `PARTITION_CONFIG`
register:

- `0x08` means the ROM boots from the `boot0` hardware partition. This is
  the factory default on the Librem 5: the device ships with U-Boot in
  `boot0` and `PARTITION_CONFIG` set to `0x08`.
- `0x00` means no boot partition is enabled; the ROM then boots from the
  user area.
- `0x38` enables the user area for boot explicitly; the ROM boots from
  the user area as well.

These values are not the only ones the register allows: `boot1` (the
second hardware partition, encoding `0x10`) can be selected as well, and
the eMMC standard
reserves the remaining encodings for future use. None of them is used on
the Librem 5, so this document covers only `0x08` (boot from `boot0`),
`0x00` (no boot partition enabled; the ROM then boots from the user
area), and `0x38` (user area enabled for boot). Purism's
tooling leaves `boot1` untouched, so it could hold a custom U-Boot as a
fallback, but this procedure does not use that option.

Check the value on the device (this needs the `mmc-utils` package).

On a Debian-based distribution, install it with `sudo apt install mmc-utils` and run:

```console
sudo mmc extcsd read /dev/mmcblk0 | grep -A2 PARTITION_CONFIG
```

On NixOS, run the tool from the package instead of installing it. The
`sh -c` wrapper matters: `nix shell` runs its command directly, so
`$PATH` has to be expanded by a shell that already sees the package, and
`sudo` does not pass its caller's `PATH` on, hence the `env`:

```console
nix shell nixpkgs#mmc-utils -c sh -c 'sudo env PATH="$PATH" mmc extcsd read /dev/mmcblk0 | grep -A2 PARTITION_CONFIG'
```

The first line of the grep result is a summary line that shows the boot
setting the ROM follows.

> **Note**
>
> The first indented line restates the boot setting from the summary line.
> The second says which area the host is currently reading
> and writing: `No access to boot partition` means the host is on the user
> area, where your OS runs, which is the normal state on a running system.
> While a command writes to `boot0`, it briefly changes to
> `R/W Boot Partition 1`.

| Value | Wording in the `mmc` output | Boot location | Device node to write to |
|---|---|---|---|
| `0x00` | `Device is not boot enabled` | user area (fallback) | `/dev/mmcblk0` |
| `0x08` | `Boot Partition 1 enabled` | `boot0` | `/dev/mmcblk0boot0` |
| `0x10` | `Boot Partition 2 enabled` | `boot1` | `/dev/mmcblk0boot1` |
| `0x38` | `User Area Enabled for boot` | user area | `/dev/mmcblk0` |

The `mmc` output numbers boot partitions starting from 1, while the boot
locations and device nodes are numbered starting from 0.

The boot ROM reads `PARTITION_CONFIG` to determine where to boot from;
it reads only that location, so U-Boot must be written exactly there. If
U-Boot is written to a location other than the one `PARTITION_CONFIG`
selects, the new U-Boot will never be used: the phone keeps booting the
old
U-Boot, and no error is reported. For instance, with
`PARTITION_CONFIG` at `0x08` (`boot0`), writing U-Boot to the user area
(`0x38`) has no effect. The U-Boot writing procedure below takes this
into account.

Given the above, the recommended location for U-Boot is the `boot0`
hardware partition:

- It is where current Purism tooling puts it, so that OS images do not
  have to ship a bootloader.
- It sits outside the partition table, where no partitioning tool can
  touch it.
- On a device in its current factory configuration, it is the configuration
  already in use.

A device still configured for the user area (`0x00` or `0x38`) can be
migrated to the `boot0`
default; further down, the U-Boot writing procedure includes a note on
how to do this migration.

## Writing U-Boot

The commands in this section run in a shell on the Librem 5 itself. If you
built U-Boot on a separate computer, copy the image over first, for example
with `scp`, run on that computer:

```console
scp result/u-boot.imx <user>@<address of the Librem 5>:
```

The file then lands in the home directory of `<user>` on the Librem 5.
Note that the Jumpdrive shell has no `scp`, so getting the image into it
is not covered here.

> **Note**
>
> The shell can be a running OS on the Librem 5 itself, where the install
> script is available, or the Jumpdrive telnet shell, where only the manual
> `dd` commands work. When the Librem 5 is connected to a PC via Jumpdrive's
> USB mass storage, only the user area is exposed as a block device; the
> `boot0` partition is not reachable that way, so use the telnet shell.
> Some commands below are shown with `sudo`, which a running OS has; the
> Jumpdrive shell is already root and has no `sudo`, so run the manual
> commands there without it.

The actual U-Boot writing is done by Purism's `u-boot-install-librem5`
script. Run it
from the directory that contains the new `u-boot.imx`, and set `TARGET` to
that directory.

> **Warning**
>
> `TARGET` is essential. Without it, the script silently uses the
> `u-boot.imx` from its own package directory instead of the one in the
> current directory, and no error is reported. The commands
> below expect the new `u-boot.imx` in the current directory;
> `TARGET="$(pwd)"` points the script to that location.

On a Debian-based distribution, the script ships in the U-Boot package
that Purism publishes as a `.deb`. On the [Releases page of
`uboot-imx`](https://source.puri.sm/Librem5/uboot-imx/-/releases), copy
the link to the current `u-boot-librem5_<version>_arm64.deb`, then
download and install it:

```console
wget <link to the .deb>
sudo apt install ./u-boot-librem5_*_arm64.deb
```

The script is then on the `PATH`, and the commands below work as shown.

On NixOS, the script ships inside the U-Boot package but is not on the
`PATH`. Copy it from the machine where the package was built (with `scp`,
for example). The commands below run the script with `sh`; that way, its
first line, which points to the store of the build machine, does not
matter.

> **Note**
>
> On NixOS, to make the script permanently available on the `PATH`, add
> the U-Boot package of this project's flake
> (`packages.aarch64-linux.purism-librem-5r4-uboot`) to
> `environment.systemPackages` in your configuration
> (`configuration.nix`), and run
> `nixos-rebuild switch`. The commands below then work with the script
> name as shown.

First, make a backup of the region you are about to write. This is your
way back if the flash goes wrong; keep the file somewhere safe. The
`conv=excl` option makes `dd` refuse to write when the backup file
already exists, so flashing a second time cannot silently replace the
backup of the original state.

When `PARTITION_CONFIG` is `0x08` (`boot0`):

```console
sudo dd if=/dev/mmcblk0boot0 of=uboot-boot0-backup.imx bs=1024 conv=excl
```

When `PARTITION_CONFIG` is `0x00` or `0x38`, back up the first 2 MiB of
the user area, which holds the U-Boot at the 33 KiB offset and the space
around it:

```console
sudo dd if=/dev/mmcblk0 of=uboot-userarea-backup.imx bs=1024 count=2048 conv=excl
```

Then write the image with the script, giving it the device that
`PARTITION_CONFIG` selects. When `PARTITION_CONFIG` is `0x08`, the `boot0`
partition is write-protected by the kernel (`force_ro`), so the write
protection is lifted for the write and restored afterwards. The `force_ro`
value is piped to `sudo tee` rather than redirected, because the
redirection itself would be performed by your own user, which cannot
write there.

On a Debian-based distribution:

```console
echo 0 | sudo tee /sys/block/mmcblk0boot0/force_ro
sudo TARGET="$(pwd)" u-boot-install-librem5 /dev/mmcblk0boot0
echo 1 | sudo tee /sys/block/mmcblk0boot0/force_ro
```

On NixOS:

```console
echo 0 | sudo tee /sys/block/mmcblk0boot0/force_ro
sudo TARGET="$(pwd)" sh u-boot-install-librem5 /dev/mmcblk0boot0
echo 1 | sudo tee /sys/block/mmcblk0boot0/force_ro
```

When `PARTITION_CONFIG` is `0x00` or `0x38` (user area), no write
protection applies. On a Debian-based distribution:

```console
sudo TARGET="$(pwd)" u-boot-install-librem5 /dev/mmcblk0
```

On NixOS:

```console
sudo TARGET="$(pwd)" sh u-boot-install-librem5 /dev/mmcblk0
```

> **Note**
>
> A device still on `0x00` or `0x38` can be migrated to the `boot0`
> default. Write
> the new U-Boot to `boot0` as well (the `0x08` command above, with the
> `force_ro` lines), and switch the register only afterwards, so that the
> boot ROM never reads a location that holds no working U-Boot:
>
> ```console
> sudo mmc bootpart enable 1 /dev/mmcblk0
> ```
>
> Check the result with the `mmc extcsd read` command from the section
> [Where the boot ROM looks for U-Boot](#where-the-boot-rom-looks-for-u-boot).

The script (`u-boot-install-librem5`) checks that the device is writable,
clears the region around
the U-Boot, writes the image at the 33 KiB offset where the boot ROM
expects the IVT, and syncs the device before it exits.

If the shell cannot run the script (`u-boot-install-librem5`), write
manually with `dd` instead. This
is, for example, the case in the Jumpdrive telnet shell, which has no
Nix store. The
manual equivalent for `boot0` is shown without `sudo`: the Jumpdrive shell
has none and you are root there. On a running OS, prefix each command with
`sudo`:

```console
echo 0 > /sys/block/mmcblk0boot0/force_ro
dd if=/dev/zero of=/dev/mmcblk0boot0 bs=1024 count=1055 seek=2
dd if=u-boot.imx of=/dev/mmcblk0boot0 bs=1024 seek=33 conv=notrunc
sync
echo 1 > /sys/block/mmcblk0boot0/force_ro
```

For the user area, run the two `dd` commands with `/dev/mmcblk0` and leave
out the `force_ro` lines.

A few notes on these commands:

- `seek=33` puts the image at the 33 KiB offset, where the boot ROM expects
  the IVT.
- The zeroing starts at 2 KiB, leaving the first 2 KiB untouched: on the
  user area, that is where the partition table lives. The script uses the
  same command for both devices, so it skips them on `boot0` as well.
- `conv=notrunc` tells `dd` not to truncate the device: only the bytes the
  image covers are written, everything after it is left as it is.
- `sync` makes sure the write has actually reached the eMMC before the
  write protection is restored.

`dd` itself is not a strict requirement: it is a raw byte copier, and what
the
boot ROM needs is raw bytes at the 33 KiB offset on the right device,
written without truncating it. Any tool that does that works; Purism's
flashing tool (`librem5-flash-image`), for instance, uses U-Boot's own
`mmc write` command.

Verify that the new U-Boot is in place by reading it back and looking for
the SPL banner (from `boot0`, or from the start of the user area when
`PARTITION_CONFIG` is `0x00` or `0x38`):

```console
sudo dd if=/dev/mmcblk0boot0 bs=1024 skip=33 count=2048 2>/dev/null | grep -a -m1 "U-Boot SPL"
```

The banner identifies the build: the rev suffix names the Purism source
it was built from, and the label names the project that built it. A
build from this project shows:

```console
U-Boot SPL 2022.10-g72fcd4ee (Purism-based NixOS build)
```

The factory image shows the rev of Purism's own build instead, for
example:

```console
U-Boot SPL 2022.10-g956aa590c9
```

If the readback still shows the factory banner, the write did not reach the
location the ROM boots from; check that you wrote to the device that
`PARTITION_CONFIG` selects.

## Recovery

If the device no longer boots after flashing, the backup can be restored
with the same `dd` commands as the manual write above, with the backup
file as the input:

```console
echo 0 > /sys/block/mmcblk0boot0/force_ro
dd if=uboot-boot0-backup.imx of=/dev/mmcblk0boot0 bs=1024 seek=33 conv=notrunc
sync
echo 1 > /sys/block/mmcblk0boot0/force_ro
```

Restoring the backup needs a device that can reach `boot0`: a running OS on
the Librem 5, or the Jumpdrive shell over telnet. The commands are shown
without `sudo`: on a running OS, prefix them with `sudo`; in the Jumpdrive
shell you are root already. If the phone does not boot at all, boot
Jumpdrive as described in the Purism documentation and use its telnet
shell.

If the device was configured for the user area (`PARTITION_CONFIG` `0x00`
or `0x38`), restore the user-area backup the same way, writing it back to
the start of the user area:

```console
dd if=uboot-userarea-backup.imx of=/dev/mmcblk0 bs=1024
```

The eMMC is always `/dev/mmcblk0` on the Librem 5; the microSD slot is
`/dev/mmcblk1`.

If the device does not boot at all, the way back is Purism's own
reflashing procedure, which restores a working phone with the current
PureOS release: [Reflashing PureOS](https://docs.puri.sm/Hardware/Librem_5/Maintenance/Reflashing.html).
Note that reflashing erases the eMMC, including user data. After a
reflash, the device is in the `boot0` configuration again, and the U-Boot
writing procedure above applies.

A data-preserving alternative exists in principle: U-Boot can be written
to `boot0` over USB with `uuu`, as Purism's flashing tool does. That route
is not covered here; it has not been tested with the U-Boot built by this
project.

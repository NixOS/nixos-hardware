# Lenovo X13s

> [!IMPORTANT]
> If you were on an older version of this module, you may experience a change to your WiFi MAC address or the Bluetooth MAC address.
> These were previously defined within this module and they were not generated.
> 
> Use the following configuration to set them to the previous values.
> Consider swapping to the auto-generated MAC addresses in the future.
> Other users of the module will have the same addresses as your machine.
> 
>    ```nix
>    hardware.lenovo.x13s.wifiMAC = "e4:65:38:52:22:a9";
>    hardware.lenovo.x13s.bluetoothMAC = "E4:25:18:22:44:AA";
>    ```

Additional links and information:
- [Debian](https://wiki.debian.org/InstallingDebianOn/Thinkpad/X13s)
- [PostmarketOS](https://wiki.postmarketos.org/wiki/Lenovo_ThinkPad_X13s_(lenovo-21bx))
- [Fedora Project: Thinkpad_X13s](https://fedoraproject.org/wiki/Thinkpad_X13s)
- [jhovald's feature support table](https://github.com/jhovold/linux/wiki/X13s#mainline-feature-support)<sup>last updated: 2025-07-28</sup>

## Recommended configuration

```nix
# mainline does not support TPM at the time of writing.
# system waits for tpm to activate if it is enabled.
# disabling tpm allows the system to boot quicker.
systemd.tpm2.enable = false;
boot.initrd.systemd.tpm2.enable = false;

# enable netoworking
hardware.bluetooth.enable = true;
networking.modemmanager.enable = true;
networking.networkmanager.enable = true;

# native support for hardware.devicetree
boot.loader.systemd-boot.enable = true;
```

## Feature Status

This table is based on jhovald's feature support table.

| Feature | Status |
| --- | --- |
| [Audio](#audio) | 6.5 |
| Backlight | 6.0 |
| Battery | 6.3 |
| [Bluetooth](#bluetooth) | 6.4 |
| [Camera](#camera) | 6.12 |
| CPUFreq | 6.0 |
| Display | 6.3 |
| EFI variables | 6.7 |
| Fingerprint reader | 6.10 |
| GPU | 6.5 |
| [Hibernation](#hibernation) | 7.4-rc3 (patches) |
| Keyboard | 6.0 |
| [Keyboard Special Keys](#keyboard-special-keys) | - |
| Modem | 6.2 |
| NVMe SSD | 6.2 |
| PCIe x4 | 6.2 |
| Remoteproc | 6.0 |
| RTC | 6.4 |
| [Suspend](#suspend) | 6.1 |
| Thermal sensors | 6.2 |
| Touchpad (alternate) | 6.0 (6.4) |
| Touchscreen | 6.0 |
| [TPM](#tpm) | - |
| USB | 6.0 |
| [USB-C DisplayPort Alt Mode](#usb-c-displayport-alt-mode) | 6.3 (MST: 7.4, patches) |
| USB-PD | 6.16 |
| [Video Acceleration](#video-acceleration) | - |
| [Virtualisation](#virtualisation) | - |
| Watchdog | 6.0 |
| [Wi-Fi](#wi-fi) | 6.4 |

## Audio

System speakers are known to be quiet.
The additonal DSP power monitoring is not complete.
Audio can be boosted using other tools, **BUT** you may destroy your speakers.
Modern laptop and phone speakers use dynamic power to ensure the coils are not overheated.

## Bluetooth
Bluetooth MAC is automatically generated.
The MAC address is based on the system's machine-id.

## Camera
The MIPI camera does work, however, it's not accelerated by the ISP and therefore image processing is done on CPU.
There appears to be an active issue with the camera's powerup sequence.
The camera works one time, and will fail to power up and subsequent times.

Enable the camera patches with the following config:
```nix
hardware.x13s.patches.camera.enable = true;
```

## Keyboard Special Keys

Privacy keys (camera, and microphone) [appear](https://lore.kernel.org/linux-arm-msm/cf17e2ba-0510-4189-a590-00d10760b8d7@oss.qualcomm.com/) to be managed by the embedded controller.
The embedded controller will also be needed to save and restore keyboard backlight configuration handed off by UEFI.

## Suspend

Since 7.3 the machine takes a firmware warm reset shortly after entering
s2idle. 7.3 lets the hotplug-capable PCIe Root Ports enter D3, so the
qcom PCIe driver takes its D3cold path and drops every controller's
`pcie-mem` interconnect vote. Nothing else votes for the PCI0 bus
clock manager, so RPMh turns it off while the CPUs are still running.

The `suspend` series marks PCI0 keepalive (awake votes only), which keeps
the full D3cold path and cluster power-down. It does nothing on kernels
older than 7.3, so it is safe to leave enabled across kernel versions:
```nix
hardware.x13s.patches.suspend.enable = true;
```

Without the `bugfix` series (below) the WWAN modem loses slot power in
D3cold. It cold boots on resume, reports its boot-stage identity
(`105b:e0c1`), and pciehp treats it as a replaced card, so mobile data is
gone until reboot. NVMe and Wi-Fi resume normally.

### Bug fixes

The `bugfix` series (7.3 and later) carries fixes for upstream bugs found
on this machine:
```nix
hardware.x13s.patches.bugfix.enable = true;
```

- `phy: qcom: qmp-combo`: a USB PHY power-on timeout disabled `pipe_clk`,
  which `qmp_combo_com_init()` owns, so the next exit disabled it again
  (`gcc_usb3_sec_phy_pipe_clk already disabled`).
- `usb: typec: ucsi`: `ucsi_unregister()` left the freed connector array,
  the notification mask and `EVENT_PENDING` behind. Restarting the ADSP
  (charger protection domain down/up) then oopsed in
  `typec_set_orientation()`.
- `bus: mhi: pci_generic`: the Foxconn T99W175 is kept out of D3cold, so it
  stays powered in M3 across suspend and keeps working after resume.
- `wifi: ath11k`: when a firmware restart failed (no WMI ready event after
  a hibernation restore), the error path freed the `ieee80211_hw` that
  mac80211 still had registered. The next crash recovery then oopsed in
  `ath11k_dp_rx_pdev_free()` with `core_lock` held, and removing the
  driver blocked forever.

USB controllers are allowed to runtime suspend through a udev rule (dwc3
leaves that policy to userspace). Idle controllers otherwise hold CX at
nominal and keep DDR at about 1 GHz, awake and asleep.

### Deeper s2idle

The `deepsleep` series (7.3 only) releases what Linux still holds through
s2idle, so the application processor no longer keeps CX, XO or DDR up:
```nix
hardware.x13s.patches.deepsleep.enable = true;
```

- PCIe and the USB glue keep their `required-opps` CX vote (nominal)
  through system suspend; genpd only drops it on runtime suspend. Both
  now drop it in suspend and restore it on resume.
- The QMP USB PHYs only gate their aux clocks (fed from the RPMh XO
  clock) and enter wake-detect mode in runtime suspend, which does not
  happen during system suspend. They now do the same in late suspend.
- The Type-C HS PHYs take `ref` straight from RPMh XO and keep it from
  `phy_init()` to `phy_exit()`. They now gate it in late suspend.
- The GMU never binds a driver, so GCC and GPUCC never reach
  `sync_state()` and unused GDSCs (UFS, MMNOC TBUs) stay powered. This is
  a backport of Akhil P Oommen's RFT v1 series "drm/msm: Attach a driver
  to GMU" (`20260513-gmu-sync-state-fix-v1`). v2 needs a newer drm/msm.

With the series applied, APPS votes XO, CX and every bandwidth node to
zero in s2idle and the cluster enters its AOSS sleep state. The SoC
counters (`/sys/kernel/debug/qcom_stats/{aosd,cxsd,ddr}`) still stay at 0,
so another subsystem still holds the SoC up. Suspended draw was roughly
1 W (about 40 hours from full) before the USB PHY and GMU patches were
added; it has not been measured since, and the 1% gauge makes the figure
coarse.

### Open issues

- **SoC deep states never counted.** `aosd`, `cxsd` and `ddr` stay at 0
  even though APPS releases everything. The SLPI never sleeps
  (`qcom_stats/slpi` count 0), but stopping it, and the CDSP with it,
  changes nothing. The ADSP is untested (see below). It is also possible
  that this firmware does not update these counters at all.
- **Restarting the ADSP crashed the kernel** in `typec_set_orientation()`.
  Fixed in the `bugfix` series.
- **WWAN was lost after D3cold.** Fixed in the `bugfix` series.
- **Disabling wakeup on a Type-C controller resets the machine in
  s2idle.** With the dwc3 core's wakeup disabled on a combo-PHY
  controller (`a6f8800.usb`, likely `a8f8800.usb` too), the firmware
  takes a warm reset after entering s2idle. The multiport controller
  is not affected. Leave controller wakeup enabled.
- **The `deepsleep` series has only been tested over short suspend
  cycles.** It has not had a long multi-cycle stability run.
- **suspend-then-hibernate has not been tested end to end.** See
  [Hibernation](#hibernation).

## Hibernation

Hibernation works from 7.4-rc3 with the `hibernate` series, which has no
baseline for older kernels:
```nix
hardware.x13s.patches.hibernate.enable = true;
```

The series does not depend on any other series. It also needs swap at
least the size of the image. With a swap file and systemd in the initrd,
nothing else has to be configured: systemd records the swap device and
offset in the `HibernateLocation` EFI variable, and the initrd resumes
from that, so `resume=` and `resume_offset=` are not needed.
```nix
swapDevices = [ { device = "/var/lib/swapfile"; size = 32 * 1024; } ];
```

Hibernation powers the SoC off, and the kernel that loads the image has
usually not set up the hardware the way the restored kernel left it. Most
of the series puts that state back on restore:

- Interrupts: GIC distributor SPI configuration, ITS device mappings and
  INVALL, LPI tables in a fixed reserved region (the GIC-600 cannot
  disable LPIs once enabled, so both kernels must use the same tables),
  PMIC arbiter interrupt configuration, TLMM pin configuration.
- Memory and interconnect: caches cleaned to the point of coherency for
  the restored image, LLCC slices, RPMh votes, bandwidth monitors, SMMU
  context banks (programmed before stream mapping) and ACTLRs.
- Remote processors: the ADSP, CDSP and SLPI are unbound before the image
  is taken and bound again afterwards, so their LPASS consumers follow;
  smp2p starts over, and two soundwire fixes make the controller survive
  the unbind.
- Display and GPU: the display subsystem is reset, a DP pixel clock that
  lost its rate is programmed again, and the GPU RSC, zap shader and
  secure init are restored.
- PCIe, NVMe and USB: controllers are powered down when freezing and
  initialized from scratch on restore (genpd now calls the requested
  noirq callback for that), the NVMe host memory buffer is not claimed as
  unchanged, the PCIe PHYs vote for L9D and the USB1 combo PHY for L6B
  (both taken from the Windows DSDT), dwc3 and the root hub PHYs are
  initialized again, and xhci no longer oopses on a URB for a device that
  failed to reset.
- Firmware and peripherals: SHM bridges and QSEE app IDs are registered
  again (EFI variables are lost otherwise), the GENI UART, the WCN6855
  Bluetooth controller and the WWAN modem are set up again. The modem
  reboots on restore; MHI keeps pciehp from tearing it down while it does.
- Restore path: wake IRQs are not armed while the restore kernel quiesces
  (the Wi-Fi slot's WAKE# aborted every restore with -EBUSY), and irq_work
  queued just before the snapshot runs again after the restore.

Known issues:

- **The RTC alarm does not power the machine on from a hibernation in
  `shutdown` mode.** Press the power button to resume from a powered-off
  hibernation.
- After a restore the MHI modem's first runtime suspend can fail once with
  `failed to suspend device: -16`; runtime PM retries and succeeds.

## TPM
Currently TPM does not work on the mainline kernel. Disable in your config to help boot speed.

[esp0xdeadbeef](https://github.com/esp0xdeadbeef) has a set of [kernel patches](https://github.com/esp0xdeadbeef/nixos/blob/72060c0f01456f4f3038fa276c1173dcee123c1d/nixos/laptop/l-portal/hardware/tpm.nix#L24) to get TPM working for the x13s. Make sure to use the same pinned version of nixpkgs as kernel patches do not always apply across kernel updates. Expect building the kernel with the patches to take several hours. Patches may not have been reviewed by kernel maintainers.

Enable the TPM patches with the following config:
```nix
hardware.x13s.patches.tpm.enable = true;
```

## USB-C DisplayPort Alt Mode

Without Multi-Stream Transport (MST) a dock drives one external display.
The `mst` series (7.4-rc3 and later) adds it, so a dock can drive two
monitors from one USB-C port:
```nix
hardware.x13s.patches.mst.enable = true;
```

7.4 already carries the MST groundwork (stream ids, the p1-p3 register
blocks, the sc8280xp `stream_1_pixel` clocks). The series adds, unchanged:

- Dmitry Baryshkov, "drm: handle IRQ_HPD events correctly" v8
  (`20261024-hpd-irq-events-v8-0-6ee949e7a384@oss.qualcomm.com`), 0001-0009
- Yongxing Mou, "drm/msm/dp: Add MST support for MSM chipsets" v9
  (`20261119-msm-dp-mst-v9-0-ca61be4edfc3@oss.qualcomm.com`), 0010-0038

plus two of our own:

- 0039 restores the MST streams after system suspend. Without it the
  streams resume on an untrained link and the next modeset deadlocks the
  display.
- 0040 stops the MST sideband I2C adapters from probing the display
  controller's DT children as I2C clients (`of_i2c: modalias failure`).

Tested with a ThinkPad USB-C dock (40B7) and two 1920x1080 monitors,
across s2idle and monitor power-off/on.

Known issues:

- At login one MST monitor can fail the compositor's first atomic test
  (EINVAL) and stay off until it is replugged.
- Hot-unplugging the dock while the MST streams were stuck (before 0039)
  crashed the machine. A plain unplug with working streams has not been
  tested deliberately.

## Video Acceleration

Additional video acceleration will come from Iris support.
https://lore.kernel.org/linux-media/?q=sc8280xp+iris

## Virtualisation

We have an el2 devicetree. `slbounce` *may* be able to get kvm working.
Other devices may have issues with working as expected.

## Wi-Fi
Wi-Fi MAC address is automatically generated.
The MAC address is based on the system's machine-id.


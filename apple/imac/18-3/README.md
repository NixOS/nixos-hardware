# Apple iMac18,3 (Retina 5K, 27-inch, 2017)

## Audio

This profile provides optional support for the Cirrus Logic CS8409
audio codec using the out-of-tree [snd_hda_mac](https://github.com/ch-benard/snd_hda_mac)
driver.

Enable audio support with:

```nix
hardware.apple.imac18-3.audio.enable = true;
```

The driver is built against the configured kernel and installed
through `boot.extraModulePackages`.

Audio support is disabled by default.

### Tested configuration

The standalone audio module was tested on the following configuration:

| Component | Version |
|-----------|---------|
| Model | iMac18,3 |
| NixOS | 26.11 |
| Linux kernel | 7.4.0 |
| Audio server | PipeWire |
| Session manager | WirePlumber |

### Compatibility

The driver depends on kernel-specific HDA interfaces.
Compatibility with other kernel versions has not been verified.

## References

- [Upstream audio driver](https://github.com/ch-benard/snd_hda_mac)
- [Standalone NixOS integration](https://github.com/mutahir/imac18-3-cs8409-nixos)

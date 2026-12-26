{ lib, ... }:

{
  imports = [ ../t14s-common.nix ];

  hardware.deviceTree.name = lib.mkDefault "qcom/x1e78100-lenovo-thinkpad-t14s-oled.dtb";
}

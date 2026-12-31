{ config, lib, ... }:

{
  imports = [
    ../../../common/pc/laptop
    ../../../common/pc/ssd
    ../../../common/hidpi.nix
    ../../win-max-2/2023/bmi260
  ];

  hardware.sensor.iio.bmi260.enable = lib.mkDefault true;

  #see README
  boot.blacklistedKernelModules = lib.mkIf config.hardware.sensor.iio.bmi260.enable [
    "bmi160_spi"
    "bmi160_i2c"
    "bmi160_core"
  ];
  hardware.sensor.iio.enable = lib.mkIf config.hardware.sensor.iio.bmi260.enable true;
}

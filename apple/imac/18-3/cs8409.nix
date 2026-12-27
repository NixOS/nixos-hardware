{
  config,
  lib,
  pkgs,
  ...
}:

let
  kernel = config.boot.kernelPackages.kernel;

  cs8409 = pkgs.stdenv.mkDerivation {
    pname = "snd-hda-codec-cs8409-apple";
    version = "54526b8";

    src = pkgs.fetchFromGitHub {
      owner = "ch-benard";
      repo = "snd_hda_mac";
      rev = "54526b8129d28abf05f09c014b1d2761a5236231";
      hash = "sha256-4FgDTdtXCy+g5aQTbzvo4A5sVV2Y7Fp7APH6X4EaXfU=";
    };

    nativeBuildInputs = kernel.moduleBuildDependencies;

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild

      mkdir -p build

      tar -xf ${kernel.src} \
        --strip-components=2 -C build/ \
        linux-${kernel.version}/sound/hda

      cp makefiles/Makefile build/hda/Makefile
      cp makefiles/Makefile_common build/hda/common/Makefile
      cp makefiles/Makefile_codecs build/hda/codecs/Makefile
      cp makefiles/Makefile_cirrus build/hda/codecs/cirrus/Makefile

      for header in cirrus_apple.h \
        patch_cirrus_boot84.h \
        patch_cirrus_new84.h \
        patch_cirrus_real84.h \
        patch_cirrus_hda_generic_copy.h \
        patch_cirrus_real84_i2c.h; do
        cp patch_cirrus/$header build/hda/codecs/cirrus/
      done

      (
        cd build/hda
        patch -p1 < ../../patch_cs8409.c.diff
        patch -p1 < ../../patch_cs8409.h.diff
      )

      make \
        KERNELBUILD=${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
        KBUILD_EXTRA_CFLAGS='"-DAPPLE_PINSENSE_FIXUP -DAPPLE_CODECS -DCONFIG_SND_HDA_RECONFIG=1 -Wno-unused-variable -Wno-unused-function -DHAVE_JACKTBL_LINKED_LIST"'

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/lib/modules/${kernel.modDirVersion}/updates

      cp build/hda/codecs/cirrus/snd-hda-codec-cs8409.ko \
        $out/lib/modules/${kernel.modDirVersion}/updates/

      runHook postInstall
    '';
  };

in
{
  options.hardware.apple.imac18-3.audio.enable =
    lib.mkEnableOption "Apple iMac18,3 CS8409 audio support";

  config = lib.mkIf config.hardware.apple.imac18-3.audio.enable {
    boot.extraModulePackages = [ cs8409 ];
  };
}

# Bosgame M5

Mini PC with an AMD Ryzen AI MAX+ 395 ("Strix Halo") and Radeon 8060S
(`gfx1151`) integrated GPU. Board notes:
<https://strixhalo.wiki/Hardware/PCs/Bosgame_M5/>

The shared [Strix Halo module](../../common/cpu/amd/strix-halo) selects
`linuxPackages_latest` when nixpkgs' default kernel is older than 6.18.4
(required for the Strix Halo KFD/ROCm fixes; 6.15+ has working `amdgpu`).

# Common settings for AMD Strix Halo (Ryzen AI Max 300 series) systems.
{ ... }:

{
  imports = [
    ../.
    ../pstate.nix
    ../../../gpu/amd
  ];
}

{ pkgs, ... }:

{
  programs.dank-material-shell.plugins.govee.src = (pkgs.callPackage ./plugins { }).govee;
}

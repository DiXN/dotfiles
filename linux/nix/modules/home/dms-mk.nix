{ pkgs, ... }:

let
  plugins = pkgs.callPackage ./plugins { };
  broadlink-cli = pkgs.writeShellScriptBin "broadlink_cli" ''
    exec ${pkgs.python3.withPackages (p: [ p.broadlink ])}/bin/python3 ${pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/mjg59/python-broadlink/0.19.0/cli/broadlink_cli";
      sha256 = "1n6ld82r67fq8m5jjf26x91vvmniqcbv4d54zdrcj03gl072ihzp";
    }} "$@"
  '';
in
{
  home.packages = [ broadlink-cli pkgs.pulseaudio ];

  programs.dank-material-shell = {
    plugins = {
      ampPower = {
        src = plugins.ampPower;
        settings.idleSeconds = 2;
      };
      rgbTemp = {
        src = plugins.rgbTemp;
        settings.brightness = 10;
      };
      "display-switcher".src = plugins.display;
    };

    settings.controlCenterWidgets = [
      { id = "plugin_display-switcher"; enabled = true; width = 50; }
    ];
  };
}

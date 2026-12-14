{ config, pkgs, ... }:

let
  home = config.users.users.mk.home;
  faugusConfig = pkgs.writeText "faugus-config.json" (builtins.toJSON {
    default-prefix = "${home}/.wine";
    mangohud = "True";
    default-runner = "Proton-GE Latest";
    discrete-gpu = "True";
    system-tray = "True";
    labels-enabled = "True";
    wayland-driver = "True";
    wow64-enabled = "True";
    language = "en_US";
    logging-warning = "True";
    donate-last = "2026-09";
  });
  faugusEnvar = pkgs.writeText "faugus-envar.json" "[]";
in
{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  hardware.steam-hardware.enable = true;

  programs.steam = {
    enable = true;
    extraCompatPackages = with pkgs; [ proton-ge-bin ];
  };

  systemd.tmpfiles.rules = [
    "d ${home}/.local 0755 mk users -"
    "d ${home}/.config 0755 mk users -"
    "d ${home}/.local/share 0755 mk users -"
    "d ${home}/.local/share/Steam 0755 mk users -"
    "d ${home}/.local/share/Steam/steamapps/common 0755 mk users -"
    "d ${home}/.config/faugus-launcher 0755 mk users -"
    "C+ ${home}/.config/faugus-launcher/config.json 0600 mk users - ${faugusConfig}"
    "C+ ${home}/.config/faugus-launcher/envar.json 0600 mk users - ${faugusEnvar}"
  ];

  environment.systemPackages = with pkgs; [
    wineWow64Packages.stable
    winetricks
    steam-run
    faugus-launcher
    umu-launcher
  ];
}

{ lib, ... }:

{
  imports = [
    ./common/container.nix
    ../modules/nixos/base.nix
    ../modules/nixos/gui.nix
    ../modules/nixos/containers.nix
    ../modules/nixos/gaming.nix
    ../modules/nixos/yubikey.nix
    ../modules/nixos/time-tracker.nix
  ];

  networking.hostName = "mk-nix-sys";

  # No local pcscd: the host daemon serves the shared socket.
  services.pcscd.enable = lib.mkForce false;
  home-manager.users.mk.systemd.user.services.time-tracker.Install.WantedBy = lib.mkForce [ ];

  home-manager.users.mk.programs.zen-browser.profiles.mk.mods = lib.mkForce [];
}

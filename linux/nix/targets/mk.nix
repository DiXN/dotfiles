{ pkgs, ... }:

{
  imports = [
    ./common/vm.nix
    ../modules/nixos/base.nix
    ../modules/nixos/gui.nix
    ../modules/nixos/containers.nix
    ../modules/nixos/yubikey.nix
    ../modules/nixos/time-tracker.nix
  ];

  networking.hostName = "mk-vm";

  boot.kernelModules = [ "kvm-amd" ];

  home-manager.users.mk.imports = [
    ../modules/home/dms-lan.nix
    ../modules/home/dms-mk.nix
  ];

  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/70-msi-mystic-light.rules" ''
      SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1462", ATTRS{idProduct}=="7d75", TAG+="uaccess"
    '')
  ];
}

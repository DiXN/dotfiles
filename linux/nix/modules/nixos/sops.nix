{ config, ... }:

let
  ssh = "${config.users.users.mk.home}/.ssh";
in
{
  sops = {
    defaultSopsFile = ../../secrets.yaml;

    secrets.nas = {
      path = "${ssh}/nas";
      owner = "mk";
      group = "users";
      mode = "0600";
    };

    secrets.nas_pub = {
      path = "${ssh}/nas.pub";
      owner = "mk";
      group = "users";
      mode = "0644";
    };

    secrets.ssh_config = {
      path = "${ssh}/config";
      owner = "mk";
      group = "users";
      mode = "0600";
    };
  };
}

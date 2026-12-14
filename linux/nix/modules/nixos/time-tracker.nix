{ config, lib, ... }:

let
  db = [ "time_tracker_db_user" "time_tracker_db_password" "time_tracker_db_name" ];
in
{
  home-manager.users.mk.imports = [ ../home/time-tracker.nix ];

  sops.secrets = lib.genAttrs db (k: { key = "timeTracker/${k}"; });

  sops.templates."time_tracker.toml" = {
    content = with config.sops.placeholder; ''
      [postgres]
      url = "10.0.0.5"
      user = "${time_tracker_db_user}"
      password = "${time_tracker_db_password}"
      database = "${time_tracker_db_name}"
    '';
    path = "${config.users.users.mk.home}/.config/time_tracker/env.toml";
    owner = "mk";
    mode = "0600";
  };
}

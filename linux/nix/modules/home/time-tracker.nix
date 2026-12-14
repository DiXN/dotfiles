{ lib, pkgs, ... }:

{
  systemd.user.services.time-tracker = {
    Unit = {
      Description = "Time Tracker";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      WorkingDirectory = "%h/.config/time_tracker";
      ExecStart = lib.getExe pkgs.time-tracker;
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}

{ config, lib, pkgs, inputs, ... }:

let
  cfg = config.programs.dank-material-shell;
  plugins = pkgs.callPackage ./plugins { };
  changelogSource = builtins.readFile "${inputs.dms}/quickshell/Services/ChangelogService.qml";
  changelogMatch = builtins.match ".*currentVersion: \"([^\"]+)\".*" changelogSource;
  changelogVersion = if changelogMatch == null then throw "ChangelogService.qml: currentVersion not found" else builtins.head changelogMatch;
in
{
  imports = [
    inputs.dms.homeModules.dank-material-shell
    inputs.dms.homeModules.niri
  ];

  home.packages = [ pkgs.curl ];

  xdg.configFile."DankMaterialShell/.changelog-${changelogVersion}".text = "";

  programs.dank-material-shell = {
    enable = true;

    settings = {
      configVersion = 16;

      currentThemeName = "dynamic";
      currentThemeCategory = "dynamic";

      popupTransparency = 0.92;
      dockTransparency = 0.75;
      widgetBackgroundColor = "sth";

      cornerRadius = 12;

      animationSpeed = 2;

      centeringMode = "geometric";

      fontScale = 1.15;

      useAutoLocation = true;
      networkPreference = "ethernet";

      launcherLogoMode = "os";

      showDock = true;
      dockSmartAutoHide = true;
      dockGroupByApp = true;
      dockPosition = 3;
      dockMargin = 10;
      dockLauncherEnabled = true;

      notificationOverlayEnabled = true;

      mediaSize = 2;
      spotlightModalViewMode = "grid";

      showWorkspaceApps = true;
      runningAppsCurrentWorkspace = false;

      controlCenterWidgets = map (id: { inherit id; enabled = true; width = 50; }) [
        "volumeSlider"
        "brightnessSlider"
        "wifi"
        "bluetooth"
        "audioOutput"
        "audioInput"
        "darkMode"
      ];

      barConfigs = [
        {
          id = "default";
          name = "Main Bar";
          enabled = true;
          position = 0;
          screenPreferences = [ "all" ];
          showOnLastDisplay = true;
          leftWidgets = [
            { id = "launcherButton"; enabled = true; }
            { id = "workspaceSwitcher"; enabled = true; }
            { id = "focusedWindow"; enabled = true; }
          ];
          centerWidgets = [
            { id = "music"; enabled = true; }
            { id = "clock"; enabled = true; }
            { id = "weather"; enabled = true; }
          ] ++ map (id: { inherit id; enabled = true; }) (lib.filter (id: cfg.plugins.${id}.enable or false) [
            "cod4-server-browser"
            "yubikeyOath"
            "govee"
            "timeTracker"
          ]);
          rightWidgets = [
            { id = "privacyIndicator"; enabled = true; }
            { id = "systemTray"; enabled = true; }
            { id = "clipboard"; enabled = true; }
            { id = "notificationButton"; enabled = true; }
            { id = "battery"; enabled = true; }
            { id = "cpuUsage"; enabled = true; }
            { id = "controlCenterButton"; enabled = true; }
          ];
          spacing = 4;
          innerPadding = 8;
          bottomGap = 4;
          widgetTransparency = 0.85;
          borderEnabled = true;
          borderColor = "secondary";
          borderThickness = 1;
          fontScale = 1.15;
          showOnWindowsOpen = true;
          openOnOverview = true;
          maximizeDetection = true;
          clickThrough = true;
        }
      ];
    };

    systemd.enable = false;

    niri = {
      enableKeybinds = false;
      enableSpawn = true;

      includes = {
        enable = false;
        override = true;
        originalFileName = "hm";
        filesToInclude = [
          "alttab"
          "binds"
          "colors"
          "layout"
          "outputs"
          "wpblur"
        ];
      };
    };

    plugins."yubikeyOath" = {
      enable = true;
      src = plugins.yubikeyOath;
      # Declared here because plugin_settings.json is store-managed
      # (managePluginSettings); UI toggles won't persist across rebuilds.
      settings = {
        enabled = true;
        copyDigitsOnly = true;
        showUsernames = true;
        codeGrouping = "half";
      };
    };

    plugins."cod4-server-browser".src = plugins.cod4;
    plugins."timeTracker".src = plugins.timeTracker;

    enableSystemMonitoring = true;
  };
}

{
  description = "NixOS configuration";

  nixConfig = {
    extra-substituters = [
      "https://niri.cachix.org"
      "https://nix-community.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      # IMPORTANT: we're using "libgbm" and is only available in unstable so ensure
      # to have it up to date or simply don't specify the nixpkgs input
      inputs.nixpkgs.follows = "nixpkgs";
    };

    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim-config = {
      url = "github:mkalts/nixvim-config";
    };
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dots-repo = {
      url = "github:dixn/dotfiles/chezmoi";
      flake = false;
    };
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    time-tracker = {
      url = "github:DiXN/TimeTracker/dms-plugin";
      flake = false;
    };
    # Foreign-distro GL compat (nixGL). Only consumed by the foreign-distro homeConfigurations.
    nixGL = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, home-manager, niri, nixvim-config, sops-nix, disko, firefox-addons, dms, nixGL, llm-agents, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      inherit (nixpkgs) lib;

      overlays = [
        niri.overlays.niri
        firefox-addons.overlays.default
        llm-agents.overlays.shared-nixpkgs
        (final: prev: {
          nixvim = nixvim-config.packages.${system}.default;
          time-tracker = final.callPackage ./pkgs/time-tracker.nix { src = inputs.time-tracker; };
        })
      ];

      mk = pkgs.writeShellApplication {
        name = "mk";
        runtimeInputs = with pkgs; [ git nix sshpass nixos-rebuild pciutils usbutils qemu jq disko.packages.${system}.disko ];
        runtimeEnv = {
          OVMF_VARS = "${pkgs.OVMF.variables}";
          OVMF_CODE = "${pkgs.OVMF.firmware}";
          MESA = "${pkgs.mesa}";
        };
        excludeShellChecks = [ "SC2054" "SC2164" ];
        text = builtins.readFile ./scripts/mk.sh;
      };

      app = name: script: { type = "app"; program = toString (pkgs.writeShellScript name script); };

      mkSystem = name: extraModules:
        lib.nixosSystem {
          inherit system;
          specialArgs = { inherit inputs; };
          modules = [
            ./targets/${name}.nix
            sops-nix.nixosModules.sops
            {
              nixpkgs.overlays = overlays ++ [
                (final: prev: {
                  aggregateModules = modules: let
                    agg = prev.aggregateModules modules;
                    kernel = builtins.head modules;
                  in
                    if kernel ? target then agg // { inherit (kernel) target; } else agg;
                })
              ];
            }
            home-manager.nixosModules.home-manager {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "bck";
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.mk.imports = [
                ./modules/home/common.nix
              ];
            }
          ] ++ extraModules;
        };

      mkHost = name: mkSystem name [
        disko.nixosModules.disko
        {
          disko.devices.disk.my-disk.imageName = name;
          disko.devices.disk.my-disk.imageSize = "100G";
        }
      ];

      # Standalone home-manager for foreign distros (e.g. Arch). The NixOS
      # hosts above do NOT evaluate any of this.
      #   home-manager switch --flake .#mk-nix
      # Nvidia instead of Intel: HM_NIXGL=nixGLNvidia (needs --impure).
      mkForeign = user: home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          inherit system;
          overlays = overlays ++ [ (import ./overlays/nixgl-compat.nix { inherit nixGL dms; }) ];
        };
        extraSpecialArgs = { inherit inputs; };
        modules = [
          {
            home.username = user;
            home.homeDirectory = "/home/${user}";
          }
          ./modules/home/common.nix
          ./modules/home/niri.nix
          ./modules/home/shell.nix
          ./modules/home/terminals.nix
          ./modules/home/dms.nix
          ({ pkgs, ... }: {
            programs.dank-material-shell.package = pkgs.dms-shell-nixgl;
          })
        ];
      };

    in {
      nixosConfigurations = {
        mk = mkHost "mk";
        notebook = mkHost "notebook";
        nspawn = mkSystem "nspawn" [ ];
      };

      homeConfigurations = lib.genAttrs [ "mk-nix" "mk" ] mkForeign;

      formatter.${system} = pkgs.nixfmt-tree;

      checks.${system} = lib.mapAttrs (_: c: c.config.system.build.toplevel) self.nixosConfigurations // {
        home = self.homeConfigurations.mk-nix.activationPackage;
        deadnix = pkgs.runCommand "deadnix" { } "${lib.getExe pkgs.deadnix} --fail --no-lambda-arg ${./.} && touch $out";
      };

      apps.${system} = {
        default = { type = "app"; program = lib.getExe mk; };
        disko = { type = "app"; program = lib.getExe disko.packages.${system}.disko; };
        image = app "image" "exec ${lib.getExe mk} image";
        test-vm = app "test-vm" "exec ${lib.getExe mk} vm";
        vm-switch = app "vm-switch" ''exec ${lib.getExe mk} "''${1:-test}"'';
      };
    };
}

{
  description = "Meu-Nix'NixOS-Hyprland";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    alejandra.url = "github:kamadorueda/alejandra/4.0.0";
    alejandra.inputs.nixpkgs.follows = "nixpkgs";
    nixvim.url = "github:nix-community/nixvim/073d2ee99c5de9550b2b9ee597abf9dd7eadefca";
    nixvim.inputs.nixpkgs.follows = "nixpkgs";
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = inputs @ {
    self,
    nixpkgs,
    niri,
    ...
  }: let
    system = "x86_64-linux";
    host = "myrouter";
    username = "pc120";
    pkgs = import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;
      };
    };
    hyprbarPkg = pkgs.callPackage ./pkgs/hyprbar.nix {};
  in {
    packages.${system} = {
      hyprbar = hyprbarPkg;
    };
    nixosConfigurations = {
      "${host}" = nixpkgs.lib.nixosSystem rec {
        specialArgs = {
          inherit system;
          inherit inputs;
          inherit username;
          inherit host;
        };
        modules = [
          ./hosts/${host}/config.nix
          ./modules/overlays.nix
          ./modules/quickshell.nix
          ./modules/packages.nix
          {nixpkgs.config.allowBroken = true;}
          ./modules/fonts.nix
          ./modules/portals.nix
          ./modules/theme.nix
          ./modules/ly.nix
          ./modules/nh.nix
          ./modules/polkit.nix
          ./modules/overlays/python-svg-fix.nix
          # ✅ cache permanente
          {
            nix.settings = {
              # Sem fetch do registry em channels.nixos.org: snapshot local via environment.etc abaixo
              flake-registry = "/etc/nix/flake-registry.json";
              extra-substituters = [
                "https://niri.cachix.org"
                "https://hyprland.cachix.org"
              ];
              extra-trusted-public-keys = [
                "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
                "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
              ];
            };
          }
          # ✅ sessões para o ly
          {
            environment.etc = {
              "nix/flake-registry.json".source = ./flake-registry.json;
              "wayland-sessions/niri.desktop".text = ''
                [Desktop Entry]
                Name=niri
                Comment=A scrollable-tiling Wayland compositor
                Exec=niri-session
                Type=Application
              '';
              "wayland-sessions/hyprland.desktop".text = ''
                [Desktop Entry]
                Name=Hyprland
                Comment=A dynamic tiling Wayland compositor
                Exec=start-hyprland
                Type=Application
              '';
            };
          }
          inputs.catppuccin.nixosModules.catppuccin
          inputs.home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.backupFileExtension = "hm-backup-20261220";
            home-manager.extraSpecialArgs = {
              inherit inputs system username host;
            };
            home-manager.users.${username} = {
              home.username = username;
              home.homeDirectory = "/home/${username}";
              home.stateVersion = "24.05";
              imports = [
                ./modules/home/default.nix
                inputs.niri.homeModules.niri
              ];
            };
          }
        ];
      };
    };
    formatter.x86_64-linux = inputs.alejandra.defaultPackage.x86_64-linux;
  };
}

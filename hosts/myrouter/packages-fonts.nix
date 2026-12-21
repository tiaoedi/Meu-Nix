# 💫 https://github.com/JaKooLit 💫 #
# Packages for this host only
{pkgs, ...}: let
  python-packages = pkgs.python3.withPackages (
    ps:
      with ps; [
        requests
        pyquery # needed for hyprland-dots Weather script
        pygobject3 # browser-login-watch.py (gi.repository.GLib)
        capstone # user pip
        lz4 # user pip
        proxmoxer # user pip
        scapy # user pip
        speedtest-cli # user pip
        tkinter # hrprbar-config (Configurações do Hyprland)
        pillow # hrprbar-config
      ]
  );
in {
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages =
    (with pkgs; [
      # System Packages
      fastfetch
      xorg.libXcursor # hrprbar-config (Configurações do Hyprland)
    ])
    ++ [
      python-packages
    ];

  programs = {
    steam = {
      enable = true;
      gamescopeSession.enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;
    };
  };
}

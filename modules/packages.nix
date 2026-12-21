{
  pkgs,
  inputs,
  host,
  ...
}: {
  services.power-profiles-daemon.enable = true;

  programs = {
    hyprland = {
      enable = true;
      withUWSM = false;
      #package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland; #hyprland-git
      #portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland; #xdph-git

      portalPackage = pkgs.xdg-desktop-portal-hyprland; # xdph none git
      xwayland.enable = true;
    };
    zsh.enable = true;
    firefox.enable = false;
    waybar.enable = false; #started by Hyprland dotfiles. Enabling causes two waybars
    hyprlock.enable = true;
    dconf.enable = true;
    seahorse.enable = true;
    fuse.userAllowOther = true;
    mtr.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    git.enable = true;
    tmux.enable = true;
    nm-applet.indicator = true;
    neovim = {
      enable = true;
      defaultEditor = false;
    };

    thunar.enable = true;
    thunar.plugins = with pkgs; [
      xfce4-exo
      mousepad
      thunar-archive-plugin
      thunar-volman
      tumbler
    ];
  };
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    alejandra
    onefetch
    atop
    go #needed for waybar-weather compile

    # Update flkake script
    (pkgs.writeShellScriptBin "update" ''
      cd ~/NixOS-Hyprland
      nh os switch -u -H ${host} .
    '')

    # Rebuild flkake script
    (pkgs.writeShellScriptBin "rebuild" ''
      cd ~/NixOS-Hyprland
      nh os switch -H ${host} .
    '')

    # clean up old generations
    (writeShellScriptBin "ncg" ''
      nix-collect-garbage --delete-old && sudo nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot
    '')

    # Hyprland Stuff
    hypridle
    hyprpolkitagent
    pyprland
    #uwsm
    hyprlang
    hyprshot
    hyprcursor
    mesa
    nwg-displays
    nwg-look
    waypaper
    waybar
    xdg-desktop-portal-gtk
    #waybar-weather
    hyprland-qt-support # for hyprland-qt-support

    #  Apps
    power-profiles-daemon
    loupe
    appimage-run
    bc
    wlsunset
    #libsForQt5.qt5.qtmultimedia
    kdePackages.kdenlive
    ffmpeg
    mediainfo
    kdePackages.qtmultimedia
    brightnessctl
    (btop.override {
      cudaSupport = true;
      rocmSupport = true;
    })
    bottom
    baobab
    btrfs-progs
    cmatrix
    distrobox
    dua
    duf
    cava
    cargo
    clang
    cmake
    cliphist
    cpufrequtils
    curl
    dysk
    eog
    eza
    findutils
    figlet
    #jellyfin-ffmpeg
    ffmpeg
    fd
    feh
    file-roller
    glib # for gsettings to work
    gsettings-qt
    git
    google-chrome
    gnome-system-monitor
    fastfetch
    jq
    gcc
    git
    gnumake
    grim
    grimblast
    inxi
    imagemagick
    killall
    qmplay2-qt6
    qtcreator
    ffmpeg
    mediainfo
    kdePackages.qt6ct
    kdePackages.qtwayland
    kdePackages.qtstyleplugin-kvantum # kvantum
    lazydocker
    lazygit
    libappindicator
    libnotify
    libsForQt5.qtstyleplugin-kvantum # kvantum
    libsForQt5.qt5ct
    (mpv.override {scripts = [mpvScripts.mpris];}) # with tray
    nvtopPackages.full
    openssl # required by Rainbow borders
    pciutils
    networkmanagerapplet
    #nitrogen
    #nvtopPackages.full
    pamixer
    pavucontrol
    playerctl
    polkit
    kdePackages.polkit-kde-agent-1
    tailscale
    firefox
    # Brave: ANGLE via Vulkan evita o crash GL da RX 580 e expõe encode H.264 por hardware.
    (brave.override { commandLineArgs = "--use-gl=angle --use-angle=vulkan --enable-features=AcceleratedVideoDecodeLinuxGL,AcceleratedVideoEncoder,Vulkan,DefaultANGLEVulkan,VulkanFromANGLE,WaylandWindowDecorations"; })
    # qt6ct
    #qt6.qtwayland
    #qt6Packages.qtstyleplugin-kvantum # kvantum
    # gsettings-qt
    rofi
    thunderbird
    dropbox
    gimp
    hyprcursor
    volantes-cursors
    numix-cursor-theme
    libreoffice-fresh
    oh-my-posh
    qalculate-gtk
    gpu-screen-recorder
    evince
    gtop
    dmidecode
    #bitwarden-desktop
    capitaine-cursors
    #libsForQt5.qt5.qttools
    python313Packages.tkinter
    genymotion
    xdg-desktop-portal-wlr
    xdg-desktop-portal-gnome
    nautilus
    wofi
    foot
    swaybg
    swayidle
    swaylock-effects
    swaylock
    #waylock
    xwayland-satellite
    telegram-desktop
    cmatrix
    hypnotix
    vscode
    podman-compose
    keepassxc
    gparted
    slurp
    swappy
    serie #git cli tool
    awww
    unzip
    wallust
    wdisplays
    wl-clipboard
    wlr-randr
    wlogout
    wget
    xarchiver
    yad
    yazi
    xdg-user-dirs #needed for copy.sh
    yt-dlp


    # Utils
    #browsr # file browser   # Fails python build 11/14/2025
    ctop # container top
    erdtree # great tree util run: erd
    frogmouth # cli markdown renderer A
    lstr # another tree util
    lolcat
    lsd # ls replacement util
    macchina # fetch tool
    mcat # show images in terminal
    mdcat # Markdown tool
    parallel-disk-usage # fast disk space tool run: pdu
    pik # Interactive process killer
    oh-my-posh
    ncdu # disk usage tool
    ncftp
    netop # network mon tool run: sudo netop
    ripgrep
    socat
    starship
    trippy # trace tool like mtr  run  sudo trip host/IP
    tldr
    tuptime # better uptime tool
    ugrep
    unrar
    v4l-utils
    obs-studio
    zoxide

    # Hardware related
    atop # monitoring tool
    bandwhich # network monitor run with sudo
    caligula # burn ISOs at cli FAST
    cpufetch
    cpuid
    cpu-x
    cyme #list USB devices - very handy
    gdu # Dusk usage
    glances # system monitor tool
    gping # Graphical ping tool
    htop # system monitor tool
    hyfetch
    ipfetch
    pfetch
    smartmontools
    acpilight
    #light
    lm_sensors
    mission-center
    nextcloud-client
    # Development related
    luarocks
    nh

    # Internet
    discord

    # Virtuaizaiton
    virt-viewer
    qemu
    libvirt
    virt-manager

    # Video
    vlc

    emacsPackages.kdeconnect

    # Terminals
    kitty
    wezterm
  ];
  environment.variables = {
    JAKOS_NIXOS_VERSION = "0.0.5";
    JAKOS = "true";
  };
}

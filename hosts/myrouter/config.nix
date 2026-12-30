{
  config,
  pkgs,
  lib,
  host,
  username,
  options,
  ...
}: let
  inherit (import ./variables.nix) keyboardLayout;
in {
  # O output "doc" do Python 3.14 falha com Sphinx 9 (arquivo de busca ausente).
  # Man/info permanecem instalados; docs opcionais não bloqueiam a geração.
  environment.extraOutputsToInstall = lib.mkForce ["man" "info"];

  imports = [
    ./hardware.nix
    ./users.nix
    ./packages-fonts.nix
    ./apps.nix
    ./proton-vpn.nix
    ../../modules/amd-drivers.nix
    ../../modules/nvidia-drivers.nix
    ../../modules/nvidia-prime-drivers.nix
    ../../modules/intel-drivers.nix
    ../../modules/vm-guest-services.nix
    ../../modules/local-hardware-clock.nix
    ../../modules/pipewire.nix
    ../../modules/daily-system-update.nix
  ];

  # BOOT related stuffV
  boot = {
    #kernelPackages = pkgs.linuxPackages_zen; # zen Kernel
    kernelPackages = pkgs.linuxPackages_latest;

    kernelParams = [
      "systemd.mask=systemd-vconsole-setup.service"
      "systemd.mask=dev-tpmrm0.device" # this is to mask that stupid 1.5 mins systemd bug
      "nowatchdog"
      "modprobe.blacklist=sp5100_tco" # watchdog for AMD
      "modprobe.blacklist=iTCO_wdt" # watchdog for Intel
      "androidboot.hardware=waydroid"
      "systemd.mask=dev-ttyS0.device"
      "systemd.mask=dev-ttyS1.device"
      "systemd.mask=dev-ttyS2.device"
      "systemd.mask=dev-ttyS3.device"
      "systemd.mask=dev-tpm0.device"
    ];
    kernelModules = ["btintel" "bluetooth" "ip_tables" "ip6_tables" "iptable_nat" "iptable_filter" "ipt_MASQUERADE" "ip6t_MASQUERADE"];

    initrd = {
      availableKernelModules = [
        "xhci_pci"
        "ahci"
        "nvme"
        "usb_storage"
        "usbhid"
        "sd_mod"
      ];
      kernelModules = [];
    };

    # Bootloader: systemd-boot na partição /boot (nvme0n1p2, 2G, FAT32,
    # convertida para ESP na instalação). A ESP antiga do Fedora (nvme0n1p1,
    # 600M) não é usada pelo NixOS.
    loader.systemd-boot = {
      enable = true;
      configurationLimit = 5;
    };
    loader.efi.efiSysMountPoint = "/boot";
    loader.efi.canTouchEfiVariables = true;
    loader.timeout = 5;

    # LVM no initrd (root e /home estão em /dev/mapper/fedora_myrouter-*)
    initrd.services.lvm.enable = true;

    # Make /tmp a tmpfs
    tmp = {
      useTmpfs = false;
      tmpfsSize = "30%";
    };

    # Appimage Support
    binfmt.registrations.appimage = {
      wrapInterpreterInShell = false;
      interpreter = "${pkgs.appimage-run}/bin/appimage-run";
      recognitionType = "magic";
      offset = 0;
      mask = ''\xff\xff\xff\xff\x00\x00\x00\x00\xff\xff\xff'';
      magicOrExtension = ''\x7fELF....AI\x02'';
    };

    plymouth.enable = true;
  };

  # Extra Module Options
  drivers = {
    amdgpu.enable = true;
    intel.enable = false;
    nvidia.enable = false;
    nvidia-prime = {
      enable = false;
      intelBusID = "";
      nvidiaBusID = "";
    };
  };

  vm.guest-services.enable = false;
  # RTC em UTC: em hora local o relógio adianta ~3h em boots (RTC lido como
  # local mas escrito em UTC), o que quebra DNSSEC e o loop de NTP/DNS.
  local.hardware-clock.enable = false;

  # zram: ~15 GiB de swap (memoryPercent = 48% de ~31,5 GiB de RAM).
  zramSwap = {
    enable = true;
    priority = 100;
    memoryPercent = 48;
    swapDevices = 1;
    algorithm = "zstd";
  };

  # networking
  networking = {
    networkmanager.enable = true;
    hostName = "myrouter";
    # Inclui servidores NTP por IP (1.1.1.1) para o relógio sincronizar mesmo
    # sem DNS no boot — evita o loop DNSSEC/NTP quando o relógio está errado.
    timeServers = options.networking.timeServers.default ++ ["pool.ntp.org" "1.1.1.1"];

    # Perfil cabeado declarativo: mantém a ordem Pi-hole (192.168.1.17)
    # antes do fallback 1.1.1.1 mesmo após rebuilds/reboots.
    networkmanager.ensureProfiles = {
      profiles."Conexão cabeada 1" = {
        connection = {
          id = "Conexão cabeada 1";
          uuid = "a7de8983-9758-3121-9a10-fbb391161d76";
          type = "ethernet";
          interface-name = "enp10s0";
          autoconnect-priority = -999;
        };
        ipv4 = {
          method = "manual";
          address1 = "192.168.1.17/24";
          gateway = "192.168.1.1";
          dns = "192.168.1.17;1.1.1.1;";
          ignore-auto-dns = true;
        };
        ipv6 = {
          method = "disabled";
          addr-gen-mode = "stable-privacy";
        };
      };
    };
  };

  networking.nftables.enable = true;

  # Set your time zone.
  services.automatic-timezoned.enable = true; # based on IP location

  # Select internationalisation properties.
  i18n.defaultLocale = "pt_BR.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pt_BR.UTF-8";
    LC_IDENTIFICATION = "pt_BR.UTF-8";
    LC_MEASUREMENT = "pt_BR.UTF-8";
    LC_MONETARY = "pt_BR.UTF-8";
    LC_NAME = "pt_BR.UTF-8";
    LC_NUMERIC = "pt_BR.UTF-8";
    LC_PAPER = "pt_BR.UTF-8";
    LC_TELEPHONE = "pt_BR.UTF-8";
    LC_TIME = "pt_BR.UTF-8";
  };

  services = {
    xserver = {
      enable = false;
      xkb = {
        layout = "us";
        variant = "intl";
      };
    };

    smartd = {
      enable = false;
      autodetect = true;
    };

    gvfs.enable = true;
    tumbler.enable = true;

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };

    #pulseaudio.enable = false; #unstable
    udev.enable = true;
    envfs.enable = true;
    dbus.enable = true;

    fstrim = {
      enable = true;
      interval = "weekly";
    };

    libinput.enable = true;

    rpcbind.enable = false;
    nfs.server.enable = false;

    openssh.enable = true;
    flatpak.enable = true;
    blueman.enable = true;

    #hardware.openrgb.enable = true;
    #hardware.openrgb.motherboard = "amd";

    fwupd.enable = true;

    upower.enable = true;

    gnome.gnome-keyring.enable = true;
  };

  systemd.services.flatpak-repo = {
    path = [pkgs.flatpak];
    script = ''
      flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    '';
  };

  powerManagement = {
    enable = true;
    cpuFreqGovernor = "schedutil";
  };

  # Extra Logitech Support
  hardware = {
    logitech.wireless.enable = false;
  };
  programs.solaar.enable = false;

  services.pulseaudio.enable = false; # stable branch

  # Bluetooth
  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          Experimental = true;
        };
      };
    };
  };

  # Security / Polkit
  security = {
    rtkit.enable = true;
    polkit.enable = true;
    polkit.extraConfig = ''
       polkit.addRule(function(action, subject) {
         if (
           subject.isInGroup("users")
             && (
               action.id == "org.freedesktop.login1.reboot" ||
               action.id == "org.freedesktop.login1.reboot-multiple-sessions" ||
               action.id == "org.freedesktop.login1.power-off" ||
               action.id == "org.freedesktop.login1.power-off-multiple-sessions"
             )
           )
         {
           return polkit.Result.YES;
         }
      })
    '';
  };
  security.pam.services.swaylock = {
    text = ''
      auth include login
    '';
  };

  # Cachix, Optimization settings and garbage collection automation
  nix = {
    settings = {
      auto-optimise-store = true;
      max-jobs = "auto";
      cores = 0;
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      substituters = [
        "https://cache.nixos.org"
        "https://hyprland.cachix.org"
        "https://niri.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "niri.cachix.org-1:Wv0OmO7PsuocRKzfDoJ3mulSl7Z6oezYhGhR+3W2964="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      # Sem --delete-older-than: apagar por idade removeria gerações
      # mantidas pela rotina diária (keep-3). Só paths inalcançáveis.
      options = "";
    };
  };

  programs.kdeconnect.enable = true;

  services.tailscale.enable = true;

  # Virtualization / Containers
  # Virtualization / Containers
  virtualisation.libvirtd = {
    enable = true;
    qemu.runAsRoot = true;
    extraConfig = ''
      secret_encryption_key_file = ""
    '';
  };
  programs.virt-manager.enable = true;
  virtualisation.waydroid.enable = true;
  services.qemuGuest.enable = true;
  services.spice-vdagentd.enable = true;
  systemd.services.libvirtd.serviceConfig.LoadCredentialEncrypted = lib.mkForce "";
  virtualisation.podman = {
    enable = false;
    dockerCompat = false;
    defaultNetwork.settings.dns_enabled = false;
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/libvirt/secrets 0700 root root -"
  ];

  systemd.services.libvirtd-credentials = {
    description = "Generate libvirtd encryption credentials";
    before = ["libvirtd.service"];
    wantedBy = ["libvirtd.service"];
    serviceConfig.Type = "oneshot";
    script = ''
      if [ ! -f /var/lib/libvirt/secrets/secrets-encryption-key ]; then
        ${pkgs.openssl}/bin/openssl rand 32 > /tmp/libvirt-rawkey
        systemd-creds encrypt --name=secrets-encryption-key /tmp/libvirt-rawkey /var/lib/libvirt/secrets/secrets-encryption-key
        rm /tmp/libvirt-rawkey
      fi
    '';
  };

  # OpenGL
  hardware.firmware = with pkgs; [linux-firmware];
  hardware.graphics = {
    enable = true;
  };

  console.keyMap = "us";

  virtualisation = {
    docker = {
      enable = true;
      autoPrune = {
        enable = true;
        dates = "weekly";
      };
    };
  };

  #virtualisation.docker = {
  # enable = true;
  #};
  systemd.services.docker = {
    after = ["network-online.target"];
    wants = ["network-online.target"];
  };

  systemd.services.fwupd-refresh.enable = false;
  systemd.timers.fwupd-refresh.enable = false;
  systemd.services.network-resume = {
    description = "Restart NetworkManager after resume";
    after = ["suspend.target" "hibernate.target"];
    wantedBy = ["suspend.target" "hibernate.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "/run/current-system/sw/bin/systemctl restart NetworkManager";
    };
  };
  # For Electron apps to use wayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  # For Hyprland QT Support
  environment.sessionVariables.QML_IMPORT_PATH = "${pkgs.hyprland-qt-support}/lib/qt-6/qml";

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [ ];
    allowedUDPPortRanges = [
      {
        from = 4000;
        to = 4007;
      }
    ];
    trustedInterfaces = ["virbr0" "waydroid0"];
    checkReversePath = false;
  };
  programs.dconf.enable = true;

  environment.variables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };
  fileSystems."/dev/binderfs" = {
    device = "binderfs";
    fsType = "binder";
    options = ["defaults"];
  };
  catppuccin.autoEnable = false;
  xdg.portal = {
    enable = true;
    extraPortals = [pkgs.xdg-desktop-portal-gtk];
    config.common.default = "*";
  };
  nixpkgs.config.permittedInsecurePackages = [
    "electron-39.8.10"
  ];
  system.stateVersion = "25.11"; # Data de Intalação= 16-02-2026
}

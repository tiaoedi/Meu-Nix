{
  config,
  pkgs,
  lib,
  ...
}: let
  # Emulador Android 16 (AVDs 005 e 005-PlayStore preservadas em ~/.android/avd
  # e system-images em ~/Android/Sdk, ambos em /home). O emulador vem do
  # nixpkgs (autoPatchelf/wrapper próprio para NixOS); o SDK root montado aqui
  # aponta as imagens do usuário para as ferramentas Nix (emulator/adb), sem
  # depender dos binários Fedora.
  androidSdk = pkgs.androidenv.composeAndroidPackages { includeSystemImages = false; };

  androidSdkRoot = pkgs.runCommand "myrouter-android-sdk-root" {} ''
    mkdir -p $out/platform-tools
    ln -s /home/pc120/Android/Sdk/system-images $out/system-images
    ln -s /home/pc120/Android/Sdk/platforms $out/platforms
    ln -s /home/pc120/Android/Sdk/build-tools $out/build-tools
    ln -s /home/pc120/Android/Sdk/cmdline-tools $out/cmdline-tools
    ln -s ${androidSdk.emulator}/libexec/android-sdk/emulator $out/emulator
    ln -s ${pkgs.android-tools}/bin/adb $out/platform-tools/adb
    ln -s ${pkgs.android-tools}/bin/fastboot $out/platform-tools/fastboot
  '';

  androidEmulator = pkgs.writeShellScriptBin "android-emulator" ''
    export ANDROID_HOME="${androidSdkRoot}"
    export ANDROID_SDK_ROOT="${androidSdkRoot}"
    export ANDROID_AVD_HOME="$HOME/.android/avd"
    export PATH="${androidSdk.emulator}/bin:${pkgs.android-tools}/bin:$PATH"
    exec ${androidSdk.emulator}/bin/emulator "$@"
  '';

  androidDesktopItems = [
    (pkgs.makeDesktopItem {
      name = "android-16-playstore";
      desktopName = "Android 16 - Play Store";
      comment = "Inicia a AVD Android 16 com Google Play Store";
      exec = "${androidEmulator}/bin/android-emulator -avd 005-PlayStore -gpu host";
      icon = "phone";
      terminal = false;
      categories = ["Development"];
    })
    (pkgs.makeDesktopItem {
      name = "android-16";
      desktopName = "Android 16";
      comment = "Inicia a AVD Android 16";
      exec = "${androidEmulator}/bin/android-emulator -avd 005 -gpu host";
      icon = "phone";
      terminal = false;
      categories = ["Development"];
    })
  ];
in {
  # Pacotes que existiam no Fedora (myrouter) e ainda não estavam no Meu-Nix.
  # Tudo aqui vem de nixpkgs; os itens que exigem build local estão descritos em
  # ANALISE-APPS-FEDORA.md (hyprbar já empacotado em pkgs/hyprbar.nix).
  # Genymotion 3.11 (nixpkgs) está em modules/packages.nix; dados ~/.Genymobile
  # preservados em /home.
  environment.systemPackages =
    (with pkgs; [
    # Android / emulação / virtualização
    android-tools
    scrcpy
    protontricks

    # ArtCraft (versões oficiais do nixpkgs)
    filmcraft
    gridcraft
    wordcraft
    pdfcraft
    photocraft
    # artcraft-launcher (craft-launcher 0.7.0) não existe no nixpkgs:
    # build local pelo flake em ~/artcraft-hyprbar/craft-launcher

    # Desktop / utilitários
    luciole
    proton-vpn
    # CLI oficial da Proton VPN (usado pelos wrappers ~/.local/bin/protonvpn e vpn)
    proton-vpn-cli
    fuzzel
    flameshot
    wtype
    chafa
    gum
    xclip
    remmina
    freerdp
    mpv
    hyprland-guiutils
    niri
    # quickshell já vem do input do flake

    # Rede / arquivos / containers
    cifs-utils
    nfs-utils
    arp-scan
    nmap
    tcpdump
    openvpn
    wireguard-tools
    docker-compose

    # Desenvolvimento / scripts
    # opencode 2.6.5 (npm global em ~/.npm-global, preservado em /home) roda
    # via programs.nix-ld (ELF Bun só precisa de glibc); o opencode do nixpkgs
    # fica como fallback caso o binário npm seja removido.
    opencode
    gh
    just
    meson
    ninja
    pkg-config
    nodejs
    yarn
    uv
    pipx
  ])
  ++ [
    androidEmulator
  ]
  ++ androidDesktopItems;

  # Permite rodar o opencode 2.6.5 preservado em ~/.npm-global (ELF Bun) e
  # outros binários dinâmicos do /home que dependam só de glibc/libstdc++.
  programs.nix-ld = {
    enable = true;
    libraries = lib.mkAfter [pkgs.glibc pkgs.stdenv.cc.cc.lib pkgs.vulkan-loader];
  };

  # VMs/QEMU usados pelo libvirt/virt-manager
  virtualisation.libvirtd.qemu.package = pkgs.qemu_kvm;

  # Cockpit e Samba estavam ativos no Fedora.
  # O smb.conf/senhas do Samba ficam em /etc (perdidos ao formatar): migrar antes.
  services.cockpit = {
    enable = false;
    openFirewall = true; # porta 9090
  };
  services.samba = {
    enable = false;
    openFirewall = true; # 137-139/tcp+udp e 445/tcp
  };

  # v4l2loopback (OBS Virtual Camera + MotoG54) era akmod no Fedora.
  boot.extraModulePackages = [config.boot.kernelPackages.v4l2loopback];
  boot.kernelModules = ["v4l2loopback"];
  boot.extraModprobeConfig = ''
    options v4l2loopback devices=2 video_nr=0,10 card_label="OBS Virtual Camera","MotoG54" exclusive_caps=1,1
  '';
}

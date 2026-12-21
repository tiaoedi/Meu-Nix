{pkgs, ...}: let
  hyprKdeconnectFix = pkgs.callPackage ../../pkgs/hypr-kdeconnect-fix.nix {};

  # O xdg-desktop-portal deriva o app id do nome do unit systemd do processo.
  # Com um unit "app-..." o KDE Connect vira app id org.kde.kdeconnect.daemon,
  # aceito pelo bridge; com "kdeconnectd.service" o app id fica vazio.
  kdeconnectdWait = pkgs.writeShellScript "kdeconnectd-wait" ''
    set -u

    runtime="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    ticks=300

    found=""
    if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$runtime/$WAYLAND_DISPLAY" ]; then
        found="$WAYLAND_DISPLAY"
    else
        for _ in $(seq 1 "$ticks"); do
            for sock in "$runtime"/wayland-*; do
                [ -S "$sock" ] || continue
                case "$sock" in *.lock) continue ;; esac
                found="''${sock##*/}"
                break 2
            done
            sleep 0.2
        done
    fi

    if [ -n "$found" ]; then
        export WAYLAND_DISPLAY="$found"
        export QT_QPA_PLATFORM=wayland
    elif [ -n "''${DISPLAY:-}" ]; then
        export QT_QPA_PLATFORM=xcb
    else
        export QT_QPA_PLATFORM=offscreen
    fi

    exec ${pkgs.kdePackages.kdeconnect-kde}/bin/kdeconnectd "$@"
  '';
in {
  home.packages = [hyprKdeconnectFix];

  # Substitui os arquivos instalados manualmente no Fedora por versões
  # geradas a partir do pacote Nix (binário em /nix/store).
  home.file = {
    ".local/bin/hypr-kdeconnect-portal" = {
      source = "${hyprKdeconnectFix}/bin/hypr-kdeconnect-portal";
      force = true;
    };
    ".local/share/dbus-1/services/org.freedesktop.impl.portal.desktop.hypr_kdeconnect.service" = {
      source = "${hyprKdeconnectFix}/share/dbus-1/services/org.freedesktop.impl.portal.desktop.hypr_kdeconnect.service";
      force = true;
    };
    ".local/share/systemd/user/hypr-kdeconnect-portal.service" = {
      source = "${hyprKdeconnectFix}/share/systemd/user/hypr-kdeconnect-portal.service";
      force = true;
    };
    ".local/share/xdg-desktop-portal/portals/hypr-kdeconnect.portal" = {
      source = "${hyprKdeconnectFix}/share/xdg-desktop-portal/portals/hypr-kdeconnect.portal";
      force = true;
    };
    ".local/bin/kdeconnectd-wait" = {
      source = kdeconnectdWait;
      force = true;
    };
  };

  # Roteia apenas RemoteDesktop para o bridge; o resto continua com hyprland/gtk.
  xdg.configFile."xdg-desktop-portal/portals.conf" = {
    force = true;
    text = ''
      [preferred]
      default=hyprland;gtk
      org.freedesktop.impl.portal.RemoteDesktop=hypr-kdeconnect
    '';
  };

  systemd.user.services."app-org.kde.kdeconnect.daemon" = {
    Unit = {
      Description = "KDE Connect daemon (supervisionado)";
      Documentation = "man:kdeconnectd(8)";
      PartOf = ["graphical-session.target"];
      After = ["graphical-session.target"];
      StartLimitIntervalSec = 120;
      StartLimitBurst = 5;
    };
    Service = {
      Type = "dbus";
      BusName = "org.kde.kdeconnect";
      ExecStart = "%h/.local/bin/kdeconnectd-wait";
      ExecStartPost = "-/usr/bin/busctl --user call org.kde.kdeconnect /modules/kdeconnect org.kde.kdeconnect.daemon forceOnNetworkChange";
      Restart = "always";
      RestartSec = 3;
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };
}

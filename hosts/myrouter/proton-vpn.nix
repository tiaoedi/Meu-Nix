{
  config,
  lib,
  pkgs,
  ...
}: let
  # Migrado do Fedora: após a interface WireGuard proton0 subir, garante que
  # o perfil use o Pi-hole (192.168.1.17) primeiro, com 1.1.1.1 como fallback,
  # e nunca os DNS da Proton (10.2.0.1 / 2a07:b944::).
  protonPiholeDns = pkgs.writeShellScript "proton-pihole-dns" ''
    set -euo pipefail
    export PATH="${lib.makeBinPath [pkgs.coreutils pkgs.networkmanager pkgs.systemd pkgs.util-linux]}:$PATH"

    iface="''${1:-}"
    action="''${2:-}"
    [[ "$iface" == proton0 && "$action" == up ]] || exit 0
    [[ "''${CONNECTION_ID:-}" == "ProtonVPN "* ]] || exit 0
    [[ "''${CONNECTION_UUID:-}" =~ ^[[:xdigit:]-]{36}$ ]] || exit 0

    profile_type=$(nmcli -g connection.type connection show uuid "$CONNECTION_UUID")
    [[ "$profile_type" == wireguard ]] || exit 0

    nmcli connection modify uuid "$CONNECTION_UUID" \
      ipv4.dns "192.168.1.17 1.1.1.1" \
      ipv4.ignore-auto-dns yes \
      ipv6.dns "" \
      ipv6.ignore-auto-dns yes
    nmcli device reapply "$iface"
    resolvectl flush-caches

    # O reapply do NetworkManager é assíncrono; aguarda o resolved refletir o DNS.
    effective_dns=""
    for _ in $(seq 1 20); do
      effective_dns=$(resolvectl dns "$iface" 2>/dev/null || true)
      if [[ "$effective_dns" == *192.168.1.17* && "$effective_dns" != *10.2.0.1* && "$effective_dns" != *2a07:b944::* ]]; then
        logger -t proton-pihole-dns -- "Applied Pi-hole DNS on Proton profile $CONNECTION_ID"
        exit 0
      fi
      sleep 0.25
    done

    logger -t proton-pihole-dns -- "Pi-hole DNS reapply verification failed on $iface: $effective_dns"
    exit 1
  '';
in {
  # O NetworkManager passa a delegar DNS ao systemd-resolved (e desativa o
  # resolvconf clássico), permitindo que o dispatcher use resolvectl.
  services.resolved.enable = true;

  networking.networkmanager.dispatcherScripts = [
    {
      source = protonPiholeDns;
      type = "basic";
    }
  ];
}

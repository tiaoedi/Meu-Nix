{ config, pkgs, ... }:
let
  # Script de atualização diária (Nix flake update + nixos-rebuild switch
  # + flatpak update + limpeza de gerações + GC + notificação).
  # O formato do log segue o exigido pelo update_notify_system.py:
  #   - bloco: linha contendo "Início da atualização do sistema e Flatpak"
  #     até a linha "Fim da rotina; status final=<N>"
  #   - linhas "N. id branch u version" (sem timestamp) são lidas
  #     pelo regex FLATPAK_RE do notificador
  updateScript = pkgs.writeShellScriptBin "daily-system-update"
    (builtins.readFile ./daily-system-update.sh);
in
{
  # Service de atualização do sistema (roda como root, necessário para
  # nixos-rebuild e para limpeza de gerações)
  systemd.services.daily-system-update = {
    description = "Atualização diária do sistema NixOS + Flatpak";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${updateScript}/bin/daily-system-update";
      User = "root";
      # Carrega GITHUB_TOKEN de arquivo root-only (opcional, o "-" ignora
      # se não existir). Evita o rate limit de 60 req/h da API GitHub no
      # 'nix flake update' (com token: 5000 req/h). O runuser herda o
      # ambiente, então o nix roda como pc120 com o token.
      EnvironmentFile = [ "-/etc/github-token.env" ];
    };
  };

  # Timer: executar diariamente às 10:00
  systemd.timers.daily-system-update = {
    description = "Timer de atualização diária do sistema";
    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "*-*-* 10:00:00";
      Persistent = true; # Executar se o sistema estava desligado
    };
  };

  # Garantir que o arquivo de log exista (o notificador o lê)
  systemd.tmpfiles.rules = [
    "f /var/log/daily-system-update.log 0644 root root - -"
  ];
}

{ pkgs, ... }:
let
  # Script preservado em /home/pc120/.local/bin/jellyfin-iptv-refresh.py
  # (migrado do Fedora). Roda como o usuário pc120, que é dono dos arquivos
  # em ~/Appdata/jellyfin e do log em ~/crontab-notify.
  refreshScript = "/home/pc120/.local/bin/jellyfin-iptv-refresh.py";
in
{
  systemd.services.jellyfin-iptv-refresh = {
    description = "Atualiza lista M3U e EPG IPTV do Jellyfin";
    after = [ "network-online.target" "docker.service" ];
    wants = [ "network-online.target" ];

    serviceConfig = {
      Type = "oneshot";
      User = "pc120";
      Group = "pc120";
      WorkingDirectory = "/home/pc120";
      ExecStart = "${pkgs.python3}/bin/python3 ${refreshScript}";
      StandardOutput = "append:/home/pc120/crontab-notify/iptv-refresh.log";
      StandardError = "append:/home/pc120/crontab-notify/iptv-refresh.log";
    };
  };

  systemd.timers.jellyfin-iptv-refresh = {
    description = "Timer diário do refresh IPTV do Jellyfin";
    wantedBy = [ "timers.target" ];

    timerConfig = {
      OnCalendar = "*-*-* 03:30:00";
      Persistent = true;
    };
  };
}

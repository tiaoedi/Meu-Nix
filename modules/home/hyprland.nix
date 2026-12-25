{
  pkgs,
  inputs,
  username,
  ...
}: let
  colresizeToggle = pkgs.writeShellScriptBin "colresize-toggle" ''
    CURRENT=$(hyprctl activewindow -j | jq '.size[0]')
    MONITOR=$(hyprctl monitors -j | jq '.[0].width')
    THRESHOLD=$(echo "$MONITOR * 0.9" | bc | cut -d. -f1)
    if [ "$CURRENT" -ge "$THRESHOLD" ]; then
      hyprctl dispatch layoutmsg "colresize -0.5"
    else
      hyprctl dispatch layoutmsg "colresize +0.5"
    fi
  '';
in {
  home.packages = [colresizeToggle];

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    systemd.enable = false;
  };
  # Arquivo regular (não symlink para o Nix store) para que o app
  # hrprbar-config consiga gravar o bloco hyprbar-settings com backup.
  xdg.configFile."hypr/hyprland.lua" = {
    text = builtins.readFile ./hyprland.lua;
    force = true;
  };
}

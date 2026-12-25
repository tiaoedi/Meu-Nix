{
  pkgs,
  lib,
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

  # Restaura o config para a versão do repositório (com backup do atual).
  hyprlandConfigReset = pkgs.writeShellScriptBin "hyprland-config-reset" ''
    target="$HOME/.config/hypr/hyprland.lua"
    if [ ! -f "$target" ]; then
      echo "ERRO: $target não existe." >&2
      exit 1
    fi
    backup="$target.bak.$(date +%Y%m%d-%H%M%S)"
    cp -a "$target" "$backup"
    install -m 644 ${./hyprland.lua} "$target"
    echo "Config restaurado para a versão do repositório (backup: $backup)."
    echo "Recarregue com: hyprctl reload"
  '';
in {
  home.packages = [
    colresizeToggle
    hyprlandConfigReset
  ];

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    systemd.enable = false;
  };

  # ~/.config/hypr/hyprland.lua PRECISA ser um arquivo regular gravável:
  # o app hrprbar-config salva o bloco hyprbar-settings nele (com backup
  # e substituição atômica), o que exige filesystem gravável.
  #
  # O home-manager sempre faz deploy de xdg.configFile como symlink para
  # o Nix store (read-only), mesmo com `text`. Por isso o arquivo não é
  # mais gerenciado por xdg.configFile: um script de ativação o instala
  # como arquivo regular apenas na primeira instalação (ou quando ainda
  # é um symlink legado de geração gerenciada anterior). Depois disso o
  # arquivo pertence ao usuário — edições feitas pelo app ou manualmente
  # sobrevivem a todos os rebuilds. Para restaurar a versão do repo:
  # hyprland-config-reset
  home.activation.installHyprlandLua = lib.mkAfter ''
    target="$HOME/.config/hypr/hyprland.lua"
    mkdir -p "$HOME/.config/hypr"
    if [ ! -e "$target" ] || [ -L "$target" ]; then
      # Prepare the file first and replace the old symlink atomically.
      # This avoids a window where hrprbar-config sees ENOENT during rebuild.
      tmp="$HOME/.config/hypr/.hyprland.lua.hm-new"
      install -m 644 ${./hyprland.lua} "$tmp"
      mv -Tf "$tmp" "$target"
      echo "hyprland.lua instalado como arquivo regular (gravável)."
    fi
  '';
}

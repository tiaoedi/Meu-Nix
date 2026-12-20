{
  pkgs,
  ...
}: {
  # Hyprbar (github.com/tiaoedi/hyprbar) substitui o Noctalia como shell:
  # barra, painéis, launcher, notificações, tela de bloqueio e idle.
  #
  # O binário e os assets vêm do pacote Nix (pkgs/hyprbar.nix).
  # A configuração ~/.config/hyprbar/, os plugins em
  # ~/.local/share/hyprbar/plugins/ e os arquivos gerados
  # ~/.config/hypr/hyprbar.lua + hyprbar-mc.lua permanecem em /home
  # (preservado na migração) e não são sobrescritos pelo home-manager.
  home.packages = [pkgs.hyprbar];
}

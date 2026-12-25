{pkgs, ...}: let
  # Tema de cursor hyprbar-1 empacotado localmente (pkgs/cursors/hyprbar-1).
  # Antes o pointerCursor apontava para um tema inexistente dentro do pacote
  # ArcAurora, gerando links quebrados em ~/.icons e ~/.local/share/icons.
  hyprbarCursors = pkgs.stdenvNoCC.mkDerivation {
    name = "hyprbar-cursors";
    src = ../../pkgs/cursors/hyprbar-1;
    dontUnpack = true;
    installPhase = ''
      mkdir -p $out/share/icons/hyprbar-1
      cp -a $src/. $out/share/icons/hyprbar-1/
    '';
  };
in {
  home.packages = [hyprbarCursors];

  home.pointerCursor = {
    enable = true;
    package = hyprbarCursors;
    name = "hyprbar-1";
    size = 32;
    gtk.enable = true;
    x11.enable = true;
  };
}

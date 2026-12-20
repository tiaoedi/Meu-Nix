{
  lib,
  stdenv,
  fetchFromGitHub,
  meson,
  ninja,
  pkg-config,
  wayland-scanner,
  makeWrapper,
  sdbus-cpp_2,
  wayland,
  wayland-protocols,
  cairo,
  pango,
  harfbuzz,
  freetype,
  fontconfig,
  libxkbcommon,
  glib,
  libsecret,
  libsodium,
  polkit,
  pipewire,
  wireplumber,
  curl,
  libqalculate,
  libxml2,
  md4c,
  nlohmann_json,
  tomlplusplus,
  libical,
  libwebp,
  libjxl,
  libsndfile,
  librsvg,
  stb,
  jemalloc,
  libepoxy,
  libglvnd,
  linux-pam,
  # Runtime helpers used by Hyprbar's panels/widgets/CLI.
  wl-clipboard,
  cliphist,
  grim,
  slurp,
  libnotify,
  procps,
  util-linux,
  brightnessctl,
  playerctl,
  wlr-randr,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "hyprbar";
  version = "5.7.0.1";

  src = fetchFromGitHub {
    owner = "tiaoedi";
    repo = "hyprbar";
    tag = "v${finalAttrs.version}";
    # NAR sha256 of the v5.7.0.1 tree (verified against GitHub tag).
    hash = "sha256-4TZ3LW6MuzyWo86AcaTz8DK6g799J6Iz2z5JxlwFP9E=";
  };

  nativeBuildInputs = [
    meson
    ninja
    pkg-config
    wayland-scanner
    makeWrapper
  ];

  buildInputs = [
    sdbus-cpp_2
    wayland
    wayland-protocols
    cairo
    pango
    harfbuzz
    freetype
    fontconfig
    libxkbcommon
    glib
    libsecret
    libsodium
    polkit
    pipewire
    wireplumber
    curl
    libqalculate
    libxml2
    md4c
    nlohmann_json
    tomlplusplus
    libical
    libwebp
    libjxl
    libsndfile
    librsvg
    stb
    jemalloc
    libepoxy
    libglvnd
    linux-pam
  ];

  mesonFlags = [
    "-Dtests=disabled"
    "-Dnative_optimizations=false"
    "-Djemalloc=enabled"
    "-Dsystem_libraries=false"
  ];

  # Upstream installs assets, desktop entries, icon and the PAM helper.
  # Completions are generated from the built binary, like the RPM spec does.
  postFixup = ''
    mkdir -p \
      "$out/share/bash-completion/completions" \
      "$out/share/zsh/site-functions" \
      "$out/share/fish/vendor_completions.d"
    "$out/bin/hyprbar" completions bash > "$out/share/bash-completion/completions/hyprbar"
    "$out/bin/hyprbar" completions zsh  > "$out/share/zsh/site-functions/_hyprbar"
    "$out/bin/hyprbar" completions fish > "$out/share/fish/vendor_completions.d/hyprbar.fish"

    # Keep helper tools available even when Hyprbar is started from a minimal
    # compositor environment (e.g. Hyprland exec-once / Niri spawn-at-startup).
    wrapProgram "$out/bin/hyprbar" \
      --prefix PATH : ${lib.makeBinPath [
        wl-clipboard
        cliphist
        grim
        slurp
        libnotify
        procps
        util-linux
        brightnessctl
        playerctl
        wireplumber
        wlr-randr
      ]}
  '';

  meta = {
    description = "Customizable Wayland desktop shell (bar, launcher, panels, notifications) forked from Noctalia";
    homepage = "https://github.com/tiaoedi/hyprbar";
    license = with lib.licenses; [mit asl20];
    platforms = lib.platforms.linux;
    mainProgram = "hyprbar";
  };
})

{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  pkg-config,
  wayland-scanner,
  qt6,
  wayland,
  libxkbcommon,
  libei,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "hypr-kdeconnect-fix";
  version = "0.1.0-unstable-2026-09-06";

  src = fetchFromGitHub {
    owner = "gfhdhytghd";
    repo = "hypr-kdeconnect-fix";
    rev = "0bc47e676ae2d6964cec4020be9966bbe85985e6";
    hash = "sha256-s8hWpEIyWpwW9w8t80Byqp+8jG0ChddtbDB7eJ/7ebA=";
  };

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    wayland-scanner
    qt6.wrapQtAppsHook
  ];

  buildInputs = [
    qt6.qtbase
    wayland
    libxkbcommon
    libei
  ];

  cmakeFlags = [
    "-DCMAKE_BUILD_TYPE=Release"
    "-DBUILD_TESTING=ON"
    "-DHKCF_ENABLE_HARDENING=ON"
  ];

  doCheck = true;

  # No NixOS o kdeconnectd roda via wrapper em /nix/store/...-kdeconnect-kde-*/
  # bin/.kdeconnectd-wrapped, então /proc/PID/exe não é /usr/bin/kdeconnectd.
  # O fallback de app id vazio do bridge precisa aceitar esse caminho; a
  # verificação de PID (dono de org.kde.kdeconnect) continua valendo.
  postPatch = ''
    substituteInPlace src/security_policy.hpp \
      --replace-fail 'inline bool isAllowedFallbackExecutablePath(const QString& executablePath) {' \
        'inline bool isAllowedFallbackExecutablePath(const QString& executablePath) {
      if (executablePath.startsWith(QStringLiteral("/nix/store/")) &&
          executablePath.contains(QStringLiteral("-kdeconnect-kde-")) &&
          executablePath.endsWith(QStringLiteral("/bin/.kdeconnectd-wrapped")))
        return true;'

    substituteInPlace tests/security_policy_test.cpp \
      --replace-fail 'failures += expect(hkcf::security::isAllowedFallbackExecutablePath(QStringLiteral("/usr/bin/kdeconnectd")),' \
        'failures += expect(hkcf::security::isAllowedFallbackExecutablePath(QStringLiteral("/nix/store/0123456789abcdef0123456789abcdef-kdeconnect-kde-26.12.0/bin/.kdeconnectd-wrapped")),
                       "NixOS wrapped KDE Connect daemon should be allowed as an app-id fallback");
    failures += expect(!hkcf::security::isAllowedFallbackExecutablePath(QStringLiteral("/tmp/kdeconnect-kde-1/bin/.kdeconnectd-wrapped")),
                       "wrapped daemon outside the Nix store should not be allowed");
    failures += expect(hkcf::security::isAllowedFallbackExecutablePath(QStringLiteral("/usr/bin/kdeconnectd")),'
  '';

  meta = {
    description = "XDG Desktop Portal RemoteDesktop backend for KDE Connect on Hyprland/Wayland";
    homepage = "https://github.com/gfhdhytghd/hypr-kdeconnect-fix";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "hypr-kdeconnect-portal";
  };
})

#!/usr/bin/env bash
set -Eeuo pipefail

FLAKE_PATH="/home/pc120/nixos-install-kit/Meu-Nix"
FLAKE_LOCK="$FLAKE_PATH/flake.lock"
backup="$(mktemp)"
keep_candidate=0

cleanup() {
  rc=$?
  if [ "$keep_candidate" -ne 1 ]; then
    cp "$backup" "$FLAKE_LOCK"
    echo "Atualização não aplicada; flake.lock anterior restaurado." >&2
  fi
  rm -f "$backup"
  exit "$rc"
}
trap cleanup EXIT

cd "$FLAKE_PATH"
cp "$FLAKE_LOCK" "$backup"

echo "Atualizando lock como candidato..."
nix flake update

echo "Validando build da toplevel (um job por vez)..."
candidate_system="$(nix build --max-jobs 1 --no-link --print-out-paths \
  "$FLAKE_PATH#nixosConfigurations.myrouter.config.system.build.toplevel")"

echo "Build validada; solicitando autorização Polkit para aplicar..."
if pkexec sh -c '
  git config --global --add safe.directory /home/pc120/nixos-install-kit/Meu-Nix
  exec nixos-rebuild switch --max-jobs 1 \
    --flake /home/pc120/nixos-install-kit/Meu-Nix#myrouter
'; then
  keep_candidate=1
  echo "Atualização aplicada."
else
  rc=$?
  if [ "$(readlink /run/current-system 2>/dev/null || true)" = "$candidate_system" ]; then
    # NixOS may activate the generation but return nonzero when an unrelated
    # unit cannot be restarted. Keep lock consistent with the active system.
    keep_candidate=1
    echo "A geração nova está ativa, mas algum serviço reportou erro na ativação." >&2
  fi
  exit "$rc"
fi

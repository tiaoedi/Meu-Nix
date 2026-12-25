# daily-system-update.sh — rotina diária:
#   atualizar lock, validar a toplevel, depois aplicar com nixos-rebuild
#   flatpak update -y (apps do usuário)
#   limpeza de gerações (manter apenas KEEP_GENERATIONS)
#   nix-collect-garbage (sem -d; só paths inalcançáveis)
#   notificação (update_notify_system.py)
# Este arquivo é lido pelo módulo daily-system-update.nix (builtins.readFile).

set -uo pipefail

export PATH="/run/current-system/sw/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

LOG_FILE="/var/log/daily-system-update.log"
FLAKE_PATH="/home/pc120/nixos-install-kit/Meu-Nix"
TARGET_USER="pc120"
TARGET_HOME="/home/pc120"
KEEP_GENERATIONS=3

# Todos os stdout/stderr do script vão para o log
exec >>"$LOG_FILE" 2>&1

log() {
  printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*"
}

# Proteção contra execuções simultâneas
LOCK_FILE="/run/lock/daily-system-update.lock"
exec 9>"$LOCK_FILE"

# Executa um comando como o usuário alvo, com HOME e PATH corretos
# (necessário para runuser, nix, flatpak e o notificador).
as_target_user() {
  runuser -u "$TARGET_USER" -- env HOME="$TARGET_HOME" PATH="/run/current-system/sw/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" "$@"
}

status=0

cd "$FLAKE_PATH" || exit 1

log "Início da atualização do sistema e Flatpak"

# Se outra execução estiver em andamento, fecha o bloco com falha
# explícita (capturada pelo notificador).
if ! flock -n 9; then
  log "Falha: outra execução da rotina já está em andamento; abortando"
  log "Fim da rotina; status final=1"
  exit 1
fi

# 1) Atualizar lock como candidato, validar build, e só então aplicar.
# Em qualquer falha, restaura exatamente o lock anterior e não troca sistema.
LOCK_BACKUP="$(mktemp)"
cp "$FLAKE_PATH/flake.lock" "$LOCK_BACKUP" || exit 1
log "Executando nix flake update (lock candidato)"
if ! as_target_user nix flake update; then
  log "Falha ao atualizar flake; restaurando flake.lock anterior"
  cp "$LOCK_BACKUP" "$FLAKE_PATH/flake.lock"
  status=1
else
  log "Validando toplevel do sistema antes do switch"
  if ! as_target_user nix build --max-jobs 1 --no-link "$FLAKE_PATH#nixosConfigurations.myrouter.config.system.build.toplevel"; then
    log "Validação falhou; restaurando flake.lock anterior e mantendo geração ativa"
    cp "$LOCK_BACKUP" "$FLAKE_PATH/flake.lock"
    status=1
  else
    log "Build validada; aplicando configuração"
    log "Executando nixos-rebuild switch --flake $FLAKE_PATH#myrouter"
# O flake está em um repo git de outro usuário (pc120). O nix/libgit2, ao
# resolver git+file://, exige que o repo seja "safe" para o usuário atual
# (root no service). Garantimos isso de forma idempotente.
git config --global --get-all safe.directory 2>/dev/null | grep -Fxq "$FLAKE_PATH" \
  || git config --global --add safe.directory "$FLAKE_PATH" || true
    nixos-rebuild switch --max-jobs 1 --flake "$FLAKE_PATH#myrouter"
    rc=$?
    log "nixos-rebuild terminou com código $rc"
    if [ "$rc" -ne 0 ]; then
      cp "$LOCK_BACKUP" "$FLAKE_PATH/flake.lock"
      status=1
    fi
  fi
fi
rm -f "$LOCK_BACKUP"

# 3) Flatpaks (apps do usuário)
log "Executando flatpak update -y"
FLATPAK_BEFORE="$(as_target_user flatpak list --user --app --columns=application,version,branch 2>/dev/null | sort)"
as_target_user flatpak update -y
rc=$?
log "Flatpak terminou com código $rc"
if [ "$rc" -ne 0 ]; then status=1; fi
FLATPAK_AFTER="$(as_target_user flatpak list --user --app --columns=application,version,branch 2>/dev/null | sort)"

# Apps novos ou com versão alterada, no formato lido pelo FLATPAK_RE
# do notificador: "N. id branch u version"
TMPD="$(mktemp -d)"
printf '%s\n' "$FLATPAK_BEFORE" > "$TMPD/before"
printf '%s\n' "$FLATPAK_AFTER" > "$TMPD/after"
awk -F'\t' 'NR==FNR { if ($1 != "") b[$1] = $2; next } { if ($1 == "") next; if (!(($1) in b) || b[$1] != $2) printf "%d. %s %s u %s\n", ++n, $1, $3, $2 }' "$TMPD/before" "$TMPD/after"
rm -rf "$TMPD"

# 4) Limpeza de gerações (manter apenas $KEEP_GENERATIONS)
log "Limpando gerações antigas (mantendo $KEEP_GENERATIONS)"
GEN_DIR="/nix/var/nix/profiles"
GENS="$(ls -1 "$GEN_DIR" 2>/dev/null | grep -E '^system-[0-9]+-link$' | sed -E 's/^system-([0-9]+)-link$/\1/' | sort -n)"
TO_DELETE="$(echo "$GENS" | head -n -"$KEEP_GENERATIONS")"
if [ -n "$TO_DELETE" ]; then
  # deleta as gerações antigas do perfil do sistema
  nix-env --delete-generations $TO_DELETE
  for n in $TO_DELETE; do
    rm -f "$GEN_DIR/system-$n-link"
  done
fi

# 5) Coleta de lixo (sem -d: -d apagaria todas as gerações antigas dos
#    perfis, anulando o passo 4; sem a flag só remove paths não
#    referenciados pelas gerações mantidas)
log "Executando coleta de lixo (garbage collection)"
nix-collect-garbage
rc=$?
log "nix-collect-garbage terminou com código $rc"
if [ "$rc" -ne 0 ]; then status=1; fi

# fim do bloco (string exigida pelo notificador)
log "Fim da rotina; status final=$status"

# notificador (fora do bloco)
log "Executando notificador de atualização (update_notify_system.py)"
as_target_user python3 /home/pc120/.local/share/discord-bot/update_notify_system.py
rc=$?
log "notificador terminou com código $rc"
if [ "$rc" -ne 0 ]; then status=1; fi

exit $status

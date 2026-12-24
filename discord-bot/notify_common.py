#!/usr/bin/env python3
"""Funções compartilhadas dos avisos por DM do Discord.

Os scripts de aviso (update_notify_system.py, container_notify.py,
purge_notify.py) leem o log da rotina agendada desde o último offset salvo,
montam uma mensagem detalhada e enviam DM para o canal já aberto com
linuxlivre. Silêncio absoluto quando não há novidade.
"""
import datetime
import json
import time
import urllib.error
import urllib.request
from pathlib import Path

DIR = Path.home() / ".local/share/discord-bot"
TOKEN_FILE = Path.home() / ".config/discord-bot/token"
STATE_DIR = DIR / "state"
DM_CHANNEL = "1582949642574762175"  # canal de DM já aberto com linuxlivre
DM_USER = "910313457772019782"      # usuário linuxlivre (fallback se o canal sumir)
API = "https://discord.com/api/v10"
UA = "opencode-notify/1.0"
MAX_CHARS = 1900


def log(name: str, msg: str) -> None:
    line = f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] {msg}"
    print(line, flush=True)
    path = DIR / f"{name}.log"
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "a") as f:
        f.write(line + "\n")


def _api(method: str, path: str, body=None, timeout: int = 30) -> dict:
    token = TOKEN_FILE.read_text().strip()
    req = urllib.request.Request(
        API + path,
        method=method,
        headers={
            "Authorization": f"Bot {token}",
            "Content-Type": "application/json",
            "User-Agent": UA,
        },
        data=json.dumps(body).encode() if body is not None else None,
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        raw = resp.read()
    return json.loads(raw) if raw else {}


def chunk(text: str, limit: int = MAX_CHARS):
    """Divide o texto em blocos de até `limit` caracteres, quebrando por linha."""
    parts, cur = [], ""
    for line in text.splitlines():
        if cur and len(cur) + len(line) + 1 > limit:
            parts.append(cur.rstrip("\n"))
            cur = ""
        cur += line + "\n"
    if cur.strip():
        parts.append(cur.rstrip("\n"))
    return parts


def send_dm(text: str) -> None:
    """Envia DM para linuxlivre; usa o canal conhecido e, se ele falhar, reabre a DM."""
    parts = chunk(text)
    try:
        for p in parts:
            _api("POST", f"/channels/{DM_CHANNEL}/messages", {"content": p})
        return
    except urllib.error.HTTPError as e:
        if e.code not in (403, 404):
            raise
    channel = _api("POST", "/users/@me/channels", {"recipient_id": DM_USER})["id"]
    for p in parts:
        _api("POST", f"/channels/{channel}/messages", {"content": p})


def state_path(name: str) -> Path:
    return STATE_DIR / f"{name}.json"


def load_state(name: str):
    path = state_path(name)
    if not path.exists():
        return None
    try:
        return json.loads(path.read_text())
    except (OSError, json.JSONDecodeError):
        return None


def save_state(name: str, **data) -> None:
    path = state_path(name)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data) + "\n")


def read_new(logfile: Path, offset: int):
    """Lê o log a partir de `offset` (bytes).

    Devolve (linhas, tamanho_atual, truncado), onde cada linha é
    (pos_inicio, pos_fim, texto) e pos_fim é o byte logo após o \\n.
    Se o arquivo encolheu (logrotate/truncate), recomeça do zero.
    """
    size = logfile.stat().st_size
    truncated = False
    if size < offset:
        offset, truncated = 0, True
    with open(logfile, "rb") as f:
        f.seek(offset)
        data = f.read()
    lines, idx = [], 0
    while idx < len(data):
        nl = data.find(b"\n", idx)
        if nl == -1:
            raw, end = data[idx:], size
        else:
            raw, end = data[idx:nl], offset + nl + 1
        lines.append((offset + idx, end, raw.decode("utf-8", "replace")))
        if nl == -1:
            break
        idx = nl + 1
    return lines, size, truncated


def fmt_iso(ts: str) -> str:
    """Formata '2026-12-16T20:00:15-03:00' como '16/12 20:00'."""
    try:
        return datetime.datetime.fromisoformat(ts).strftime("%d/%m %H:%M")
    except (TypeError, ValueError):
        return ts or "?"


def parse_args(argv):
    """--dry-run, --init, --offset N (todos opcionais)."""
    opts = {"dry": False, "init": False, "offset": None}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--dry-run":
            opts["dry"] = True
        elif a == "--init":
            opts["init"] = True
        elif a == "--offset" and i + 1 < len(argv):
            opts["offset"] = int(argv[i + 1])
            i += 1
        i += 1
    return opts

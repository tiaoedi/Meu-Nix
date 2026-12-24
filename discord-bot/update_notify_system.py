#!/usr/bin/env python3
"""Avisa por DM quando a rotina diária do sistema instala/atualiza pacotes.

Lê /var/log/daily-system-update.log a partir do último offset salvo,
processa apenas blocos completos ("Início ..."/"Fim da rotina") e envia
DM somente quando há novidade: pacotes dnf (instalados/atualizados/
substituídos/removidos) ou apps flatpak atualizados, ou status != 0.
Sem novidade, apenas registra no log e sai em silêncio.

Uso:
  update_notify_system.py              # execução normal (agendada)
  update_notify_system.py --dry-run    # mostra a mensagem, não envia nem salva
  update_notify_system.py --init       # inicializa o offset no fim do log
"""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import notify_common as nc  # noqa: E402

NAME = "update_notify_system"
LOG = Path("/var/log/daily-system-update.log")
START = "Início da atualização do sistema e Flatpak"
END_RE = re.compile(r"Fim da rotina; status final=(\d+)")
STAMP_RE = re.compile(r"^\[([^\]]+)\]")
COUNT_RE = re.compile(r"^\s*(\w+):\s+(\d+)\s+pacotes?\b")
SIZE_RE = re.compile(r"tamanho total dos pacotes recebidos é ([\d.,]+ (?:KiB|MiB|GiB|TiB|B))\b")
FLATPAK_RE = re.compile(r"^\s*\d+\.\s+(\S+)\s+(\S+)\s+([uidr])\s+(\S+)")
ERROR_RE = re.compile(r"^\s*(Error|Erro|Falha|error|erro|falha)\b")
STEP_FAIL_RE = re.compile(r"^(?P<step>.+?) terminou com código (?P<rc>\d+)\s*$")

LABELS = {
    "Instalando": "instalados",
    "Atualizando": "atualizados",
    "Substituindo": "substituídos",
    "Removendo": "removidos",
    "Reinstalando": "reinstalados",
    "Downgradando": "downgraded",
    "Obsoleto": "obsoletos",
}
ORDER = ["Instalando", "Atualizando", "Substituindo", "Reinstalando",
         "Downgradando", "Removendo", "Obsoleto"]


def blocks(lines):
    """Separa as linhas novas em blocos completos e um eventual bloco em andamento."""
    complete, pending = [], None
    for start, end, text in lines:
        if START in text:
            pending = {"start": start, "end": None, "lines": [text], "ts": None}
            m = STAMP_RE.match(text)
            if m:
                pending["ts"] = m.group(1)
            continue
        if pending is None:
            continue
        pending["lines"].append(text)
        m = END_RE.search(text)
        if m:
            pending["status"] = int(m.group(1))
            pending["end"] = end
            complete.append(pending)
            pending = None
    return complete, pending


def _raw(text: str) -> str:
    """Remove o prefixo de timestamp [ISO] e retorna o texto puro."""
    m = STAMP_RE.match(text)
    return text[m.end():].strip() if m else text.strip()


def summarize(block) -> str | None:
    counts, size, flatpak, errors, step_fails = {}, None, [], [], []
    for text in block["lines"]:
        raw = _raw(text)
        m = COUNT_RE.match(raw)
        if m and int(m.group(2)):
            counts[m.group(1)] = int(m.group(2))
        m = SIZE_RE.search(raw)
        if m:
            size = m.group(1)
        m = FLATPAK_RE.match(raw)
        if m:
            flatpak.append((m.group(1), m.group(2)))
        if ERROR_RE.match(raw):
            errors.append(raw)
        m = STEP_FAIL_RE.match(raw)
        if m and m.group("rc") != "0":
            step_fails.append(f"{m.group('step')} terminou com código {m.group('rc')}")

    if not counts and not flatpak and not step_fails and block["status"] == 0:
        return None

    when = nc.fmt_iso(block["ts"])
    out = [f"🖥️ **Atualização do sistema** — {when}"]
    if counts:
        parts = [f"{counts[k]} {LABELS.get(k, k.lower()) if counts[k] != 1 else LABELS.get(k, k.lower()).removesuffix('s')}"
                 for k in ORDER if k in counts]
        line = "• dnf: " + ", ".join(parts)
        if size:
            line += f" — {size}"
        out.append(line)
    if flatpak:
        out.append(f"• flatpak: {len(flatpak)} app(s) atualizado(s)")
        for pid, branch in flatpak[:12]:
            out.append(f"  - {pid} {branch}")
        if len(flatpak) > 12:
            out.append(f"  - … e mais {len(flatpak) - 12}")
    if block["status"] != 0 or step_fails:
        out.append(f"⚠️ status final={block['status']}")
        for e in step_fails[:5]:
            out.append(f"  • {e}")
        for e in errors[:5]:
            out.append(f"  {e}")
        if len(step_fails) > 5:
            out.append(f"  … e mais {len(step_fails) - 5} falha(s) de etapa")
        if len(errors) > 5:
            out.append(f"  … e mais {len(errors) - 5} linha(s) de erro")
    return "\n".join(out)


def main(argv) -> int:
    opts = nc.parse_args(argv)
    if not LOG.exists():
        nc.log(NAME, f"log {LOG} não existe; nada a fazer.")
        return 0

    if opts["init"]:
        size = LOG.stat().st_size
        nc.save_state(NAME, offset=size)
        nc.log(NAME, f"offset inicializado em {size} bytes.")
        return 0

    state = nc.load_state(NAME) or {}
    offset = opts["offset"] if opts["offset"] is not None else state.get("offset", 0)
    lines, size, truncated = nc.read_new(LOG, offset)
    if truncated:
        nc.log(NAME, f"log truncado/rotacionado; offset reiniciado de {offset} para 0.")

    complete, pending = blocks(lines)
    if not complete:
        if pending is None and not opts["dry"]:
            nc.save_state(NAME, offset=size)
        nc.log(NAME, f"sem bloco completo novo (offset={offset}, linhas novas={len(lines)}).")
        return 0

    messages = [m for m in (summarize(b) for b in complete) if m]
    new_offset = complete[-1]["end"]
    if pending is not None:
        new_offset = min(new_offset, pending["start"])

    if opts["dry"]:
        print("--- mensagem ---")
        print("\n\n".join(messages) if messages else "(sem novidade)")
        print(f"--- novo offset: {new_offset} ---")
        return 0

    nc.save_state(NAME, offset=new_offset)
    if messages:
        try:
            nc.send_dm("\n\n".join(messages))
        except Exception as e:  # noqa: BLE001
            nc.log(NAME, f"falha ao enviar DM: {e}")
            return 1
        nc.log(NAME, f"DM enviada ({len(messages)} bloco(s)); offset={new_offset}.")
    else:
        nc.log(NAME, f"sem novidade; offset={new_offset}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

#!/usr/bin/env python3
"""Verifica que todos los textos en castellano del juego tengan traducción al inglés.

Busca claves en los scripts (I18n.t("..."), make_label("..."), make_button("..."),
filas de opciones, nombres de ingredientes/recetas, carteles de estaciones, etc.)
y en los niveles (.tres), y las compara con scripts/i18n/strings_en.gd.

Uso:  python tools/check_translations.py      (sale con código 1 si falta alguna)
"""
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRIPTS = ROOT / "scripts"

STR = r'"((?:[^"\\]|\\.)*)"'
PATTERNS = [
    rf'I18n\.t\(\s*{STR}',
    rf'make_label\(\s*{STR}',
    rf'make_section_label\(\s*{STR}',
    rf'make_button\(\s*{STR}',
    rf'build_screen\(\s*self\s*,\s*{STR}',
    rf'_add_row\(\s*\w+\s*,\s*{STR}',
    rf'_add_row\(\s*{STR}',
    rf'_add_action_row\(\s*{STR}',
    rf'_add_front_label\(\s*{STR}',
    rf'"nombre":\s*{STR}',
    rf'"name":\s*{STR}',
    rf'_add_button\(\s*\w+\s*,\s*{STR}',
    rf'label_text\s*=\s*{STR}',
    rf'_resolution_row\.label_text = {STR} if windowed else {STR}',
]
# Constantes cuyas cadenas son todas claves.
CONST_BLOCKS = ["WINDOW_MODE_NAMES", "VSYNC_NAMES", "MSAA_NAMES", "HEADERS", "ACTION_NAMES"]
# Claves dentro de diccionarios de datos ("nombre": "...", "name": "...").
IGNORE = {"", "...", "kb2", "L1", "L3", "R1", "R3", "Share", "Options",
          "Up", "Down", "Left", "Right", "Bardo en la Cocina", "VSync", "Video", "Audio", "Dash", "Xbox", "PlayStation",
          "Esc", "Esc / P", "%d %%", "No", "2x", "4x", "8x", "Mailbox (triple buffer)",
          "Antialiasing (MSAA)"}
UNESCAPE = {r'\"': '"', r'\\n': "\n"}


def unescape(s: str) -> str:
    return s.replace('\\"', '"').replace("\\n", "\n")


def keys_in_code() -> set:
    keys = set()
    for path in SCRIPTS.rglob("*.gd"):
        if path.name == "strings_en.gd":
            continue
        text = path.read_text(encoding="utf-8")
        for pat in PATTERNS:
            for m in re.finditer(pat, text):
                for g in m.groups():
                    if g is not None:
                        keys.add(unescape(g))
        for const in CONST_BLOCKS:
            m = re.search(rf'const {const}[^=]*=\s*([\[{{].*?[\]}}])\n', text, re.S)
            if m:
                block = m.group(1)
                if block.startswith("{"):
                    keys.update(unescape(s) for s in re.findall(rf':\s*{STR}', block))
                else:
                    keys.update(unescape(s) for s in re.findall(STR, block))
        # nombres PlayStation de JOY_BUTTON_NAMES (segundo elemento)
        for m in re.finditer(rf'\[{STR},\s*{STR}\]', text):
            if "JOY_BUTTON_NAMES" in text and path.name == "player_slots.gd":
                keys.add(unescape(m.group(2)))
        # ternarios "A" if cond else "B" dentro de I18n.t(...)
        for m in re.finditer(rf'I18n\.t\({STR} if .*? else {STR}\)', text):
            keys.update(unescape(g) for g in m.groups())
        # valores de opciones escritos literalmente
        for m in re.finditer(rf'append\({STR} if ', text):
            keys.add(unescape(m.group(1)))
    for path in (ROOT / "data").rglob("*.tres"):
        m = re.search(rf'display_name = {STR}', path.read_text(encoding="utf-8"))
        if m:
            keys.add(unescape(m.group(1)))
    return {k for k in keys if k not in IGNORE}


def english_keys() -> set:
    text = (SCRIPTS / "i18n" / "strings_en.gd").read_text(encoding="utf-8")
    return {unescape(k) for k in re.findall(rf'^\s*{STR}:', text, re.M)}


def main() -> int:
    code = keys_in_code()
    en = english_keys()
    missing = sorted(code - en)
    unused = sorted(en - code)
    for k in missing:
        print(f"FALTA traducción: {k!r}")
    if unused:
        print(f"({len(unused)} claves en strings_en.gd no detectadas en el código; pueden ser "
              f"nombres de teclas u otras armadas dinámicamente)")
    print(f"{len(code)} claves en el código, {len(en)} traducidas, {len(missing)} faltantes")
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())

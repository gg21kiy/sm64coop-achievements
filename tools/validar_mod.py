#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Validador integral para sm64coop-achievements (v2.2.0).

Comprueba:
  1. Ausencia de fugas globales (`LANG_DATA`), paridad de bloques/paréntesis/llaves Lua.
  2. Paridad total de claves `ui` y `achievements` (46 + __preview) en los 8 `lang_*.lua`.
  3. Paridad de especificadores de formato (`%d`, `%s`) entre inglés y los otros 7 idiomas.
  4. Compatibilidad al 100 % de todos los caracteres UTF-8 con `djui_unicode.c` de SM64CoopDX.
  5. Integridad de `[AM] Example Pack.zip`, enlaces locales en `README.md` y `API.md`, e higiene del repo.
"""

import glob
import os
import re
import sys
import urllib.parse
import zipfile

ROOT_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOD_DIR = os.path.join(ROOT_DIR, "sm64coop-achievements")
MAIN_LUA = os.path.join(MOD_DIR, "main.lua")

# Glifos no-ASCII soportados nativamente por `sSmCodeGlyphs` en `src/pc/djui/djui_unicode.c` de SM64CoopDX
DJUI_SUPPORTED_NON_ASCII = set(
    "ÁÅÂÀÃÄÇÉÊÈËÍÎÌÏÑÓÔÒÕÖÚÛÙÜÝŸ"
    "áåâàãäçéêèëíîìïñóôòõöúûùüýÿ"
    "æÆœŒðÐøØß¡¿"
)


def strip_lua_comments_and_strings(code):
    """Devuelve texto con strings y comentarios sustituidos por espacios para comprobar balance Lua."""
    out = []
    i = 0
    n = len(code)
    while i < n:
        ch = code[i]
        # Comentario de línea --
        if ch == "-" and i + 1 < n and code[i + 1] == "-":
            if i + 3 < n and code[i + 2] == "[" and code[i + 3] == "[":
                end = code.find("]]", i + 4)
                if end == -1:
                    break
                out.append("\n" * code[i:end + 2].count("\n"))
                i = end + 2
            else:
                end = code.find("\n", i)
                if end == -1:
                    break
                out.append("\n")
                i = end + 1
            continue
        # Cadena entre comillas
        if ch in ('"', "'"):
            quote = ch
            i += 1
            while i < n:
                if code[i] == "\\":
                    i += 2
                    continue
                if code[i] == quote:
                    i += 1
                    break
                if code[i] == "\n":
                    return None  # Cadena sin cerrar en línea
                i += 1
            out.append(" ")
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def check_lua_structure(path):
    errores = []
    text = open(path, "r", encoding="utf-8").read()

    if re.search(r"\bLANG_DATA\b", text):
        errores.append("{}: todavía referencia el global `LANG_DATA`.".format(os.path.basename(path)))

    stripped = strip_lua_comments_and_strings(text)
    if stripped is None:
        errores.append("{}: cadena entre comillas sin cerrar.".format(os.path.basename(path)))
        return errores

    # Balance de (), {}, []
    pairs = {")": "(", "}": "{", "]": "["}
    stack = []
    for ch in stripped:
        if ch in "({[":
            stack.append(ch)
        elif ch in ")}]":
            if not stack or stack[-1] != pairs[ch]:
                errores.append("{}: delimitador `{}` desbalanceado.".format(os.path.basename(path), ch))
                break
            stack.pop()
    if stack:
        errores.append("{}: delimitadores sin cerrar: {}".format(os.path.basename(path), "".join(stack)))

    # Balance de bloques Lua (function/if/for/while vs end)
    # Nota: `elseif` NO abre nuevo bloque (comparte el `end` de `if`), `repeat` cierra con `until`
    tokens = re.findall(r"\b(?:function|if|for|while|repeat|until|end|do)\b", stripped)
    depth = 0
    repeat_depth = 0
    prev_tok = None
    for tok in tokens:
        if tok in ("function", "if", "for", "while"):
            depth += 1
        elif tok == "do":
            # `do` tras `for`/`while` no añade un bloque extra; solo `do` independiente lo haría
            if prev_tok not in ("for", "while"):
                pass
        elif tok == "repeat":
            repeat_depth += 1
        elif tok == "until":
            repeat_depth -= 1
            if repeat_depth < 0:
                errores.append("{}: `until` sin `repeat`.".format(os.path.basename(path)))
        elif tok == "end":
            depth -= 1
            if depth < 0:
                errores.append("{}: `end` sobrante.".format(os.path.basename(path)))
        prev_tok = tok
    if depth != 0:
        errores.append("{}: bloques Lua desbalanceados (delta={}).".format(os.path.basename(path), depth))
    if repeat_depth != 0:
        errores.append("{}: bloques `repeat/until` desbalanceados.".format(os.path.basename(path)))

    return errores


def parse_lang_file(path):
    text = open(path, "r", encoding="utf-8").read()
    m_code = re.search(r'SM64_ACH_LANG\["([a-z]{2})"\]', text)
    if not m_code:
        raise ValueError("No se encontró clave SM64_ACH_LANG en {}".format(path))
    code = m_code.group(1)

    m_ui = re.search(r"\bui\s*=\s*\{(.*?)\n    \},", text, re.S)
    m_ach = re.search(r"\bachievements\s*=\s*\{(.*?)\n    \}", text, re.S)
    if not m_ui or not m_ach:
        raise ValueError("Falta bloque `ui` o `achievements` en {}".format(path))

    ui_entries = dict(re.findall(r'^\s*([a-zA-Z0-9_]+)\s*=\s*"((?:\\.|[^"\\])*)"', m_ui.group(1), re.M))
    ach_entries = {}
    for m in re.finditer(
        r'^\s*([a-zA-Z0-9_]+)\s*=\s*\{\s*title\s*=\s*"((?:\\.|[^"\\])*)"\s*,\s*desc\s*=\s*"((?:\\.|[^"\\])*)"\s*\}',
        m_ach.group(1),
        re.M,
    ):
        ach_entries[m.group(1)] = (m.group(2), m.group(3))

    return code, ui_entries, ach_entries


def check_djui_glyphs(label, s):
    bad = sorted({ch for ch in s if ord(ch) > 127 and ch not in DJUI_SUPPORTED_NON_ASCII})
    if bad:
        return "{} contiene glifos no soportados por DJUI: {}".format(label, "".join(bad))
    return None


def main():
    errores = []

    # 1. Validar todos los .lua
    lua_files = sorted(glob.glob(os.path.join(MOD_DIR, "*.lua")))
    for lf in lua_files:
        errores.extend(check_lua_structure(lf))

    # 2. Extraer IDs de LIST en main.lua
    main_text = open(MAIN_LUA, "r", encoding="utf-8").read()
    m_list = re.search(r"local LIST\s*=\s*\{(.*?)\n\}", main_text, re.S)
    if not m_list:
        errores.append("No se encontró `local LIST` en main.lua.")
        list_ids = []
    else:
        list_ids = re.findall(r'\{\s*"([a-zA-Z0-9_]+)"', m_list.group(1))
    if len(list_ids) != 46 or len(set(list_ids)) != 46:
        errores.append("Se esperaban 46 logros únicos en LIST, encontrados {}.".format(len(list_ids)))

    # Comprobar todas las llamadas get_ui_text("...") en main.lua
    used_ui_keys = set(re.findall(r'get_ui_text\("([a-zA-Z0-9_]+)"\)', main_text))
    # Añadir claves cat_* dinámicas usadas en render_gallery
    for cat in ("all", "stars", "caps", "ranks", "bosses", "deaths", "extras", "custom"):
        used_ui_keys.add("cat_" + cat)

    # 3. Validar los 8 archivos lang_*.lua
    expected_langs = {"en", "es", "ca", "gl", "eu", "pt", "fr", "de"}
    parsed = {}
    for lf in sorted(glob.glob(os.path.join(MOD_DIR, "lang_*.lua"))):
        code, ui_map, ach_map = parse_lang_file(lf)
        parsed[code] = (ui_map, ach_map)

    if set(parsed.keys()) != expected_langs:
        errores.append("Idiomas esperados {}, encontrados {}.".format(sorted(expected_langs), sorted(parsed.keys())))

    en_ui, en_ach = parsed["en"]
    expected_ach_keys = set(list_ids) | {"__preview"}

    missing_used_in_en = sorted(used_ui_keys - set(en_ui.keys()))
    if missing_used_in_en:
        errores.append("Claves UI usadas en main.lua ausentes en lang_en.lua: {}".format(missing_used_in_en))

    for code, (ui_map, ach_map) in sorted(parsed.items()):
        if set(ui_map.keys()) != set(en_ui.keys()):
            diff_m = sorted(set(en_ui.keys()) - set(ui_map.keys()))
            diff_e = sorted(set(ui_map.keys()) - set(en_ui.keys()))
            errores.append("lang_{}.lua claves UI distintas (faltan={}, sobran={}).".format(code, diff_m, diff_e))

        if set(ach_map.keys()) != expected_ach_keys:
            diff_m = sorted(expected_ach_keys - set(ach_map.keys()))
            diff_e = sorted(set(ach_map.keys()) - expected_ach_keys)
            errores.append("lang_{}.lua logros distintos (faltan={}, sobran={}).".format(code, diff_m, diff_e))

        # Verificar especificadores %d/%s y glifos DJUI + espacios iniciales/finales
        for k, val in ui_map.items():
            if k in en_ui:
                en_fmt = re.findall(r"%[ds]", en_ui[k])
                cur_fmt = re.findall(r"%[ds]", val)
                if en_fmt != cur_fmt:
                    errores.append("lang_{}.lua ui.{}: formato {} != {} (EN).".format(code, k, cur_fmt, en_fmt))
            g_err = check_djui_glyphs("lang_{}.lua ui.{}".format(code, k), val)
            if g_err:
                errores.append(g_err)

        for k, (title, desc) in ach_map.items():
            if title != title.strip() or desc != desc.strip():
                errores.append("lang_{}.lua ach.{}: espacios sobrantes al inicio/fin.".format(code, k))
            for field, s in (("title", title), ("desc", desc)):
                g_err = check_djui_glyphs("lang_{}.lua ach.{}.{}".format(code, k, field), s)
                if g_err:
                    errores.append(g_err)

    # 4. Verificar enlaces relativos en README.md y API.md
    for doc_name in ("README.md", "API.md"):
        doc_path = os.path.join(ROOT_DIR, doc_name)
        doc_text = open(doc_path, "r", encoding="utf-8").read()
        for link in re.findall(r'\]\(([^)]+)\)', doc_text):
            if link.startswith(("http://", "https://", "#", "../../")):
                continue
            target = os.path.normpath(os.path.join(ROOT_DIR, urllib.parse.unquote(link)))
            if not os.path.exists(target):
                errores.append("{}: enlace local roto -> {}".format(doc_name, link))

    # 5. Verificar integridad de [AM] Example Pack.zip
    ex_zip = os.path.join(ROOT_DIR, "examples", "[AM] Example Pack.zip")
    if not os.path.isfile(ex_zip):
        errores.append("Falta examples/[AM] Example Pack.zip.")
    else:
        with zipfile.ZipFile(ex_zip, "r") as zf:
            bad_member = zf.testzip()
            if bad_member is not None:
                errores.append("ZIP de ejemplo corrupto en: {}".format(bad_member))

    # 6. Higiene del repo (0 .nomedia)
    for root, _dirs, files in os.walk(ROOT_DIR):
        if ".git" in root.split(os.sep):
            continue
        for fn in files:
            if fn == ".nomedia":
                errores.append("Archivo .nomedia encontrado en {}".format(os.path.join(root, fn)))

    if errores:
        print("❌ VALIDACIÓN FALLIDA ({} errores):".format(len(errores)))
        for e in errores:
            print("  -", e)
        sys.exit(1)

    print("✅ Validación superada al 100 %:")
    print("  - Lua: {} archivos verificados (sin fugas globales, bloques balanceados).".format(len(lua_files)))
    print("  - Idiomas: 8/8 ({}) con {} claves UI y {} logros + __preview (100 % compatibles con DJUI UTF-8).".format(
        ", ".join(sorted(parsed.keys())), len(en_ui), len(list_ids)
    ))
    print("  - Documentación y paquete de ejemplo: enlaces y ZIP íntegros.")


if __name__ == "__main__":
    main()

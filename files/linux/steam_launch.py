#!/usr/bin/env python3
# steam_launch.py — sets a game's Launch Options in Steam's localconfig.vdf.
# Used by install.sh. Only run it with Steam CLOSED: Steam rewrites this file
# when it closes, which would undo the change.
#
# Usage: steam_launch.py <localconfig.vdf> <appid> <launch option> [--so-verificar]
# Exit codes:  0 = written now   3 = already set to this value (nothing changed)
#              1 = error (file not found, app not in this account, unexpected format)
# --so-verificar: only checks (never writes). 0 = would be written, 3 = already set.
# Steam can be open with this flag: it doesn't touch the file.
#
# Only the value is replaced (or the line added inside the game's block), so the rest
# of the file stays byte-for-byte the same. The file is checked after the change, and
# a backup <file>.pzbackup.bak is made before writing.

import os
import shutil
import sys

CAMINHO = ["UserLocalConfigStore", "Software", "Valve", "Steam", "apps"]


def tokenizar(texto):
    """Valve KeyValues tokens: ('str', value, start, end), ('{', None, i, i+1), ('}', ...)."""
    i, n = 0, len(texto)
    while i < n:
        c = texto[i]
        if c in " \t\r\n":
            i += 1
        elif texto.startswith("//", i):
            j = texto.find("\n", i)
            i = n if j < 0 else j
        elif c == '"':
            j, buf = i + 1, []
            while j < n and texto[j] != '"':
                if texto[j] == "\\" and j + 1 < n:
                    buf.append(texto[j + 1])
                    j += 2
                else:
                    buf.append(texto[j])
                    j += 1
            if j >= n:
                raise ValueError("unclosed quote at position %d" % i)
            yield ("str", "".join(buf), i, j + 1)
            i = j + 1
        elif c in "{}":
            yield (c, None, i, i + 1)
            i += 1
        else:
            raise ValueError("unexpected character %r at position %d" % (c, i))


def parsear(texto):
    """Tree of entries: {'chave', 'filhos' (block) or 'valor' + 'vini'/'vfim', 'ini', 'abre_fim'}."""
    toks = tokenizar(texto)

    def bloco():
        entradas = []
        while True:
            t = next(toks, None)
            if t is None or t[0] == "}":
                return entradas
            if t[0] != "str":
                raise ValueError("key expected at position %d" % t[2])
            chave, ini = t[1], t[2]
            t2 = next(toks, None)
            if t2 is None:
                raise ValueError("unexpected end of file")
            if t2[0] == "{":
                entradas.append({"chave": chave, "ini": ini, "abre_fim": t2[3],
                                 "filhos": bloco(), "valor": None})
            elif t2[0] == "str":
                entradas.append({"chave": chave, "ini": ini, "filhos": None,
                                 "valor": t2[1], "vini": t2[2], "vfim": t2[3]})
            else:
                raise ValueError("value expected at position %d" % t2[2])

    return bloco()


def achar(entradas, chave, bloco=True):
    for e in entradas:
        if e["chave"].lower() == chave.lower() and (e["filhos"] is not None) == bloco:
            return e
    return None


def escapar(s):
    return s.replace("\\", "\\\\").replace('"', '\\"')


def main():
    if len(sys.argv) not in (4, 5) or (len(sys.argv) == 5 and sys.argv[4] != "--so-verificar"):
        print("usage: steam_launch.py <localconfig.vdf> <appid> <launch option> [--so-verificar]")
        return 1
    arq, appid, opcao = sys.argv[1], sys.argv[2], sys.argv[3]
    so_verificar = len(sys.argv) == 5
    if "\n" in opcao or "\r" in opcao:
        print("error: launch option must be one line")
        return 1

    with open(arq, encoding="utf-8", newline="") as f:
        texto = f.read()
    try:
        raiz = parsear(texto)
    except ValueError as e:
        print("error: unexpected format in %s (%s)" % (arq, e))
        return 1

    nivel = raiz
    for chave in CAMINHO + [appid]:
        e = achar(nivel, chave)
        if e is None:
            print("error: game %s not found in %s (was it ever opened with this account?)" % (appid, arq))
            return 1
        nivel = e["filhos"]
        ultimo = e
    abre_fim = ultimo["abre_fim"]

    atual = achar(nivel, "LaunchOptions", bloco=False)
    if atual is not None:
        if atual["valor"] == opcao:
            print("launch option already set in %s" % arq)
            return 3
        novo = texto[:atual["vini"]] + '"' + escapar(opcao) + '"' + texto[atual["vfim"]:]
    else:
        # Same indentation as the game's existing keys
        indent = "\t\t\t\t\t"
        if nivel:
            ini = nivel[0]["ini"]
            inicio_linha = texto.rfind("\n", 0, ini) + 1
            if texto[inicio_linha:ini].strip() == "":
                indent = texto[inicio_linha:ini]
        linha = '\n%s"LaunchOptions"\t\t"%s"' % (indent, escapar(opcao))
        novo = texto[:abre_fim] + linha + texto[abre_fim:]

    # Check the result before writing anything
    try:
        conferir = achar(achar_bloco(parsear(novo), appid), "LaunchOptions", bloco=False)
    except ValueError:
        conferir = None
    if conferir is None or conferir["valor"] != opcao:
        print("error: the check after the change failed; nothing was written")
        return 1

    if so_verificar:
        print("launch option not set yet in %s" % arq)
        return 0

    shutil.copy2(arq, arq + ".pzbackup.bak")
    tmp = arq + ".pzbackup-tmp"
    with open(tmp, "w", encoding="utf-8", newline="") as f:
        f.write(novo)
    shutil.copymode(arq, tmp)
    os.replace(tmp, arq)
    print("launch option set in %s (backup: %s.pzbackup.bak)" % (arq, arq))
    return 0


def achar_bloco(raiz, appid):
    nivel = raiz
    for chave in CAMINHO + [appid]:
        e = achar(nivel, chave)
        nivel = e["filhos"]
    return nivel


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Mede a loudness percebida de cada som em arte/sons/ (máximo momentâneo EBU R128, pelo ffmpeg)
e soma o ajuste de SomJogo.VOLUME_DB (scripts/som_jogo.gd): mostra quanto cada um soa no jogo.
Uso: python3 tools/medir_sons.py (precisa do ffmpeg)."""

import glob
import os
import re
import subprocess

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def ajustes_do_jogo():
    with open(os.path.join(RAIZ, "scripts", "som_jogo.gd"), encoding="utf-8") as arquivo:
        texto = arquivo.read()
    bloco = texto[texto.index("const VOLUME_DB := {") :]
    bloco = bloco[: bloco.index("}")]
    return {nome: float(valor) for nome, valor in re.findall(r'"(\w+)":\s*(-?[0-9.]+)', bloco)}


def maximo_momentaneo(caminho):
    saida = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-loglevel", "verbose", "-i", caminho, "-af",
         "apad=pad_dur=0.5,ebur128=framelog=verbose", "-f", "null", "-"],
        capture_output=True, text=True, check=False,
    ).stderr
    return max(float(valor) for valor in re.findall(r"M:\s*(-?[0-9.]+)", saida))


def main():
    ajustes = ajustes_do_jogo()
    linhas = []
    for caminho in sorted(glob.glob(os.path.join(RAIZ, "arte", "sons", "*.wav"))):
        nome = os.path.basename(caminho)[: -len(".wav")]
        medida = maximo_momentaneo(caminho)
        ajuste = ajustes.get(nome, 0.0)
        linhas.append((medida + ajuste, nome, medida, ajuste))
    for no_jogo, nome, medida, ajuste in sorted(linhas):
        print(f"{nome:22} arquivo {medida:6.1f}  ajuste {ajuste:5.1f}  no jogo {no_jogo:6.1f} LUFS")


if __name__ == "__main__":
    main()

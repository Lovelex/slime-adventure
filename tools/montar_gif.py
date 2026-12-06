#!/usr/bin/env python3
"""Monta um GIF a partir dos quadros PNG do Movie Maker do Godot (tools/gravar_gifs.sh).

Uso: montar_gif.py <pasta_dos_quadros> <saida.gif> [quadros_por_segundo] [escala]
Os quadros vêm na janela do jogo (múltiplo inteiro de 480x270) e voltam para 480x270 vezes a
escala (1 = pixel a pixel do jogo), sem suavizar.
Paleta única para o GIF inteiro (sem cintilar entre quadros) e sem pontilhado (pixel art).
"""

import sys
from pathlib import Path

from PIL import Image, ImageChops

INDICE_TRANSPARENTE = 255


def main() -> None:
    pasta = Path(sys.argv[1])
    saida = Path(sys.argv[2])
    quadros_por_segundo = float(sys.argv[3]) if len(sys.argv) > 3 else 30.0
    escala = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    tamanho_final = (480 * escala, 270 * escala)
    caminhos = sorted(pasta.glob("*.png"))
    # O gravador marca em inicio.txt o primeiro quadro que vale (a fase já arrumada)
    marca_inicio = pasta / "inicio.txt"
    if marca_inicio.exists():
        caminhos = caminhos[int(marca_inicio.read_text().strip()) :]
    if not caminhos:
        sys.exit(f"nenhum quadro em {pasta}")
    quadros = [
        Image.open(caminho).convert("RGB").resize(tamanho_final, Image.Resampling.NEAREST)
        for caminho in caminhos
    ]
    # Paleta tirada de uma amostra de quadros espalhados pelo GIF, lado a lado
    amostra = quadros[:: max(1, len(quadros) // 12)]
    largura, altura = amostra[0].size
    mosaico = Image.new("RGB", (largura, altura * len(amostra)))
    for indice, quadro in enumerate(amostra):
        mosaico.paste(quadro, (0, altura * indice))
    # 255 cores do jogo + o índice 255 reservado para "igual ao quadro anterior" (transparente)
    paleta = mosaico.quantize(colors=255, method=Image.Quantize.MEDIANCUT)
    convertidos = [
        quadro.quantize(palette=paleta, dither=Image.Dither.NONE) for quadro in quadros
    ]
    # Cada quadro só guarda o que mudou: o resto fica transparente e mostra o anterior por baixo
    # (comprime muito melhor e o GIF fica igual)
    diferencas = [convertidos[0]]
    for anterior, atual in zip(convertidos, convertidos[1:]):
        indices_anterior = Image.frombytes("L", atual.size, anterior.tobytes())
        indices_atual = Image.frombytes("L", atual.size, atual.tobytes())
        iguais = ImageChops.difference(indices_anterior, indices_atual).point(
            lambda valor: 255 if valor == 0 else 0
        )
        indices_atual.paste(INDICE_TRANSPARENTE, mask=iguais)
        quadro = Image.frombytes("P", atual.size, indices_atual.tobytes())
        quadro.putpalette(atual.getpalette())
        diferencas.append(quadro)
    duracao = round(1000.0 / quadros_por_segundo)
    diferencas[0].save(
        saida,
        save_all=True,
        append_images=diferencas[1:],
        duration=duracao,
        loop=0,
        optimize=False,
        disposal=1,
        transparency=INDICE_TRANSPARENTE,
    )
    tamanho = saida.stat().st_size / 1024 / 1024
    print(f"{saida}: {len(quadros)} quadros, {tamanho:.1f} MB")


if __name__ == "__main__":
    main()

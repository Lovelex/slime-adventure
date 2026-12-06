#!/usr/bin/env bash
# Grava os GIFs do jogo em build/gifs/: cada roteiro de tools/gravar_gif.gd roda no Movie Maker
# do Godot (quadros com tempo fixo, sem perder nenhum) e tools/montar_gif.py junta em GIF.
# Uso: tools/gravar_gifs.sh [roteiro ...]   (sem nomes grava todos)
# Precisa de janela (não roda em headless) e do Pillow no Python.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
QUADROS_POR_SEGUNDO=30
ESCALA="${ESCALA:-1}"  # 1 = 480x270, 2 = 960x540
roteiros=("$@")
if [ ${#roteiros[@]} -eq 0 ]; then
	roteiros=(chave passagem pixel rastro atravessar)
fi
mkdir -p build/gifs
for roteiro in "${roteiros[@]}"; do
	pasta="build/gifs/quadros/$roteiro"
	rm -rf "$pasta"
	mkdir -p "$pasta"
	"$GODOT" --path . --write-movie "$pasta/quadro.png" --fixed-fps "$QUADROS_POR_SEGUNDO" \
		tools/gravar_gif.tscn -- "$roteiro" "$PWD/$pasta" >/dev/null 2>&1
	python3 tools/montar_gif.py "$pasta" "build/gifs/$roteiro.gif" "$QUADROS_POR_SEGUNDO" "$ESCALA"
done

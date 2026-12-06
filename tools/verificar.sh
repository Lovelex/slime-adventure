#!/usr/bin/env bash
# Verificação completa (a mesma do GitHub Actions): lint e formatação (gdtoolkit), avisos do GDScript
# e de nó, e os testes. Uso: tools/verificar.sh   (GODOT=/caminho/do/godot para outro executável)
# gdlint/gdformat: pip install "gdtoolkit==4.5.0" (sem eles, a etapa é pulada; no CI é obrigatória)
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
falhou=0

echo "== Lint e formatação (gdtoolkit)"
if command -v gdlint >/dev/null && command -v gdformat >/dev/null; then
	gdlint scripts tools || { echo "FALHA: gdlint"; falhou=1; }
	gdformat --check scripts tools >/dev/null 2>&1 || {
		gdformat --check scripts tools 2>&1 | grep -v "left unchanged"
		echo "FALHA: formatação (rode: gdformat scripts tools)"
		falhou=1
	}
elif [ -n "${LINT_OBRIGATORIO:-}" ]; then
	echo "FALHA: gdlint/gdformat não encontrados"
	falhou=1
else
	echo "pulado: gdlint/gdformat não instalados (pip install \"gdtoolkit==4.5.0\")"
fi

echo "== Importando recursos"
"$GODOT" --headless --path . --import >/dev/null 2>&1

echo "== Avisos do GDScript e de nó"
log_avisos="$(mktemp)"
# < /dev/null: com -d, um erro de script abriria o depurador interativo e travaria esperando entrada
timeout 300 "$GODOT" --headless --path . -d -s tools/carregar_scripts.gd >"$log_avisos" 2>&1 < /dev/null
codigo_nos=$?
# Cada aviso do GDScript ocupa duas linhas: "WARNING: ..." e "at: GDScript::reload (res://arquivo:linha)"
avisos_gdscript="$(grep -A1 '^WARNING:' "$log_avisos" | paste - - - | grep 'GDScript::reload' || true)"
erros_script="$(grep -E 'SCRIPT ERROR|Parse Error|Compile Error' "$log_avisos" || true)"
grep '^AVISO DE NÓ\|^ERRO ' "$log_avisos" || true
if [ -n "$avisos_gdscript" ]; then
	echo "$avisos_gdscript" | sed -E 's/\t--//; s/\s+at: GDScript::reload \(/ -> /; s/\)$//'
	echo "FALHA: $(echo "$avisos_gdscript" | wc -l) aviso(s) do GDScript"
	falhou=1
fi
if [ -n "$erros_script" ]; then
	echo "$erros_script"
	echo "FALHA: erro de script"
	falhou=1
fi
if [ "$codigo_nos" -ne 0 ]; then
	echo "FALHA: avisos de configuração de nó"
	falhou=1
fi
[ "$falhou" -eq 0 ] && echo "ok: nenhum aviso"
rm -f "$log_avisos"

echo "== Testes"
log_testes="$(mktemp)"
timeout 900 "$GODOT" --headless --path . -s tools/teste.gd >"$log_testes" 2>&1 < /dev/null
codigo_testes=$?
grep -E '^  FALHA|SCRIPT ERROR' "$log_testes" || true
tail -n 1 "$log_testes"
if [ "$codigo_testes" -ne 0 ] || ! grep -q '^TUDO OK' "$log_testes"; then
	echo "FALHA: testes (código $codigo_testes)"
	falhou=1
fi
rm -f "$log_testes"

exit "$falhou"

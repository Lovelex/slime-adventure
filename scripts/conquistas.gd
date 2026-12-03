class_name Conquistas
## Lista das conquistas do jogo (dentro do jogo, salvas em user://config.cfg na seção [conquistas]).
## Para criar uma nova: acrescente uma linha em LISTA (identificador, nome, descrição, em PT; a
## tradução vai em scripts/idioma.gd) e chame Jogo.desbloquear("identificador") onde ela acontece
## (as das fases ficam em Fase._verificar_conquistas).

const LISTA := [
	["primeiro_rastro", "PRIMEIRO RASTRO", "TERMINE A FASE 1"],
	["ouro_puro", "OURO PURO", "GANHE OURO EM QUALQUER FASE"],
	["perfeccionista", "PERFECCIONISTA", "GANHE OURO EM TODAS AS FASES"],
	["na_primeira", "NA PRIMEIRA", "VENÇA UMA FASE SEM PERDER NENHUMA VIDA"],
	["por_um_pixel", "POR UM PIXEL", "CHEGUE À BANDEIRA NO ÚLTIMO PIXEL"],
	["colecionador", "COLECIONADOR", "PEGUE TODOS OS PIXELS DOURADOS"],
	["sem_gosma_gratis", "SEM GOSMA GRÁTIS", "DEPOIS DE MORRER, VENÇA SEM TOCAR NO RASTRO ANTIGO"],
	["quem_precisa_de_chave", "QUEM PRECISA DE CHAVE?", "VENÇA UMA FASE COM A PASSAGEM AINDA TRANCADA"],
]

## Troféu 7x8: K = contorno, L = brilho, G = ouro (travada: tudo em cinza)
const TROFEU := [
	"KKKKKKK",
	"KLGGGGK",
	"KLGGGGK",
	".KGGGK.",
	"..KGK..",
	".KKGKK.",
	".KGGGK.",
	".KKKKK.",
]


static func nome(identificador: String) -> String:
	for conquista: Array in LISTA:
		if conquista[0] == identificador:
			return conquista[1]
	return identificador


## Desenha o troféu com o canto de cima à esquerda em `origem`
static func desenhar_trofeu(item: CanvasItem, origem: Vector2, desbloqueada: bool) -> void:
	for linha in TROFEU.size():
		var texto_linha: String = TROFEU[linha]
		for coluna in texto_linha.length():
			var simbolo := texto_linha[coluna]
			if simbolo == ".":
				continue
			var cor := Paleta.MEDALHA_CONTORNO
			if simbolo == "G":
				cor = Paleta.OURO_LUZ if desbloqueada else Paleta.PAPEL_SOMBRA
			elif simbolo == "L":
				cor = Paleta.PORTAL_NUCLEO if desbloqueada else Paleta.PAPEL_FUNDO
			elif not desbloqueada:
				cor = Paleta.TINTA_SUAVE
			item.draw_rect(Rect2(origem + Vector2(coluna, linha), Vector2.ONE), cor)

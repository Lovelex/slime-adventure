class_name Paleta
extends RefCounted
## Paleta oficial do Slime Adventure: Matagal ensolarado + Slime Rosa-Amora +
## Portal de Gosma luminoso (estilo Jornada Mágica). Nenhuma cor fora daqui entra na tela.

# --- Slime (Rosa-Amora) ------------------------------------------------------
const SLIME_CONTORNO := Color("4a182c")
const SLIME_SOMBRA := Color("b33660")
const SLIME_COR := Color("e85d88")
const SLIME_LUZ := Color("ff94b4")
const SLIME_BRILHO := Color("ffd6e2")

# --- Slime Azul-Orvalho (linha extra do sprite, sem uso no jogo) -------------
const SEM_DASH_CONTORNO := Color("1c334d")
const SEM_DASH_SOMBRA := Color("3b77a8")
const SEM_DASH_COR := Color("62ace0")
const SEM_DASH_LUZ := Color("9fd6fa")
const SEM_DASH_BRILHO := Color("e3f6ff")

# --- Portal de Gosma (túnel atravessando o terreno) --------------------------
const PORTAL_FUNDO := Color("4a182c")
const PORTAL_COR := Color("e85d88")
const PORTAL_LUZ := Color("ff94b4")
const PORTAL_NUCLEO := Color("fff5d6")
const PORTAL_FAGULHAS := [
	Color("fff5d6"),
	Color("ffd6e2"),
	Color("f2c641"),
	Color("ff94b4"),
]

# --- Olhos -------------------------------------------------------------------
const OLHO_CONTORNO := Color("241722")
const OLHO_BRANCO := Color("fffdf5")

# --- Céu e Paralaxe do Matagal -----------------------------------------------
const CEU_TOPO := Color("7ec8eb")
const CEU_MEIO := Color("9dd8f2")
const CEU_HORIZONTE := Color("bce6f7")
const NUVEM_LUZ := Color("fffdf5")
const NUVEM_SOMBRA := Color("cde3ed")

const MONTE_LONGE_LUZ := Color("a9c8de")
const MONTE_LONGE_SOMBRA := Color("8eb0cb")
const MONTE_MEIO_LUZ := Color("7ba3bf")
const MONTE_MEIO_SOMBRA := Color("658ca9")
const NEVE_LUZ := Color("f4f9fc")
const NEVE_SOMBRA := Color("d3e4ef")

const COLINA_LUZ := Color("63a37f")
const COLINA := Color("4f876d")
const MATO_LUZ := Color("488264")
const MATO := Color("396b54")
const MATO_ESCURO := Color("26593e")

# --- Terreno Sólido (Grama e Terra lisa) -------------------------------------
const GRAMA_CONTORNO := Color("193829")
const GRAMA_TOPO := Color("86de59")
const GRAMA_MEIO := Color("52b04b")
const GRAMA_ESCURA := Color("2f7038")

const TERRA_CONTORNO := Color("2b1b12")
const TERRA_LUZ := Color("a86b47")
const TERRA_MEIO := Color("8a5236")
const TERRA_ESCURA := Color("633926")
const TERRA_FUNDA := Color("45261a")
# Caverna (fundo revelado atrás de uma Parede Falsa): terra mais funda que a do terreno
const CAVERNA_FUNDO := Color("361e14")
const CAVERNA_PEDRA := Color("4a2a1c")
const CAVERNA_PEDRA_LUZ := Color("5c3624")

# --- Madeira, Bandeira e Molduras de UI --------------------------------------
const MADEIRA_CONTORNO := Color("382012")
const MADEIRA_ESCURA := Color("59341d")
const MADEIRA_MEIO := Color("8f5932")
const MADEIRA_LUZ := Color("ba7d49")
const OURO_LUZ := Color("f2c641")
const OURO_ESCURO := Color("b57f22")
# Medalhas da chegada (ouro usa OURO_LUZ/OURO_ESCURO)
const PRATA_LUZ := Color("dfe8f0")
const PRATA_ESCURA := Color("8796a8")
const BRONZE_LUZ := Color("d9a05b")
const BRONZE_ESCURO := Color("8c5a2b")
const COBRE_LUZ := Color("d8704f")
const COBRE_ESCURO := Color("7a3424")
const MEDALHA_CONTORNO := Color("2b1b12")
const PAPEL_FUNDO := Color("f2e5c4")
const PAPEL_SOMBRA := Color("d9c498")
const TINTA_ESCURA := Color("2b1b12")
const TINTA_SUAVE := Color("6e4e37")

# --- Interface (cartões escuros limpos na mesma paleta quente do jogo) -------
const INTERFACE_SOMBRA := Color("170d16")
const INTERFACE_FUNDO := Color("241722")
const INTERFACE_CARTAO := Color("332130")
const INTERFACE_SELECAO := Color("45293e")
const INTERFACE_BORDA := Color("5e3e54")
const INTERFACE_BORDA_LUZ := Color("825974")
const INTERFACE_TEXTO := Color("fffdf5")
const INTERFACE_TEXTO_SUAVE := Color("c4aebc")
const INTERFACE_TEXTO_APAGADO := Color("856b7d")

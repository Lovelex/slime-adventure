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

# --- Rastro de Gosma (o mesmo rosa da slime, com gotas) ---------------------
const RASTRO_CONTORNO := Color("4a182c")
const RASTRO_ESCURO := Color("b33660")
const RASTRO_MEIO := Color("e85d88")
const RASTRO_LUZ := Color("ff94b4")
const RASTRO_BRILHO := Color("ffd6e2")

# --- Laboratório Alquimista (fundo em paralaxe noturno) ----------------------
const LABORATORIO_CEU_TOPO := Color("3b266e")
const LABORATORIO_CEU_MEIO := Color("5f3ea8")
const LABORATORIO_CEU_LUZ := Color("8c66de")
const LABORATORIO_CASTELO_LONGE := Color("332259")
const LABORATORIO_CASTELO_PERTO := Color("261945")

const LABORATORIO_PAREDE_FUNDO := Color("1e1730")
const LABORATORIO_PAREDE_TIJOLO := Color("2a2140")
const LABORATORIO_PAREDE_TIJOLO_LUZ := Color("362b52")
const LABORATORIO_ARCO := Color("3f335e")
const LABORATORIO_ARCO_LUZ := Color("55467a")
const LABORATORIO_MOLDURA := Color("161024")

const LABORATORIO_MADEIRA_ESCURA := Color("241830")
const LABORATORIO_MADEIRA_MEIO := Color("3a264a")
const LABORATORIO_MADEIRA_LUZ := Color("543b66")

const LABORATORIO_BANDEIRA_FUNDO := Color("592766")
const LABORATORIO_BANDEIRA_BORDA := Color("3a1945")
const LABORATORIO_BANDEIRA_SIMBOLO := Color("a376bf")

const LABORATORIO_MAGIA_ESCURA := Color("6b21a8")
const LABORATORIO_MAGIA_MEIO := Color("a838e8")
const LABORATORIO_MAGIA_LUZ := Color("e070ff")
const LABORATORIO_MAGIA_BRILHO := Color("ffd6ff")

const LABORATORIO_POCAO_VERDE_ESCURA := Color("2b6e56")
const LABORATORIO_POCAO_VERDE_LUZ := Color("5ce091")
const LABORATORIO_VIDRO := Color("7f8fb8")
const LABORATORIO_VIDRO_BRILHO := Color("cbd6f5")
const LABORATORIO_BRASA := Color("d64550")

# --- Céu e cores auxiliares mantidas para interface e blocos -----------------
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
const MATO_ESCURA_LEGADO := Color("26593e")
const MATO_ESCURO := Color("26593e")

# --- Terreno Sólido (Pedra do Laboratório + cores verdes mantidas para UI) ---
const GRAMA_CONTORNO := Color("193829")
const GRAMA_TOPO := Color("86de59")
const GRAMA_MEIO := Color("52b04b")
const GRAMA_ESCURA := Color("2f7038")

const PEDRA_TOPO_CONTORNO := Color("171024")
const PEDRA_TOPO_LUZ := Color("9388b5")
const PEDRA_TOPO_MEIO := Color("6a5f8a")
const PEDRA_TOPO_SOMBRA := Color("4b4166")
const PEDRA_TOPO_FUNDA := Color("29213b")

const TERRA_CONTORNO := Color("171024")
const TERRA_LUZ := Color("5e537a")
const TERRA_MEIO := Color("3b334f")
const TERRA_ESCURA := Color("2a223b")
const TERRA_FUNDA := Color("20192e")
# Caverna (fundo revelado atrás de uma Parede Falsa): nicho de masmorra funda
const CAVERNA_FUNDO := Color("191326")
const CAVERNA_PEDRA := Color("271f3b")
const CAVERNA_PEDRA_LUZ := Color("362b50")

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
## Prisma (Pixel Prismático e medalha Pixel Perfeito): arco-íris claro que gira com o tempo
const PRISMA_SATURACAO := 0.55
const PRISMA_VOLTAS_POR_SEGUNDO := 0.5

## Ralo fechado (passou da prata): X vermelho de entrada bloqueada sobre disco apagado
const FECHADO_LUZ := Color("ff5a5a")
const FECHADO_ESCURO := Color("3a1a26")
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


## Cor do prisma agora; deslocamento (0..1) anda pelo arco-íris (ex.: ângulo do pixel no disco)
static func cor_prisma(deslocamento := 0.0, valor := 1.0) -> Color:
	var giro := float(Time.get_ticks_msec()) / 1000.0 * PRISMA_VOLTAS_POR_SEGUNDO
	return Color.from_hsv(fposmod(giro + deslocamento, 1.0), PRISMA_SATURACAO, valor)

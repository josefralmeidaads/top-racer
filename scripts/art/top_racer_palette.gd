class_name TopRacerPalette
extends RefCounted
## Paleta única do TOP_RACER (ADR-0006): cores nossas, no limite do hardware de 16 bits.
## Cada cor é definida em 5 bits por canal (0–31, BGR555 como no SNES) e convertida
## para 8 bits por (v << 3) | (v >> 2). Toda a arte gerada usa só estas cores.
## A ordem dos índices é estável: acrescente cores no fim, nunca reordene.

enum {
	INK,
	SKY_ZENITH, SKY_HIGH, SKY_MID, SKY_LOW, SKY_HAZE,
	CLOUD_SHADE, CLOUD, WHITE, SUN,
	HAZE_DARK, HAZE, HAZE_LIGHT,
	MESA_SHADOW, MESA_DARK, MESA, MESA_LIGHT,
	SAND_SHADOW, SAND_DARK, SAND, SAND_LIGHT,
	ASPHALT_DARK, ASPHALT, ASPHALT_LIGHT,
	RED_DARK, RED, BONE,
	GREEN_DARK, GREEN, GREEN_LIGHT, GREEN_HI,
	BROWN_DARK, BROWN, BROWN_LIGHT,
	GREY_DARK, GREY, GREY_LIGHT,
	YELLOW_DARK, YELLOW,
	MAGENTA, CYAN, ORANGE,
	OLIVE, OLIVE_LIGHT,
	# climas (2026-11-13): noite, tempestade, molhado, neve/gelo, lâmpada, clarão
	NIGHT_SKY_TOP, NIGHT_SKY, NIGHT_HAZE, NIGHT_GROUND, NIGHT_GROUND_DARK,
	NIGHT_ROAD, NIGHT_ROAD_DARK, NIGHT_SILHOUETTE, NIGHT_GREEN, LAMP,
	STORM_DARK, STORM, STORM_LIGHT,
	WET_ROAD, WET_ROAD_SHEEN, WET_SAND, WET_SAND_DARK,
	SNOW, SNOW_SHADE, ICE_ROAD, ICE_ROAD_LIGHT, FROST_GREEN,
	FLASH,
	WINDOW_WARM, WINDOW_ORANGE, WET_GLINT,
	# carro (ticket 04): brilho da lataria vermelha, lanterna e luz de freio
	CAR_RED_LIGHT, TAIL_LIGHT, BRAKE_LIGHT,
	# rampas de 5 tons dos 4 carros (sombra, escuro, médio, claro, brilho); o vermelho usa
	# red_dark, red e car_red_light no meio
	CAR_RED_SHADOW, CAR_RED_HI,
	CAR_WHITE_SHADOW, CAR_WHITE_DARK, CAR_WHITE, CAR_WHITE_LIGHT, CAR_WHITE_HI,
	CAR_PURPLE_SHADOW, CAR_PURPLE_DARK, CAR_PURPLE, CAR_PURPLE_LIGHT, CAR_PURPLE_HI,
	CAR_BLUE_SHADOW, CAR_BLUE_DARK, CAR_BLUE, CAR_BLUE_LIGHT, CAR_BLUE_HI,
	GLASS_HI,
	# linha clara da banda de rodagem (desce pelo pneu com o carro andando)
	TREAD_LINE,
	# HUD (2026-11-16): degradê do conta-giros (verde → lima → amarelo → âmbar → laranja →
	# vermelho) e os tons apagados do meio dele
	LIME, AMBER, OFF_OLIVE, OFF_OLIVE_LIGHT,
	# fantasmas (segmentos apagados) dos mostradores vermelho e âmbar
	GHOST_RED, GHOST_AMBER,
	# tarde (pistas/02): céu do pôr do sol (do alto ao horizonte) e serras ao longe arroxeadas
	SUNSET_TOP, SUNSET_VIOLET, SUNSET_ROSE, SUNSET_ORANGE, SUNSET_GLOW, SUNSET_HAZE, SUNSET_HAZE_LIGHT,
	SUNSET_SAND,
	# Rio (pistas/07h): granito rosado do Corcovado e do Pão de Açúcar (luz quente, sombra
	# fria e arroxeada: giro de matiz na rampa)
	GRANITE_HI, GRANITE_LIGHT, GRANITE, GRANITE_DARK, GRANITE_SHADOW,
}

const NAMES: Array[String] = [
	"ink",
	"sky_zenith", "sky_high", "sky_mid", "sky_low", "sky_haze",
	"cloud_shade", "cloud", "white", "sun",
	"haze_dark", "haze", "haze_light",
	"mesa_shadow", "mesa_dark", "mesa", "mesa_light",
	"sand_shadow", "sand_dark", "sand", "sand_light",
	"asphalt_dark", "asphalt", "asphalt_light",
	"red_dark", "red", "bone",
	"green_dark", "green", "green_light", "green_hi",
	"brown_dark", "brown", "brown_light",
	"grey_dark", "grey", "grey_light",
	"yellow_dark", "yellow",
	"magenta", "cyan", "orange",
	"olive", "olive_light",
	"night_sky_top", "night_sky", "night_haze", "night_ground", "night_ground_dark",
	"night_road", "night_road_dark", "night_silhouette", "night_green", "lamp",
	"storm_dark", "storm", "storm_light",
	"wet_road", "wet_road_sheen", "wet_sand", "wet_sand_dark",
	"snow", "snow_shade", "ice_road", "ice_road_light", "frost_green",
	"flash",
	"window_warm", "window_orange", "wet_glint",
	"car_red_light", "tail_light", "brake_light",
	"car_red_shadow", "car_red_hi",
	"car_white_shadow", "car_white_dark", "car_white", "car_white_light", "car_white_hi",
	"car_purple_shadow", "car_purple_dark", "car_purple", "car_purple_light", "car_purple_hi",
	"car_blue_shadow", "car_blue_dark", "car_blue", "car_blue_light", "car_blue_hi",
	"glass_hi",
	"tread_line",
	"lime", "amber", "off_olive", "off_olive_light",
	"ghost_red", "ghost_amber",
	"sunset_top", "sunset_violet", "sunset_rose", "sunset_orange", "sunset_glow", "sunset_haze", "sunset_haze_light",
	"sunset_sand",
	"granite_hi", "granite_light", "granite", "granite_dark", "granite_shadow",
]

## Canais de 5 bits (R, G, B).
const RGB5: Array[Vector3i] = [
	Vector3i(3, 2, 5),
	# céu de deserto: azul forte no alto, claro e enevoado no horizonte
	Vector3i(3, 8, 22), Vector3i(5, 12, 26), Vector3i(8, 17, 29), Vector3i(13, 22, 31), Vector3i(21, 27, 31),
	# nuvens e sol
	Vector3i(19, 23, 30), Vector3i(27, 29, 31), Vector3i(31, 31, 31), Vector3i(31, 30, 21),
	# distância (cidade e serras ao longe, azuladas pela névoa)
	Vector3i(10, 12, 21), Vector3i(14, 17, 25), Vector3i(18, 21, 28),
	# mesas de rocha vermelha
	Vector3i(12, 5, 6), Vector3i(19, 8, 6), Vector3i(25, 12, 7), Vector3i(29, 18, 10),
	# areia
	Vector3i(21, 14, 7), Vector3i(26, 19, 10), Vector3i(29, 23, 13), Vector3i(31, 27, 18),
	# asfalto
	Vector3i(9, 9, 11), Vector3i(11, 11, 13), Vector3i(14, 14, 16),
	# zebra e faixas
	Vector3i(17, 2, 3), Vector3i(28, 4, 4), Vector3i(29, 29, 27),
	# cactos
	Vector3i(2, 10, 5), Vector3i(5, 16, 7), Vector3i(10, 22, 8), Vector3i(19, 27, 11),
	# madeira e terra
	Vector3i(9, 5, 3), Vector3i(15, 9, 5), Vector3i(21, 14, 8),
	# metal
	Vector3i(7, 7, 9), Vector3i(15, 15, 17), Vector3i(23, 23, 25),
	# placas
	Vector3i(23, 16, 1), Vector3i(31, 26, 4),
	# letreiros e outdoors
	Vector3i(26, 5, 20), Vector3i(5, 24, 28), Vector3i(31, 15, 3),
	# arbusto seco
	Vector3i(15, 14, 5), Vector3i(22, 21, 9),
	# noite
	Vector3i(1, 1, 6), Vector3i(2, 3, 10), Vector3i(5, 6, 14), Vector3i(10, 7, 6), Vector3i(7, 5, 5),
	Vector3i(5, 5, 8), Vector3i(3, 3, 6), Vector3i(4, 4, 9), Vector3i(2, 7, 5), Vector3i(31, 28, 14),
	# tempestade
	Vector3i(7, 8, 11), Vector3i(11, 12, 16), Vector3i(17, 18, 22),
	# molhado
	Vector3i(6, 7, 10), Vector3i(13, 16, 21), Vector3i(19, 13, 8), Vector3i(15, 10, 6),
	# neve e gelo
	Vector3i(29, 30, 31), Vector3i(21, 24, 29), Vector3i(15, 18, 23), Vector3i(20, 24, 28), Vector3i(11, 17, 15),
	# clarão do raio
	Vector3i(27, 27, 31),
	# janelas da cidade (de dia quase iguais à fachada; à noite o clima as acende) e
	# reflexo no asfalto molhado
	Vector3i(18, 21, 29), Vector3i(19, 21, 28), Vector3i(24, 27, 31),
	# carro: lanterna de dia quase igual ao vermelho (apagada); à noite e na chuva o
	# clima a mantém acesa. A luz de freio é sempre acesa.
	Vector3i(31, 11, 9), Vector3i(31, 5, 7), Vector3i(31, 21, 17),
	# rampas dos carros: luz do alto à esquerda, brilho quase branco no fio das arestas
	Vector3i(10, 1, 3), Vector3i(31, 17, 17),
	Vector3i(9, 10, 14), Vector3i(16, 17, 21), Vector3i(24, 25, 28), Vector3i(28, 29, 31), Vector3i(31, 31, 29),
	Vector3i(8, 2, 12), Vector3i(14, 4, 19), Vector3i(21, 7, 26), Vector3i(27, 13, 30), Vector3i(31, 23, 31),
	Vector3i(2, 4, 12), Vector3i(4, 8, 20), Vector3i(7, 13, 28), Vector3i(13, 20, 31), Vector3i(23, 27, 31),
	# reflexo no vidro do carro
	Vector3i(20, 23, 30),
	# linha da banda de rodagem
	Vector3i(18, 18, 20),
	# HUD: lima e âmbar acesos; oliva apagado (corpo e luz) do meio do conta-giros
	Vector3i(24, 29, 6), Vector3i(31, 20, 2), Vector3i(8, 7, 2), Vector3i(12, 11, 3),
	Vector3i(6, 1, 2), Vector3i(6, 4, 1),
	# tarde: violeta no alto, rosa, laranja e brilho de pêssego no horizonte; serras arroxeadas
	Vector3i(6, 5, 15), Vector3i(13, 8, 20), Vector3i(25, 12, 17), Vector3i(31, 18, 8), Vector3i(31, 26, 16),
	Vector3i(15, 9, 17), Vector3i(21, 12, 17),
	# chão na luz rasante: a listra escura, um tom só abaixo da clara (sem faixas fortes)
	Vector3i(27, 16, 9),
	# granito rosado do Rio: realce quente, luz, corpo malva, sombra e sombra funda violeta
	Vector3i(27, 21, 19), Vector3i(23, 16, 18), Vector3i(18, 12, 16), Vector3i(13, 9, 14), Vector3i(9, 7, 12),
]

static var _colors := PackedColorArray()


static func count() -> int:
	return RGB5.size()


## Cor de 8 bits do índice `index` (expansão de 5 para 8 bits do SNES).
static func color(index: int) -> Color:
	var c := RGB5[index]
	return Color8(_expand(c.x), _expand(c.y), _expand(c.z))


static func colors() -> PackedColorArray:
	if _colors.is_empty():
		for i in RGB5.size():
			_colors.append(color(i))
	return _colors


## Índice da cor `c` (opaca) na paleta, ou -1 se ela não está na paleta.
static func index_of(c: Color) -> int:
	var all := colors()
	for i in all.size():
		var p := all[i]
		if p.r8 == c.r8 and p.g8 == c.g8 and p.b8 == c.b8:
			return i
	return -1


static func _expand(v5: int) -> int:
	return (v5 << 3) | (v5 >> 2)

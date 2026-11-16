class_name LasVegasTrack
extends RefCounted
## Las Vegas (EUA), região EUA, tema deserto. Volta de 1,20 km e 3 voltas, como
## no original (análise §10); o traçado é nosso, recriado a partir da forma do mapa
## da tela de local (ADR-0002, Q19): um laço que gira para a direita, com uma
## contracurva curta no "beliscão". Curvas suaves: no original o rival não cai
## abaixo de ~158 km/h nesta pista (telemetria t00). 240 segmentos de 5 m.
##
##   0– 39  reta principal (largada; pit lane à direita do 4 ao 34)
##  40– 69  curva suave à direita
##  70– 89  reta
##  90–129  morro de 15 m na reta oposta (sobe e desce)
## 130–161  curva longa à direita
## 162–177  contracurva curta à esquerda
## 178–209  curva à direita
## 210–239  reta de chegada


## Placas: 3 por curva a 100/70/40 m; "PITS" 100 m antes da entrada do pit.
const CURVE_SIGN_LEADS: Array[int] = [20, 14, 8]
const PIT_SIGN_LEAD := 20
## Postes de telégrafo à esquerda, um a cada 8 segmentos (40 m).
const POLE_EVERY := 8
const POLE_OFFSET := -3.6
## Postes de luz à direita, a cada 12 segmentos (60 m), fora do pit lane.
const STREET_LAMP_EVERY := 12
const STREET_LAMP_OFFSET := Vector2(1.45, 1.45)
## Outdoors (segmento, tipo, posição lateral): retas oposta e de chegada, fora do pit.
const BILLBOARDS: Array[Array] = [
	[74, &"billboard_cola", 2.6], [84, &"billboard_casino", -2.4],
	[216, &"billboard_motel", 2.6], [230, &"billboard_cola", -2.4], [37, &"billboard_casino", 2.6],
]
## Faixas de vegetação e pedras: perto (rasteiro), meio (cactos) e longe.
const NEAR_KINDS: Array[StringName] = [&"cactus_small", &"bush", &"bush", &"cactus_barrel", &"rock"]
const MID_KINDS: Array[StringName] = [&"cactus", &"cactus", &"cactus_small", &"rock"]
const FAR_KINDS: Array[StringName] = [&"cactus", &"bush", &"rock", &"cactus_small"]
## Formações grandes de rocha (24 m de largura): bem longe, de vez em quando.
const BUTTE_KINDS: Array[StringName] = [&"butte"]
## Chão do deserto (polimento, pedido do usuário: "parecia praia"): pedrinhas e capim seco,
## não sólidos, espalhados perto e no meio.
const GROUND_KINDS: Array[StringName] = [&"pebbles", &"dry_grass", &"pebbles", &"dry_grass", &"bush"]
const GROUND_OFFSET := Vector2(1.3, 4.5)
const NEAR_OFFSET := Vector2(1.5, 2.2)
const MID_OFFSET := Vector2(2.4, 3.3)
const FAR_OFFSET := Vector2(4.0, 6.5)
const BUTTE_OFFSET := Vector2(9.0, 13.0)
const SEED := 1200


static func build() -> TrackData:
	var builder := TrackBuilder.new() \
		.add_straight(40) \
		.add_curve(8, 14, 8, 2.0) \
		.add_straight(20) \
		.add_hill(20, 15.0) \
		.add_hill(20, -15.0) \
		.add_curve(8, 16, 8, 2.5) \
		.add_curve(4, 8, 4, -1.5) \
		.add_curve(8, 16, 8, 2.0) \
		.add_straight(30) \
		.mark_pit(4, 34) \
		.place_curve_signs(CURVE_SIGN_LEADS) \
		.place_pit_sign(PIT_SIGN_LEAD) \
		.row(RoadsideObject.POLE, POLE_EVERY, 0, POLE_OFFSET)
	# postes de luz longe das placas (sem empilhar ao longe)
	builder.scatter_mix([RoadsideObject.STREET_LAMP], TrackBuilder.Side.RIGHT, STREET_LAMP_EVERY, 6, STREET_LAMP_OFFSET,
		SEED + 99, builder.clear_of_tall(TrackBuilder.Side.RIGHT, STREET_LAMP_OFFSET.x))
	for b: Array in BILLBOARDS:
		builder.add_object(b[0], b[1], b[2])
	for side: int in [TrackBuilder.Side.LEFT, TrackBuilder.Side.RIGHT]:
		var s: int = SEED + 10 * side
		builder.scatter_mix(NEAR_KINDS, side, 2, 1, NEAR_OFFSET, s + 1) \
			.scatter_mix(MID_KINDS, side, 4, 2 if side > 0 else 0, MID_OFFSET, s + 2) \
			.scatter_mix(FAR_KINDS, side, 6, 3, FAR_OFFSET, s + 3) \
			.scatter_mix(BUTTE_KINDS, side, 22, 7 if side > 0 else 18, BUTTE_OFFSET, s + 4) \
			.scatter_mix(GROUND_KINDS, side, 1, 0, GROUND_OFFSET, s + 5)
	var track := builder.build()
	track.display_name = "Las Vegas"
	track.country = "EUA"
	track.theme = &"desert"
	track.laps = 3
	return track

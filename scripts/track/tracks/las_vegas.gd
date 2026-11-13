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
## Cactos: um a cada 4 segmentos (20 m) de cada lado, desencontrados.
const CACTUS_EVERY := 4
const CACTUS_OFFSET := Vector2(1.6, 3.0)
const SEED := 1200


static func build() -> TrackData:
	var track := TrackBuilder.new() \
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
		.scatter(RoadsideObject.CACTUS, TrackBuilder.Side.LEFT, CACTUS_EVERY, 0, CACTUS_OFFSET, SEED) \
		.scatter(RoadsideObject.CACTUS, TrackBuilder.Side.RIGHT, CACTUS_EVERY, CACTUS_EVERY / 2, CACTUS_OFFSET, SEED + 1) \
		.build()
	track.display_name = "Las Vegas"
	track.country = "EUA"
	track.theme = &"desert"
	track.laps = 3
	return track

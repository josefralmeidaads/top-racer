class_name RioTrack
extends RefCounted
## Rio de Janeiro (Brasil), pista 4 do original: volta de 2,46 km e 6 voltas (análise §10,
## ADR-0002). O traçado é nosso (pistas/04): um laço que gira para a direita, com o mar por
## fora (à esquerda) na reta longa da orla, uma chicane, a subida contornando um morro, um
## túnel curto atravessando o morro no meio da volta e o pit na reta dos boxes. O tanque
## aguenta ~4 voltas (`FUEL_BURN_SCALE`): pit obrigatório. 492 segmentos de 5 m.
##
##   0– 49  reta dos boxes (largada; pit lane à direita do 6 ao 42)
##  50– 79  curva à direita para a orla
##  80–179  reta da orla (500 m, mar à esquerda)
## 180–203  chicane (esquerda, direita)
## 204–219  reta
## 220–251  subida contornando o morro, curva à esquerda (+14 m)
## 252–289  reta no alto; túnel do 252 ao 269 (90 m) atravessando o morro
## 290–325  curva longa à direita no alto do morro
## 326–347  descida em curva à esquerda (−14 m)
## 348–377  reta
## 378–411  curva à direita
## 412–431  reta
## 432–461  curva à direita para a reta de chegada
## 462–491  reta de chegada

## Trechos nomeados (segmentos, inclusive).
const SEAFRONT := Vector2i(80, 179)
const TUNNEL := Vector2i(252, 269)
## Reta no alto do morro, depois do túnel (o Cristo aparece à frente aqui).
const HILLTOP := Vector2i(270, 289)
const PIT := Vector2i(6, 42)
## Consumo por metro (TrackData.fuel_burn_scale): o carro que mais gasta faz ~4 voltas com
## um tanque; nem o mais econômico fecha as 6 sem parar.
const FUEL_BURN_SCALE := 1.3

## Placas: 3 por curva a 100/70/40 m; "PITS" 100 m antes da entrada do pit.
const CURVE_SIGN_LEADS: Array[int] = [20, 14, 8]
const PIT_SIGN_LEAD := 20
## Postes de luz dos dois lados (cidade iluminada), a cada 10 segmentos (50 m).
const STREET_LAMP_EVERY := 10
const STREET_LAMP_OFFSET := Vector2(1.45, 1.45)
## Outdoors (segmento, tipo, posição lateral), fora do pit e do túnel.
const BILLBOARDS: Array[Array] = [
	[60, &"billboard_cola", 2.6], [212, &"billboard_casino", -2.4],
	[352, &"billboard_motel", 2.6], [420, &"billboard_cola", -2.4], [470, &"billboard_casino", 2.6],
]
## Arte provisória (a de Las Vegas, até o ticket 06): vegetação baixa e pedras.
const NEAR_KINDS: Array[StringName] = [&"bush", &"bush", &"rock"]
const MID_KINDS: Array[StringName] = [&"bush", &"rock", &"bush"]
const FAR_KINDS: Array[StringName] = [&"bush", &"rock"]
const NEAR_OFFSET := Vector2(1.5, 2.2)
const MID_OFFSET := Vector2(2.4, 3.3)
const FAR_OFFSET := Vector2(4.0, 6.5)
const SEED := 2460


static func build() -> TrackData:
	var builder := TrackBuilder.new() \
		.add_straight(50) \
		.add_curve(8, 14, 8, 2.5) \
		.add_straight(SEAFRONT.y - SEAFRONT.x + 1) \
		.add_curve(4, 4, 4, -3.0) \
		.add_curve(4, 4, 4, 3.0) \
		.add_straight(16) \
		.add_curve(8, 16, 8, -2.0, 14.0) \
		.add_straight(38) \
		.add_curve(8, 20, 8, 2.5) \
		.add_curve(6, 10, 6, -1.8, -14.0) \
		.add_straight(30) \
		.add_curve(8, 18, 8, 2.5) \
		.add_straight(20) \
		.add_curve(8, 14, 8, 2.2) \
		.add_straight(30) \
		.mark_pit(PIT.x, PIT.y) \
		.place_curve_signs(CURVE_SIGN_LEADS) \
		.place_pit_sign(PIT_SIGN_LEAD)
	for side: int in [TrackBuilder.Side.LEFT, TrackBuilder.Side.RIGHT]:
		var s: int = SEED + 10 * side
		builder.scatter(RoadsideObject.STREET_LAMP, side, STREET_LAMP_EVERY, 5 if side > 0 else 0, STREET_LAMP_OFFSET, s + 9)
	for b: Array in BILLBOARDS:
		builder.add_object(b[0], b[1], b[2])
	for side: int in [TrackBuilder.Side.LEFT, TrackBuilder.Side.RIGHT]:
		var s: int = SEED + 10 * side
		builder.scatter_mix(NEAR_KINDS, side, 3, 1, NEAR_OFFSET, s + 1) \
			.scatter_mix(MID_KINDS, side, 4, 2 if side > 0 else 0, MID_OFFSET, s + 2) \
			.scatter_mix(FAR_KINDS, side, 5, 3, FAR_OFFSET, s + 3)
	var track := builder.build()
	# o túnel atravessa o morro: nada de objeto de beira lá dentro
	track.mark_tunnel(TUNNEL.x, TUNNEL.y)
	for i in range(TUNNEL.x, TUNNEL.y + 1):
		track.segments[i].objects.clear()
	track.display_name = "Rio de Janeiro"
	track.country = "Brasil"
	track.theme = &"rio"
	track.laps = 6
	track.fuel_burn_scale = FUEL_BURN_SCALE
	return track

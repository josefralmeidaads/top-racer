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
## Outdoors (segmento, tipo, posição lateral), fora do pit, do túnel e da praia.
const BILLBOARDS: Array[Array] = [
	[60, &"billboard_coco", 2.6], [230, &"billboard_radio", -2.6],
	[352, &"billboard_coco", 2.6], [420, &"billboard_radio", -2.4], [470, &"billboard_coco", 2.6],
]
## Orla (larguras de pista a partir do centro; o calçadão vai de 1,08 a 2,08 e a areia
## segue até o mar): coqueiros na beira do calçadão, quiosques e postos de salva-vidas na
## areia, guarda-sóis espalhados; do lado da cidade, bancas, placas de rua e arbustos.
const PALM_ROW_OFFSET := -2.25
const KIOSKS: Array[int] = [90, 120, 150, 174]
const KIOSK_OFFSET := -2.7
const LIFEGUARD_POSTS: Array[int] = [103, 161]
const LIFEGUARD_OFFSET := -4.4
const PARASOL_KINDS: Array[StringName] = [&"parasol_red", &"parasol_yellow"]
const PARASOL_OFFSET := Vector2(3.2, 7.5)
const NEWSSTANDS: Array[int] = [96, 152]
const STREET_SIGNS: Array[int] = [84, 128, 176]
## Mais para fora que os postes (1,45) e as placas de curva (1,30): não se empilham ao longe.
const STREET_SIGN_OFFSET := 2.0
## Mureta da beira da baía, depois da orla (o mar continua à esquerda): um bloco por segmento.
const SEAWALL := Vector2i(182, 219)
const SEAWALL_OFFSET := -1.35
## Vegetação do resto: capim rasteiro (denso), arbustos, coqueiros nos morros.
const GRASS_KINDS: Array[StringName] = [&"tall_grass", &"grass_patch", &"grass_patch", &"tall_grass", &"shrub"]
const NEAR_KINDS: Array[StringName] = [&"shrub", &"tall_grass", &"palm_short"]
const FAR_KINDS: Array[StringName] = [&"palm_tall", &"palm_short", &"shrub"]
const GRASS_OFFSET := Vector2(1.25, 2.6)
## Segunda passada de capim mais longe e bosques de coqueiros ao fundo (a encosta verde).
const CLUMP_OFFSET := Vector2(2.6, 5.5)
const GROVE_KINDS: Array[StringName] = [&"palm_tall", &"palm_tall", &"palm_short"]
const GROVE_OFFSET := Vector2(6.5, 10.0)
const NEAR_OFFSET := Vector2(1.6, 2.6)
const FAR_OFFSET := Vector2(3.0, 6.5)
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
		.mark_seafront(SEAFRONT.x, SEAFRONT.y) \
		.place_curve_signs(CURVE_SIGN_LEADS) \
		.place_pit_sign(PIT_SIGN_LEAD)
	var beach := func(i: int) -> bool: return builder.track().segments[i].seafront
	var inland := func(i: int) -> bool: return not builder.track().segments[i].seafront
	for b: Array in BILLBOARDS:
		builder.add_object(b[0], b[1], b[2])
	# placas de rua antes dos postes: os postes desviam delas (nada empilhado ao longe)
	for i: int in STREET_SIGNS:
		builder.add_object(i, RoadsideObject.STREET_SIGN, STREET_SIGN_OFFSET)
	for side: int in [TrackBuilder.Side.LEFT, TrackBuilder.Side.RIGHT]:
		var s: int = SEED + 10 * side
		builder.scatter_mix([RoadsideObject.STREET_LAMP], side, STREET_LAMP_EVERY, 5 if side > 0 else 0, STREET_LAMP_OFFSET,
			s + 9, builder.clear_of_tall(side, STREET_LAMP_OFFSET.x))
	# orla, lado do mar
	builder.row(RoadsideObject.PALM_TALL, 6, 1, PALM_ROW_OFFSET, beach) \
		.row(RoadsideObject.PALM_SHORT, 6, 4, PALM_ROW_OFFSET - 0.1, beach)
	for i: int in KIOSKS:
		builder.add_object(i, RoadsideObject.KIOSK, KIOSK_OFFSET)
	for i: int in LIFEGUARD_POSTS:
		builder.add_object(i, RoadsideObject.LIFEGUARD_POST, LIFEGUARD_OFFSET)
	builder.scatter_mix(PARASOL_KINDS, TrackBuilder.Side.LEFT, 1, 0, PARASOL_OFFSET, SEED + 31, beach) \
		.scatter_mix(PARASOL_KINDS, TrackBuilder.Side.LEFT, 2, 1, PARASOL_OFFSET, SEED + 32, beach)
	# orla, lado da cidade
	for i: int in NEWSSTANDS:
		builder.add_object(i, RoadsideObject.NEWSSTAND, 1.75)
	# mureta da baía
	for i in range(SEAWALL.x, SEAWALL.y + 1):
		if builder.has_room(i, SEAWALL_OFFSET):
			builder.add_object(i, RoadsideObject.SEAWALL, SEAWALL_OFFSET)
	# vegetação: do lado do mar só fora da orla; do lado da cidade em toda a volta
	for side: int in [TrackBuilder.Side.LEFT, TrackBuilder.Side.RIGHT]:
		var s: int = SEED + 10 * side
		var where: Callable = inland if side < 0 else Callable()
		builder.scatter_mix(GRASS_KINDS, side, 1, 0, GRASS_OFFSET, s + 1, where) \
			.scatter_mix(GRASS_KINDS, side, 1, 0, CLUMP_OFFSET, s + 4, where) \
			.scatter_mix(NEAR_KINDS, side, 2, 1, NEAR_OFFSET, s + 2, where) \
			.scatter_mix(FAR_KINDS, side, 3, 2 if side > 0 else 0, FAR_OFFSET, s + 3, where) \
			.scatter_mix(GROVE_KINDS, side, 5, 4 if side > 0 else 1, GROVE_OFFSET, s + 5, where)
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

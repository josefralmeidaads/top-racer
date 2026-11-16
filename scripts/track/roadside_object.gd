class_name RoadsideObject
extends Resource
## Objeto de beira de pista (cacto, placa de curva...) preso a um segmento.

const CACTUS := &"cactus"
const CACTUS_SMALL := &"cactus_small"
const CACTUS_BARREL := &"cactus_barrel"
const ROCK := &"rock"
## Formação grande de rocha vermelha, longe da pista.
const BUTTE := &"butte"
const BUSH := &"bush"
## Poste de telégrafo: fila regular ao longo da pista.
const POLE := &"pole"
## Poste de luz (a lâmpada acende à noite).
const STREET_LAMP := &"street_lamp"
## Outdoors com marcas inventadas.
const BILLBOARD_COLA := &"billboard_cola"
const BILLBOARD_CASINO := &"billboard_casino"
const BILLBOARD_MOTEL := &"billboard_motel"
## Rio de Janeiro (pistas/06): coqueiros, capim, arbusto tropical, quiosque, guarda-sóis,
## posto de salva-vidas, banca de jornal, mureta, placa de rua azul e outdoors.
const PALM_TALL := &"palm_tall"
const PALM_SHORT := &"palm_short"
const TALL_GRASS := &"tall_grass"
## Grama rasteira com trevos e florzinhas (quebra o chão liso perto da pista).
const GRASS_PATCH := &"grass_patch"
const SHRUB := &"shrub"
const KIOSK := &"kiosk"
const PARASOL_RED := &"parasol_red"
const PARASOL_YELLOW := &"parasol_yellow"
const LIFEGUARD_POST := &"lifeguard_post"
const NEWSSTAND := &"newsstand"
const SEAWALL := &"seawall"
const STREET_SIGN := &"street_sign"
const BILLBOARD_COCO := &"billboard_coco"
const BILLBOARD_RADIO := &"billboard_radio"
## Placas com chevron, do lado de fora da curva, apontando para o lado dela.
const CURVE_SIGN_LEFT := &"curve_sign_left"
const CURVE_SIGN_RIGHT := &"curve_sign_right"
## Placa "PITS" antes da entrada do pit lane.
const PIT_SIGN := &"pit_sign"

@export var kind: StringName = &""
## Posição lateral em larguras de pista: -1 = borda esquerda, +1 = borda direita.
## Objetos de beira ficam fora do asfalto (|offset| > 1).
@export var offset: float = 0.0


static func create(object_kind: StringName, lateral_offset: float) -> RoadsideObject:
	var obj := RoadsideObject.new()
	obj.kind = object_kind
	obj.offset = lateral_offset
	return obj

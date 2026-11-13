class_name RoadsideObject
extends Resource
## Objeto de beira de pista (cacto, placa de curva...) preso a um segmento.

const CACTUS := &"cactus"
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

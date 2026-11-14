class_name CarSheet
extends Resource
## Folha do carro visto de trás e os pontos de referência de cada quadro (escapes, pneus
## de trás, frente do carro), relativos ao pé do carro. Gerado por
## tools/art/make_car_sheet.gd: não edite à mão.
##
## Coluna da folha = virada × fases do pneu + fase; linha = inclinação × variações + variação.
## Virada: 0 forte à esquerda … 2 reto … 4 forte à direita. Inclinação: 0 descida,
## 1 plano, 2 subida. Variação: 0 normal, 1 freando, 2 pneu sujo, 3 sujo e freando.

@export var texture: Texture2D
@export var frame_size := Vector2i(88, 44)
## Pé do carro (meio do eixo traseiro, no chão) dentro do quadro.
@export var origin := Vector2(44.0, 41.0)
@export var yaw_count: int = 5
@export var pitch_count: int = 3
@export var variant_count: int = 4
## 4 escapes, 2 de cada lado: a chama sai do meio de cada par, maior (fogo misturado).
@export var paired_exhausts: bool = false
## Fases da banda de rodagem (a linha clara desce 1 px por fase).
@export var phase_count: int = 2
## Por quadro (inclinação × yaw_count + virada): 2 escapes, 2 pneus de trás, 2 lanternas
## e 1 frente.
@export var exhausts := PackedVector2Array()
@export var rear_tires := PackedVector2Array()
@export var lamps := PackedVector2Array()
@export var fronts := PackedVector2Array()


func straight_yaw() -> int:
	return yaw_count / 2


func level_pitch() -> int:
	return pitch_count / 2


## Coordenadas do quadro na folha (para Sprite2D.frame_coords).
func coords(yaw: int, pitch: int, variant: int, phase: int) -> Vector2i:
	return Vector2i(yaw * phase_count + phase, pitch * variant_count + variant)


func exhausts_of(yaw: int, pitch: int) -> PackedVector2Array:
	var i := (pitch * yaw_count + yaw) * 2
	return exhausts.slice(i, i + 2)


func rear_tires_of(yaw: int, pitch: int) -> PackedVector2Array:
	var i := (pitch * yaw_count + yaw) * 2
	return rear_tires.slice(i, i + 2)


func lamps_of(yaw: int, pitch: int) -> PackedVector2Array:
	var i := (pitch * yaw_count + yaw) * 2
	return lamps.slice(i, i + 2)


func front_of(yaw: int, pitch: int) -> Vector2:
	return fronts[pitch * yaw_count + yaw]

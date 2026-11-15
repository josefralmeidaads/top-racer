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

@export_group("Efeitos próprios (identidade HD)")
## Opcionais: halo das lanternas (2 quadros), chama do nitro (4) e reflexo dela (4) feitos
## para esta folha. Vazios = os efeitos da arte original.
@export var lamp_glow_texture: Texture2D
@export var flame_texture: Texture2D
@export var nitro_glow_texture: Texture2D

@export_group("Vista de cima (cena de pit)")
## O mesmo modelo visto de cima, frente para a direita: 16 quadros lado a lado, um por
## combinação de rodas sem pneu (bits: 1 trás-esq., 2 trás-dir., 4 frente-esq., 8 frente-dir.;
## o lado esquerdo do carro fica para o alto da tela).
@export var top_texture: Texture2D
@export var top_shadow: Texture2D
@export var top_frame_size := Vector2i(60, 40)
## Centro de cada roda (trás-esq., trás-dir., frente-esq., frente-dir.) e o meio da frente,
## relativos ao meio do quadro de cima.
@export var top_wheels := PackedVector2Array()
@export var top_front := Vector2.ZERO


@export_group("De longe (adversários na pista)")
## O mesmo modelo desenhado em vários tamanhos (como os objetos de beira): linha = tamanho,
## quadro = virada × far_variants + freando. Pé do carro no meio da base de cada quadro.
@export var far_texture: Texture2D
## Escala de cada tamanho (1 = o quadro do carro a RoadViewSettings.car_distance_m).
@export var far_scales := PackedFloat32Array()
@export var far_variants: int = 2
## Retângulo de cada quadro na folha, na ordem tamanho → virada → variação.
@export var far_rects: Array[Rect2i] = []

## Tamanhos prontos por quadro de longe (feitos uma vez, na primeira vez que são pedidos).
var _far_cache: Dictionary[int, SpriteSizes] = {}


## Os tamanhos prontos do carro de longe na virada `yaw`, freando ou não, do maior ao menor.
func far_sizes(yaw: int, braking: bool) -> SpriteSizes:
	var frame := yaw * far_variants + (1 if braking else 0)
	if _far_cache.has(frame):
		return _far_cache[frame]
	var sizes := SpriteSizes.new()
	var per_size := yaw_count * far_variants
	for k in far_scales.size():
		var atlas := AtlasTexture.new()
		atlas.atlas = far_texture
		atlas.region = Rect2(far_rects[k * per_size + frame])
		sizes.textures.append(atlas)
	_far_cache[frame] = sizes
	return sizes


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

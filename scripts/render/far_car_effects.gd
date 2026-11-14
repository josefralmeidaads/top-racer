class_name FarCarEffects
extends Resource
## Luzes e nitro dos carros de longe (o pelotão), nos mesmos tamanhos prontos da folha de
## longe dos carros (CarSheet.far_scales): halo das lanternas, chama e reflexo do nitro,
## iguais aos do carro grande no tamanho 1. Gerado por tools/art/make_car_sheet.gd: não
## edite à mão.

const LAMP := 0
const FLAME := 2
const GLOW := 10
const PER_SCALE := 18

@export var texture: Texture2D
@export var scales := PackedFloat32Array()
## Retângulo de cada quadro: tamanho × PER_SCALE + quadro (LAMP + freando, FLAME + largo × 4
## + fase, GLOW + largo × 4 + fase).
@export var rects: Array[Rect2i] = []

var _cache: Dictionary[int, AtlasTexture] = {}


func scale_count() -> int:
	return scales.size()


## Halo da lanterna no tamanho `size`: fraco (aceso) ou forte (freando).
func lamp(size: int, braking: bool) -> AtlasTexture:
	return _frame(size, LAMP + (1 if braking else 0))


## Chama do nitro (`wide` = 2 escapes juntos), fase 0..3.
func flame(size: int, wide: bool, phase: int) -> AtlasTexture:
	return _frame(size, FLAME + (4 if wide else 0) + phase % 4)


## Reflexo do nitro no asfalto, fase 0..3.
func glow(size: int, wide: bool, phase: int) -> AtlasTexture:
	return _frame(size, GLOW + (4 if wide else 0) + phase % 4)


func _frame(size: int, cell: int) -> AtlasTexture:
	var i := size * PER_SCALE + cell
	if not _cache.has(i):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(rects[i])
		_cache[i] = atlas
	return _cache[i]

extends SceneTree
## Cada camada de fundo pintada no padrão x e em x + WIDTH tem de bater pixel a pixel
## (sem costura quando a camada repete). Saída 0 = ok, 1 = alguma camada com costura.
##
## Rodar:  godot --headless --path . -s res://tools/art/check_tiling.gd

const Background := preload("res://tools/art/desert_background.gd")
const Gen := preload("res://tools/art/gen_sprites.gd")
const Rio := preload("res://tools/art/rio_background.gd")


func _init() -> void:
	var w: int = Background.WIDTH
	var layers: Dictionary[String, Array] = {
		"sky": [Background.sky(0), Background.sky(w)],
		"clouds": [Background.clouds(Gen.SEED_CLOUDS, 0), Background.clouds(Gen.SEED_CLOUDS, w)],
		"far": [Background.far(Gen.SEED_FAR, 0), Background.far(Gen.SEED_FAR, w)],
		"near": [Background.near(Gen.SEED_NEAR, 0), Background.near(Gen.SEED_NEAR, w)],
		"rio_clouds": [Rio.clouds(Gen.SEED_RIO_CLOUDS, 0), Rio.clouds(Gen.SEED_RIO_CLOUDS, Rio.CLOUDS_WIDTH)],
		"rio_far": [Rio.far(Gen.SEED_RIO_FAR, 0), Rio.far(Gen.SEED_RIO_FAR, Rio.FAR_WIDTH)],
		"rio_near": [Rio.near(Gen.SEED_RIO_NEAR, 0), Rio.near(Gen.SEED_RIO_NEAR, Rio.NEAR_WIDTH)],
	}
	var failed: int = 0
	for name: String in layers:
		var a: PixelCanvas = layers[name][0]
		var b: PixelCanvas = layers[name][1]
		var ok: bool = a.data == b.data
		print("%s %s" % ["ok  " if ok else "FAIL", name])
		if not ok:
			failed += 1
	print("emenda: %d camadas, %d com costura" % [layers.size(), failed])
	quit(0 if failed == 0 else 1)

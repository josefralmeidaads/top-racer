extends SceneTree
## Gera resources/themes/rio.tres (pistas/04 e 05): o tema do Rio de Janeiro. Parte do do
## deserto com o chão trocado por grama (listras verdes, sombra verde-escura), sem a palha
## rolando nem o calor do deserto, e o fundo do Rio (pistas/05): céu (o do deserto), cúmulos
## e as camadas em panorama com os marcos (tools/art/rio_background.gd). Os objetos de beira
## continuam os de Las Vegas até o ticket 06. Rode depois de make_desert_theme e gen_sprites.
## Não edite o .tres à mão.
##
## Rodar:  godot --headless --path . -s res://tools/art/make_rio_theme.gd

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const DESERT := "res://resources/themes/desert.tres"
const OUT := "res://resources/themes/rio.tres"
const BG := "res://assets/sprites/background/"
const RioBackground := preload("res://tools/art/rio_background.gd")


func _init() -> void:
	var theme: RoadTheme = load(DESERT).duplicate()
	theme.ground_light = Pal.color(Pal.GREEN_LIGHT)
	theme.ground_dark = Pal.color(Pal.GREEN)
	theme.shadow_color = Pal.color(Pal.GREEN_DARK)
	theme.shadow_soft_color = Pal.color(Pal.GREEN)
	theme.tumbleweed_frames.clear()
	theme.dust_color = Color(0, 0, 0, 0)
	theme.heat_haze = false
	theme.ground = RoadTheme.Ground.GRASS
	theme.ground_debris = PackedColorArray([Pal.color(Pal.GREEN), Pal.color(Pal.GREEN_DARK), Pal.color(Pal.GREEN_LIGHT)])
	var marks: Dictionary = RioBackground.anchors()
	var sky: BackdropLayer = theme.backdrops[0].duplicate()
	theme.backdrops = [
		sky,
		_layer("rio_clouds.png", 0.3, 2.0, 8),
		_layer("rio_far.png", 0.0, 0.0, 0, {&"pao_de_acucar": marks[&"pao_de_acucar"], &"cristo": marks[&"cristo"]}),
		_layer("rio_near.png", 0.0, 0.0, 0, {&"orla": marks[&"orla"], &"morro": marks[&"morro"]}),
	]
	var err := ResourceSaver.save(theme, OUT)
	print("tema do Rio salvo em %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)


## Uma camada do fundo; com `landmarks`, em panorama (presa ao traçado).
func _layer(file: String, scroll: float, drift: float, lift: int, landmarks: Dictionary = {}) -> BackdropLayer:
	var layer := BackdropLayer.new()
	layer.texture = load(BG + file)
	layer.scroll_factor = scroll
	layer.drift_px_s = drift
	layer.lift_px = lift
	layer.panorama = not landmarks.is_empty()
	for k: StringName in landmarks:
		layer.landmarks[k] = landmarks[k]
	return layer

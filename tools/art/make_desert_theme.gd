extends SceneTree
## Gera resources/themes/desert.tres: cores do chão tiradas da TopRacerPalette, camadas
## de fundo e objetos de beira (textura + altura no mundo). Não edite o .tres à mão:
## mude aqui e rode de novo (tools/art/generate.ps1 já chama este script).
##
## Rodar:  godot --headless --path . -s res://tools/art/make_desert_theme.gd

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const OUT := "res://resources/themes/desert.tres"
const SPRITES := "res://assets/sprites/"

## Tipo de objeto -> [arquivo em roadside/, altura no mundo em metros].
const OBJECTS: Dictionary[StringName, Array] = {
	&"cactus": ["cactus.png", 6.0],
	&"cactus_small": ["cactus_small.png", 3.0],
	&"cactus_barrel": ["cactus_barrel.png", 1.1],
	&"rock": ["rock.png", 1.8],
	&"butte": ["butte.png", 16.0],
	&"bush": ["bush.png", 1.2],
	&"pebbles": ["pebbles.png", 0.45],
	&"dry_grass": ["dry_grass.png", 0.7],
	&"pole": ["pole.png", 9.0],
	&"street_lamp": ["street_lamp.png", 8.0],
	&"street_lamp_left": ["street_lamp_left.png", 8.0],
	&"curve_sign_left": ["sign_curve_left.png", 3.0],
	&"curve_sign_right": ["sign_curve_right.png", 3.0],
	&"pit_sign": ["sign_pits.png", 3.5],
	&"billboard_cola": ["billboard_cola.png", 7.5],
	&"billboard_casino": ["billboard_casino.png", 7.5],
	&"billboard_motel": ["billboard_motel.png", 7.5],
}

## Camadas de trás para a frente: [arquivo em background/, scroll_factor, drift_px_s, lift_px].
const BACKDROPS: Array[Array] = [
	["desert_sky.png", 0.15, 0.0, 0],
	["desert_clouds.png", 0.3, 2.0, 8],
	["desert_far.png", 0.5, 0.0, 0],
	["desert_near.png", 1.0, 0.0, 0],
]


func _init() -> void:
	var theme := RoadTheme.new()
	theme.ground_light = Pal.color(Pal.MESA_LIGHT)
	theme.ground_dark = Pal.color(Pal.SAND_DARK)
	theme.road_light = Pal.color(Pal.ASPHALT_LIGHT)
	theme.road_dark = Pal.color(Pal.ASPHALT_DARK)
	theme.rumble_light = Pal.color(Pal.WHITE)
	theme.rumble_dark = Pal.color(Pal.RED)
	theme.lane_line = Pal.color(Pal.BONE)
	theme.shadow_color = Pal.color(Pal.MESA_DARK)
	theme.shadow_soft_color = Pal.color(Pal.MESA)
	for frame: int in 4:
		theme.tumbleweed_frames.append(_sizes("effects/tumbleweed_%d" % frame))
		theme.snow_roller_frames.append(_sizes("effects/snow_roller_%d" % frame))
	theme.tumbleweed_height_m = 0.9
	theme.dust_color = Pal.color(Pal.SAND_LIGHT)
	theme.heat_haze = true
	theme.ground = RoadTheme.Ground.SAND
	theme.ground_debris = PackedColorArray([Pal.color(Pal.SAND_LIGHT), Pal.color(Pal.BONE), Pal.color(Pal.SAND_DARK)])
	for entry: Array in BACKDROPS:
		var layer := BackdropLayer.new()
		layer.texture = load(SPRITES + "background/" + entry[0])
		layer.scroll_factor = entry[1]
		layer.drift_px_s = entry[2]
		layer.lift_px = entry[3]
		theme.backdrops.append(layer)
	for kind: StringName in OBJECTS:
		theme.object_sizes[kind] = _sizes("roadside/" + String(OBJECTS[kind][0]).get_basename())
		theme.object_heights_m[kind] = OBJECTS[kind][1]
	# poste à esquerda da pista: o espelho, com a luminária virada para a pista (pistas/07)
	theme.left_variants = {&"street_lamp": &"street_lamp_left"}
	var err := ResourceSaver.save(theme, OUT)
	print("tema do deserto salvo em %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)


## Os tamanhos prontos de um sprite (pasta `dir` em assets/sprites/), do maior ao menor.
func _sizes(dir: String) -> SpriteSizes:
	var sizes := SpriteSizes.new()
	var files := DirAccess.get_files_at(SPRITES + dir)
	var pngs: Array[String] = []
	for f in files:
		if f.get_extension() == "png":
			pngs.append(f)
	pngs.sort()
	pngs.reverse()
	for f in pngs:
		sizes.textures.append(load(SPRITES + dir + "/" + f))
	return sizes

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
const DesertTheme := preload("res://tools/art/make_desert_theme.gd")
const SPRITES := "res://assets/sprites/"
## Objetos do Rio (pistas/06): tipo -> [pasta em roadside/, altura no mundo em metros]. Os
## compartilhados (poste de luz, placas) vêm do tema do deserto; os do deserto saem.
const OBJECTS: Dictionary[StringName, Array] = {
	&"palm_tall": ["palm_tall", 12.5],
	&"palm_short": ["palm_short", 7.0],
	&"palm_tall_left": ["palm_tall_left", 12.5],
	&"palm_short_left": ["palm_short_left", 7.0],
	&"tall_grass": ["tall_grass", 1.0],
	&"grass_patch": ["grass_patch", 0.32],
	&"shrub": ["shrub", 1.6],
	&"kiosk": ["kiosk", 4.4],
	&"parasol_red": ["parasol_red", 2.5],
	&"parasol_yellow": ["parasol_yellow", 2.5],
	&"lifeguard_post": ["lifeguard_post", 6.2],
	&"newsstand": ["newsstand", 3.0],
	&"seawall": ["seawall", 0.9],
	&"street_sign": ["street_sign", 3.4],
	&"billboard_coco": ["billboard_coco", 7.5],
	&"billboard_radio": ["billboard_radio", 7.5],
}
const SHARED: Array[StringName] = [&"street_lamp", &"street_lamp_left", &"curve_sign_left", &"curve_sign_right", &"pit_sign"]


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
	# orla: pedra portuguesa (basalto escuro e calcário claro), meio-fio e areia
	theme.promenade_dark = Pal.color(Pal.GREY_DARK)
	theme.promenade_light = Pal.color(Pal.BONE)
	theme.promenade_mid = Pal.color(Pal.GREY)
	theme.promenade_kerb = Pal.color(Pal.GREY_LIGHT)
	theme.beach_light = Pal.color(Pal.SAND_LIGHT)
	theme.beach_dark = Pal.color(Pal.SAND)
	theme.ground_debris = PackedColorArray([Pal.color(Pal.GREEN), Pal.color(Pal.GREEN_DARK), Pal.color(Pal.GREEN_LIGHT)])
	var sizes: Dictionary[StringName, SpriteSizes] = {}
	var heights: Dictionary[StringName, float] = {}
	for kind: StringName in SHARED:
		sizes[kind] = theme.object_sizes[kind]
		heights[kind] = theme.object_heights_m[kind]
	for kind: StringName in OBJECTS:
		sizes[kind] = _sizes("roadside/" + String(OBJECTS[kind][0]))
		heights[kind] = OBJECTS[kind][1]
	theme.object_sizes = sizes
	# coqueiros pendem para a pista dos dois lados (o poste da esquerda vem do tema do deserto)
	theme.left_variants[&"palm_tall"] = &"palm_tall_left"
	theme.left_variants[&"palm_short"] = &"palm_short_left"
	theme.object_heights_m = heights
	var marks: Dictionary = RioBackground.anchors()
	var sky: BackdropLayer = theme.backdrops[0].duplicate()
	theme.backdrops = [
		sky,
		_layer("rio_clouds.png", 0.3, 2.0, 8),
		_far_layer(marks),
		_layer("rio_near.png", 0.0, 0.0, 0, {&"orla": marks[&"orla"], &"morro": marks[&"morro"]}),
	]
	# Cristo aceso à noite, na cor do mês (pistas/07g)
	theme.landmark_light_key = &"cristo"
	theme.landmark_light_anchor = RioBackground.CRISTO_LIT_ANCHOR
	for cor: String in RioBackground.CRISTO_RAMPS:
		theme.landmark_lights[StringName(cor)] = load(SPRITES + "background/cristo_lit_%s.png" % cor)
	# túnel do Rio (pistas/08): boca no morro de granito rosado com mata em bolotas (como o
	# Corcovado do fundo) e friso verde nos azulejos; o resto vem do tema do deserto
	theme.portal_rock = DesertTheme._ramp([Pal.GRANITE_HI, Pal.GRANITE_LIGHT, Pal.GRANITE, Pal.GRANITE_DARK, Pal.GRANITE_SHADOW])
	theme.portal_green = DesertTheme._ramp([Pal.GREEN_HI, Pal.GREEN_LIGHT, Pal.GREEN, Pal.GREEN_DARK, Pal.GREEN_DARK])
	theme.portal_concrete = DesertTheme._ramp([Pal.BONE, Pal.GREY_LIGHT, Pal.GREY, Pal.GREY_DARK, Pal.GRANITE_SHADOW])
	theme.tunnel_stripe = DesertTheme._ramp([Pal.GREEN_LIGHT, Pal.GREEN, Pal.GREEN_DARK, Pal.NIGHT_ROAD_DARK, Pal.INK])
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


## Os tamanhos prontos de um sprite (pasta `dir` em assets/sprites/), do maior ao menor.
func _sizes(dir: String) -> SpriteSizes:
	var out := SpriteSizes.new()
	var pngs: Array[String] = []
	for f in DirAccess.get_files_at(SPRITES + dir):
		if f.get_extension() == "png":
			pngs.append(f)
	pngs.sort()
	pngs.reverse()
	for f in pngs:
		out.textures.append(load(SPRITES + dir + "/" + f))
	return out


## A camada distante com os marcos e a linha do pé do Cristo (a cabeça é o pixel mais alto da
## coluna dele; o pé fica 9 linhas abaixo, como em rio_background.CRISTO).
func _far_layer(marks: Dictionary) -> BackdropLayer:
	var layer := _layer("rio_far.png", 0.0, 0.0, 0, {&"pao_de_acucar": marks[&"pao_de_acucar"], &"cristo": marks[&"cristo"]})
	var img: Image = layer.texture.get_image()
	var col: int = marks[&"cristo"]
	for y: int in img.get_height():
		if img.get_pixel(col, y).a > 0.5:
			layer.landmark_rows[&"cristo"] = y + RioBackground.CRISTO_HEAD
			break
	# os bondinhos andam nos cabos do Pão de Açúcar (pistas/07i)
	layer.cableways = RioBackground.cableways(marks[&"pao_de_acucar"])
	return layer


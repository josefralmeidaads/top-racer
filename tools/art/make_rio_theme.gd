extends SceneTree
## Gera resources/themes/rio.tres (pistas/04): o tema básico do Rio de Janeiro. Por enquanto
## é o do deserto com o chão trocado por grama (listras verdes, sombra verde-escura), sem a
## palha rolando nem o calor do deserto; o fundo e os objetos de beira continuam os de Las
## Vegas até os tickets 05 (fundo) e 06 (chão e objetos). Rode depois de make_desert_theme.
## Não edite o .tres à mão.
##
## Rodar:  godot --headless --path . -s res://tools/art/make_rio_theme.gd

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const DESERT := "res://resources/themes/desert.tres"
const OUT := "res://resources/themes/rio.tres"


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
	var err := ResourceSaver.save(theme, OUT)
	print("tema do Rio salvo em %s (%s)" % [OUT, error_string(err)])
	quit(0 if err == OK else 1)

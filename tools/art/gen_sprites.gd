extends SceneTree
## Gera toda a arte do deserto (ADR-0006) a partir dos painters: fundo em camadas e
## objetos de beira. Determinístico: sementes fixas, nada que dependa de hora.
## Também exporta a paleta para assets/palette/ e uma folha de prévia.
## Os painters pintam em meia resolução; aqui tudo é ampliado 2× (blocos de 2×2 pixels,
## o ar rústico de cartucho de 16 bits).
##
## Rodar (raiz do projeto):  godot --headless --path . -s res://tools/art/gen_sprites.gd
## Ou tools/art/generate.ps1 -Verify, que também verifica determinismo, paleta e emenda.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Background := preload("res://tools/art/desert_background.gd")
const Props := preload("res://tools/art/desert_props.gd")
const Ground := preload("res://tools/art/desert_ground.gd")

const SPRITES: String = "res://assets/sprites/"
const PALETTE_DIR: String = "res://assets/palette/"
const PREVIEW: String = "res://assets/preview/desert_sheet.png"
const SEED_CLOUDS: int = 3301
const SEED_FAR: int = 4127
const SEED_NEAR: int = 5519


func _init() -> void:
	var out: Dictionary[String, PixelCanvas] = sprites()
	for path: String in out:
		out[path].save_png(SPRITES + path)
	_export_palette()
	_preview(out)
	print("arte gerada: %d sprites, paleta de %d cores" % [out.size(), Pal.count()])
	quit()


## Caminho publicado (relativo a assets/sprites/) -> canvas final (já ampliado 2×).
static func sprites() -> Dictionary[String, PixelCanvas]:
	var half: Dictionary[String, PixelCanvas] = {}
	half["background/desert_sky.png"] = Background.sky()
	half["background/desert_clouds.png"] = Background.clouds(SEED_CLOUDS)
	half["background/desert_far.png"] = Background.far(SEED_FAR)
	half["background/desert_near.png"] = Background.near(SEED_NEAR)
	half["ground/sand.png"] = Ground.pair(
			Ground.grain(Pal.SAND, Pal.SAND_LIGHT, Pal.SAND_DARK, 0.18, 7101),
			Ground.grain(Pal.SAND_DARK, Pal.SAND, Pal.SAND_SHADOW, 0.18, 7102))
	half["ground/road.png"] = Ground.pair(
			Ground.grain(Pal.ASPHALT_LIGHT, Pal.GREY, Pal.ASPHALT, 0.14, 7103),
			Ground.grain(Pal.ASPHALT, Pal.ASPHALT_LIGHT, Pal.ASPHALT_DARK, 0.14, 7104))
	half["roadside/cactus.png"] = Props.saguaro()
	half["roadside/cactus_small.png"] = Props.cactus_small()
	half["roadside/cactus_barrel.png"] = Props.cactus_barrel()
	half["roadside/rock.png"] = Props.rock(1203)
	half["roadside/bush.png"] = Props.bush(1204)
	half["roadside/pole.png"] = Props.pole()
	half["roadside/sign_curve_left.png"] = Props.curve_sign(-1)
	half["roadside/sign_curve_right.png"] = Props.curve_sign(1)
	half["roadside/sign_pits.png"] = Props.pit_sign()
	half["roadside/billboard_cola.png"] = Props.billboard("NITRO", "COLA", Pal.RED, Pal.WHITE, Pal.YELLOW)
	half["roadside/billboard_casino.png"] = Props.billboard("LUCKY", "CASINO", Pal.MAGENTA, Pal.YELLOW, Pal.CYAN)
	half["roadside/billboard_motel.png"] = Props.billboard("MOTEL", "24 HORAS", Pal.CYAN, Pal.INK, Pal.WHITE)
	for frame: int in 4:
		half["effects/tumbleweed_%d.png" % frame] = Props.tumbleweed(frame)
	var out: Dictionary[String, PixelCanvas] = {}
	for path: String in half:
		out[path] = half[path].scaled(2)
	return out


func _export_palette() -> void:
	var dir := ProjectSettings.globalize_path(PALETTE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var hex := ""
	var gpl := "GIMP Palette\nName: TOP_RACER\nColumns: 8\n#\n"
	var strip := PixelCanvas.new(Pal.count(), 1)
	for i: int in Pal.count():
		var c: Color = Pal.color(i)
		hex += c.to_html(false) + "\n"
		gpl += "%3d %3d %3d\t%s\n" % [c.r8, c.g8, c.b8, Pal.NAMES[i]]
		strip.set_px(i, 0, i)
	FileAccess.open(dir.path_join("top_racer_palette.hex"), FileAccess.WRITE).store_string(hex)
	FileAccess.open(dir.path_join("top_racer_palette.gpl"), FileAccess.WRITE).store_string(gpl)
	strip.save_png(PALETTE_DIR + "top_racer_palette.png")


## Folha de prévia 2× para revisão (assets/preview tem .gdignore: não entra no jogo).
func _preview(out: Dictionary[String, PixelCanvas]) -> void:
	var sheet := PixelCanvas.new(512, 320)
	sheet.fill(Pal.SKY_HAZE)
	var y: int = 0
	for path: String in ["background/desert_sky.png", "background/desert_clouds.png", "background/desert_far.png", "background/desert_near.png"]:
		sheet.blit(out[path], 0, y)
		y += out[path].height + 2
	var x: int = 0
	var row_h: int = 0
	for path: String in out:
		if path.begins_with("background") or path.begins_with("ground"):
			continue
		var c: PixelCanvas = out[path]
		if x + c.width > 512:
			x = 0
			y += row_h + 4
			row_h = 0
		sheet.blit(c, x, y)
		x += c.width + 6
		row_h = maxi(row_h, c.height)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PREVIEW.get_base_dir()))
	sheet.scaled(2).save_png(PREVIEW)

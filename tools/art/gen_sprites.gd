extends SceneTree
## Gera toda a arte do deserto (ADR-0006) a partir dos painters: fundo em camadas e
## objetos de beira. Determinístico: sementes fixas, nada que dependa de hora.
## Também exporta a paleta para assets/palette/ e uma folha de prévia.
##
## Rodar (raiz do projeto):  godot --headless --path . -s res://tools/art/gen_sprites.gd
## Ou tools/art/generate.ps1 -Verify, que também verifica determinismo, paleta e emenda.

const Pal := preload("res://scripts/art/top_racer_palette.gd")
const Background := preload("res://tools/art/desert_background.gd")
const Props := preload("res://tools/art/desert_props.gd")
const Car := preload("res://tools/art/car_art.gd")
const F40 := preload("res://tools/art/f40_art.gd")
const Pit := preload("res://tools/art/pit_art.gd")
const HudArt := preload("res://tools/art/hud_art.gd")
const RioBackground := preload("res://tools/art/rio_background.gd")
const RioProps := preload("res://tools/art/rio_props.gd")

const SPRITES: String = "res://assets/sprites/"
const PALETTE_DIR: String = "res://assets/palette/"
const PREVIEW: String = "res://assets/preview/desert_sheet.png"
const SEED_CLOUDS: int = 3301
const SEED_FAR: int = 4127
const SEED_NEAR: int = 5519
const SEED_RIO_CLOUDS: int = 2461
const SEED_RIO_FAR: int = 2462
const SEED_RIO_NEAR: int = 2463
## Tamanhos pré-desenhados de cada objeto de beira (fração do tamanho original), como os
## tamanhos prontos dos cartuchos: o jogo escolhe um e desenha em 1:1, sem reamostrar.
const SIZE_FACTORS: Array[float] = [1.0, 0.875, 0.75, 0.625, 0.5, 0.4375, 0.375, 0.3125, 0.25, 0.1875, 0.125]
## Abaixo disto (em px de altura) não vale a pena um tamanho.
const MIN_SIZE_PX: int = 4


func _init() -> void:
	var out: Dictionary[String, PixelCanvas] = sprites()
	for path: String in out:
		out[path].save_png(SPRITES + path)
	_export_palette()
	_preview(out)
	print("arte gerada: %d sprites, paleta de %d cores" % [out.size(), Pal.count()])
	quit()


## Caminho publicado (relativo a assets/sprites/) -> canvas.
static func sprites() -> Dictionary[String, PixelCanvas]:
	var out: Dictionary[String, PixelCanvas] = {}
	out["background/desert_sky.png"] = Background.sky()
	out["background/desert_clouds.png"] = Background.clouds(SEED_CLOUDS)
	out["background/desert_far.png"] = Background.far(SEED_FAR)
	out["background/desert_near.png"] = Background.near(SEED_NEAR)
	# Rio de Janeiro (pistas/05): nuvens, distância e frente em panorama
	out["background/rio_clouds.png"] = RioBackground.clouds(SEED_RIO_CLOUDS)
	out["background/rio_far.png"] = RioBackground.far(SEED_RIO_FAR)
	out["background/rio_near.png"] = RioBackground.near(SEED_RIO_NEAR)
	# Cristo aceso pelo refletor, uma cor por campanha do mês (pistas/07g; 1:1, sem tamanhos)
	for cor: String in RioBackground.CRISTO_RAMPS:
		out["background/cristo_lit_%s.png" % cor] = RioBackground.cristo_lit(RioBackground.CRISTO_RAMPS[cor])
	# Rio de Janeiro (pistas/06): objetos da orla e dos morros
	out["roadside/palm_tall.png"] = RioProps.palm_tall()
	out["roadside/palm_short.png"] = RioProps.palm_short()
	out["roadside/palm_tall_left.png"] = RioProps.palm_tall(1)
	out["roadside/palm_short_left.png"] = RioProps.palm_short(1)
	out["roadside/tall_grass.png"] = RioProps.tall_grass(4103)
	out["roadside/shrub.png"] = RioProps.shrub(4104)
	out["roadside/kiosk.png"] = RioProps.kiosk()
	out["roadside/parasol_red.png"] = RioProps.parasol(Pal.RED, Pal.RED_DARK, Pal.WHITE, Pal.GREY_LIGHT)
	out["roadside/parasol_yellow.png"] = RioProps.parasol(Pal.YELLOW, Pal.YELLOW_DARK, Pal.CYAN, Pal.SKY_HIGH)
	out["roadside/lifeguard_post.png"] = RioProps.lifeguard_post("5")
	out["roadside/newsstand.png"] = RioProps.newsstand()
	out["roadside/seawall.png"] = RioProps.seawall()
	out["roadside/street_sign.png"] = RioProps.street_sign()
	out["roadside/billboard_coco.png"] = RioProps.billboard(&"coco")
	out["roadside/billboard_radio.png"] = RioProps.billboard(&"radio")
	out["roadside/grass_patch.png"] = RioProps.grass_patch(4105)
	out["roadside/cactus.png"] = Props.saguaro(1201)
	out["roadside/cactus_small.png"] = Props.cactus_small(1202)
	out["roadside/cactus_barrel.png"] = Props.cactus_barrel()
	out["roadside/rock.png"] = Props.rock(1203, Vector2i(32, 22), 18)
	out["roadside/butte.png"] = Props.rock(1205, Vector2i(96, 64), 58)
	out["roadside/bush.png"] = Props.bush(1204)
	out["roadside/pebbles.png"] = Props.pebbles()
	out["roadside/dry_grass.png"] = Props.dry_grass()
	out["roadside/pole.png"] = Props.pole()
	out["roadside/street_lamp.png"] = Props.street_lamp()
	out["roadside/street_lamp_left.png"] = Props.street_lamp(1)
	out["roadside/sign_curve_left.png"] = Props.curve_sign(-1)
	out["roadside/sign_curve_right.png"] = Props.curve_sign(1)
	out["roadside/sign_pits.png"] = Props.pit_sign()
	out["roadside/billboard_cola.png"] = Props.billboard("NITRO", "COLA", Pal.RED, Pal.WHITE, Pal.YELLOW)
	out["roadside/billboard_casino.png"] = Props.billboard("LUCKY", "CASINO", Pal.MAGENTA, Pal.YELLOW, Pal.CYAN)
	out["roadside/billboard_motel.png"] = Props.billboard("MOTEL", "24 HORAS", Pal.CYAN, Pal.INK, Pal.WHITE)
	for frame: int in 4:
		out["effects/tumbleweed_%d.png" % frame] = Props.tumbleweed(frame)
		out["effects/snow_roller_%d.png" % frame] = Props.snow_roller(frame)
	var drop := PixelCanvas.new(1, 4)
	drop.vline(0, 0, 3, Pal.GREY_LIGHT)
	var splash := PixelCanvas.new(3, 2)
	splash.set_px(0, 0, Pal.GREY_LIGHT)
	splash.set_px(2, 0, Pal.GREY_LIGHT)
	splash.hline(0, 2, 1, Pal.WHITE)
	var flake := PixelCanvas.new(2, 2)
	flake.fill(Pal.WHITE)
	var streak := PixelCanvas.new(5, 1)
	streak.hline(0, 4, 0, Pal.WHITE)
	streak.set_px(0, 0, Pal.SNOW_SHADE)
	var sized: Dictionary[String, PixelCanvas] = {
		"particles/raindrop.png": drop, "particles/splash.png": splash, "particles/snowflake.png": flake,
		"particles/splash_sheet.png": Props.impact_sheet(Pal.GREY_LIGHT, Pal.WHITE),
		"particles/splash_near_sheet.png": Props.rain_splash_sheet(true, Pal.GREY_LIGHT, Pal.WHITE),
		"particles/splash_far_sheet.png": Props.rain_splash_sheet(false, Pal.GREY_LIGHT, Pal.WHITE),
		"particles/snow_impact_sheet.png": Props.impact_sheet(Pal.SNOW_SHADE, Pal.WHITE),
		"particles/snow_drift.png": streak,
		"particles/puff.png": Car.puff(),
		"particles/lamp_glow.png": Car.lamp_glow(),
		"particles/nitro_glow.png": Car.nitro_glow(),
		"particles/nitro_flame.png": _strip([Car.flame(0), Car.flame(1), Car.flame(2), Car.flame(3)]),
		"particles/nitro_flame_wide.png": _strip([Car.flame(0, true), Car.flame(1, true), Car.flame(2, true), Car.flame(3, true)]),
		"particles/nitro_glow_wide.png": Car.nitro_glow(true),
	}
	sized["cars/far_effects.png"] = Car.far_effects().canvas
	for id: StringName in Car.CAR_IDS:
		sized["cars/%s_rear.png" % id] = Car.model_sheet(id)
		sized["cars/%s_far.png" % id] = Car.far_sheet(id).canvas
		sized["pit/car_top_%s.png" % id] = Car.top_sheet(id)
		sized["pit/car_shadow_%s.png" % id] = Car.top_shadow(id)
	# F40 do teste do Pixel Engine (ticket carro-f40/01): o desenho gerado, levado aos estados
	var f40 := F40.rear_frames()
	sized["cars/f40_rear.png"] = F40.rear_sheet(f40)
	sized["cars/f40_far.png"] = F40.far_sheet(f40).canvas
	sized["pit/car_top_f40.png"] = F40.top_sheet()
	sized["pit/car_shadow_f40.png"] = F40.top_shadow()
	sized["pit/pit_ground.png"] = Pit.ground()
	sized["pit/fuel_gauge.png"] = Pit.gauge_under()
	sized["pit/fuel_gauge_fill.png"] = Pit.gauge_fill(false)
	sized["pit/fuel_gauge_reserve.png"] = Pit.gauge_fill(true)
	sized["pit/crew.png"] = Pit.crew_sheet()
	sized["pit/loose_tire.png"] = Pit.loose_tire()
	sized["pit/loose_tire_studs.png"] = Pit.loose_tire(true)
	sized["pit/nitro_bottle_empty.png"] = Pit.nitro_bottle(false)
	sized["pit/nitro_table.png"] = Pit.nitro_table()
	sized["pit/pit_lamp.png"] = Pit.pit_lamp()
	sized["pit/nitro_bottle.png"] = Pit.nitro_bottle()
	sized["pit/fuel_pulse.png"] = Pit.fuel_pulse()
	sized["pit/nozzle.png"] = Pit.nozzle()
	sized["pit/fuel_rig.png"] = Pit.fuel_rig()
	sized["pit/fuel_rig_level.png"] = Pit.fuel_rig_level()
	# HUD (ticket 10): em 1:1, sem tamanhos reduzidos
	sized.merge(HudArt.sprites())
	for path: String in out:
		if path.begins_with("background"):
			sized[path] = out[path]
			continue
		sized.merge(sizes_of(path, out[path]))
	return sized


## Quadros lado a lado numa folha só.
static func _strip(frames: Array[PixelCanvas]) -> PixelCanvas:
	var out := PixelCanvas.new(frames[0].width * frames.size(), frames[0].height)
	for i in frames.size():
		out.blit(frames[i], i * frames[0].width, 0)
	return out


## Os tamanhos de um sprite: "roadside/cactus.png" vira "roadside/cactus/100.png",
## "roadside/cactus/088.png"... (percentual com 3 dígitos).
static func sizes_of(path: String, canvas: PixelCanvas) -> Dictionary[String, PixelCanvas]:
	var out: Dictionary[String, PixelCanvas] = {}
	var base := path.get_basename()
	for f: float in SIZE_FACTORS:
		var w: int = roundi(canvas.width * f)
		var h: int = roundi(canvas.height * f)
		if h < MIN_SIZE_PX or w < 2:
			break
		var reduced: PixelCanvas = canvas if f == 1.0 else canvas.reduced(w, h, Pal.INK)
		# Um tamanho que saia em pedaços (ou vazio) não é publicado: o jogo usa o menor
		# tamanho inteiro que existir.
		if reduced.pieces() != canvas.pieces():
			break
		out["%s/%03d.png" % [base, roundi(f * 100.0)]] = reduced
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
		if path.begins_with("background") or not path.ends_with("/100.png"):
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

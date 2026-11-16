extends GutTest
## Pistas 02: clima "tarde" — céu do pôr do sol, chão dourado, luzes apagadas como de dia,
## sombras compridas (sol baixo).

const P := preload("res://scripts/art/top_racer_palette.gd")

var w: WeatherPreset


func before_each() -> void:
	w = load("res://resources/weather/tarde.tres")


func test_luzes_apagadas_como_de_dia() -> void:
	assert_false(w.headlights, "farol apagado")
	assert_false(w.car_lights, "lanternas apagadas")
	assert_false(w.lamp_pools, "postes sem luz no chão")
	assert_eq(w.palette_map[P.LAMP], P.GREY_LIGHT, "lâmpada do poste apagada")
	assert_eq(w.condition, TuningData.Condition.DRY)


func test_ceu_do_por_do_sol() -> void:
	var day: WeatherPreset = load("res://resources/weather/arido.tres")
	for k in [P.SKY_ZENITH, P.SKY_HIGH, P.SKY_MID, P.SKY_LOW, P.SKY_HAZE]:
		assert_ne(w.palette_map[k], day.palette_map[k], "o céu muda de cor")
	var top := P.color(w.palette_map[P.SKY_ZENITH])
	var low := P.color(w.palette_map[P.SKY_LOW])
	assert_gt(low.r, low.b, "perto do horizonte o céu é quente")
	assert_gt(top.b, top.r, "no alto ainda é azul-violeta")
	assert_lt(top.get_luminance(), low.get_luminance(), "escurece para cima")


func test_chao_dourado() -> void:
	var sand := P.color(w.palette_map[P.SAND])
	var day_sand := P.color(P.SAND)
	assert_gt(sand.r - sand.b, day_sand.r - day_sand.b, "a areia fica mais quente que de dia")


func test_sombras_compridas() -> void:
	assert_gt(w.shadow_stretch, 1.5, "sol baixo: sombra comprida")
	var day: WeatherPreset = load("res://resources/weather/arido.tres")
	assert_eq(day.shadow_stretch, 1.0)


func test_sombra_esticada_para_o_lado() -> void:
	var full := Rect2i(100, 50, 20, 40)
	var base := RoadsideRenderer.shadow_rect(full, Vector2i(20, 40), Vector2i(4, 15))
	var long := RoadsideRenderer.shadow_rect(full, Vector2i(20, 40), Vector2i(4, 15), 2.0)
	assert_almost_eq(float(long.size.x), base.size.x * 2.0, 2.0, "o dobro do comprimento")
	assert_eq(long.size.y, base.size.y, "mesma altura")
	assert_almost_eq(float(long.position.x), float(base.position.x), 1.0, "cresce para um lado só")

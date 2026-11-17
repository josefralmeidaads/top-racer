extends SceneTree
## Gera os climas em resources/weather/*.tres: para cada um, a troca de cores (índice da
## paleta -> índice da paleta, então o resultado continua só com cores da paleta), as
## cores sob os faróis, as do clarão do raio e os efeitos ligados. Não edite os .tres:
## mude aqui e rode de novo (tools/art/generate.ps1 já chama este script).
##
## Rodar:  godot --headless --path . -s res://tools/art/make_weathers.gd

const P := preload("res://scripts/art/top_racer_palette.gd")
const OUT := "res://resources/weather/"
const COND_WET := TuningData.Condition.WET
const COND_ICE := TuningData.Condition.ICE


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var day := _map({P.LAMP: P.GREY_LIGHT})
	var night := _map(NIGHT)
	var tunnel := _map(NIGHT.merged(TUNNEL, true))
	var tunnel_lit := _map(LIT.merged(TUNNEL, true))
	var tunnel_lamp := _map(LAMP_LIGHT.merged(TUNNEL, true).merged(TUNNEL_LAMP, true))
	var lit := _map(LIT)
	var rain := _map(RAIN)
	# na tempestade os postes ficam acesos (lâmpada e luz no chão), como o farol
	var storm := _map(RAIN.merged(STORM_SKY, true).merged(LAMP_ON, true))
	var storm_lit := _map(RAIN.merged(STORM_SKY, true).merged(STORM_LIT, true).merged(LAMP_ON, true))
	var storm_lamp := _map(RAIN.merged(STORM_SKY, true).merged(STORM_LIT, true).merged(STORM_LAMP, true).merged(LAMP_ON, true))
	var flash := _map(FLASH)
	var lamp := _map(LAMP_LIGHT)
	var tumble := WeatherPreset.Roller.TUMBLEWEED
	var snowball := WeatherPreset.Roller.SNOW
	var ice := _map(ICE)
	# gelo à noite (pedido do usuário, 2026-11-14): neve escura e azulada, farol, lanternas e
	# postes acesos; sob o farol e sob os postes a neve volta à cor do dia
	var ice_night := _map(NIGHT.merged(ICE_NIGHT, true))
	var ice_night_lit := _map(ICE.merged(NIGHT_SKY_ONLY, true).merged(LAMP_ON, true))
	_save("arido", "Árido", day, day, day, day, {roller = tumble, dust = true, heat_haze = true})
	# tarde (pistas/02): pôr do sol, chão dourado, luzes apagadas como de dia, sombras longas
	var dusk := _map(DUSK)
	_save("tarde", "Tarde", dusk, dusk, dusk, dusk, {roller = tumble, dust = true, shadow_stretch = 2.2})
	_save("noite", "Noite com iluminação", night, lit, night, lamp, {headlights = true, lamp_pools = true})
	_save("escuro", "Pista escura", night, lit, night, lamp, {headlights = true, lamp_pools = true})
	_save("chuva", "Chuva", rain, rain, rain, rain, {rain = true, wet_glints = true, wind_gusts = true, condition = COND_WET})
	_save("tempestade", "Tempestade", storm, storm_lit, flash, storm_lamp,
			{headlights = true, lamp_pools = true, rain = true, lightning = true, wet_glints = true, wind_gusts = true, condition = COND_WET, rain_density = 1.7})
	_save("gelo", "Gelo", ice, ice, ice, ice, {snow = true, roller = snowball, snow_drift = true, condition = COND_ICE})
	_save("gelo_noite", "Gelo à noite", ice_night, ice_night_lit, ice_night, ice_night_lit,
			{headlights = true, lamp_pools = true, snow = true, roller = snowball, snow_drift = true, condition = COND_ICE})
	# túnel (ticket mundo-vivo/08): não entra na troca de climas; a corrida põe esta luz na
	# metade cuja câmera está dentro de um túnel, seja qual for o clima lá fora
	_save("tunel", "Túnel", tunnel, tunnel_lit, tunnel, tunnel_lamp, {headlights = true, lamp_pools = true})
	quit()


## Identidade + `changes` (índice -> índice). A lâmpada do poste só acende quando o
## clima a mantém (noite); nos outros fica apagada.
func _map(changes: Dictionary) -> PackedInt32Array:
	var m := PackedInt32Array()
	for i in P.count():
		m.append(i)
	m[P.LAMP] = P.GREY_LIGHT
	# lanterna traseira apagada (vermelho claro da lente); acesa onde o clima a mantém
	m[P.TAIL_LIGHT] = P.CAR_RED_LIGHT
	for k in changes:
		m[k] = changes[k]
	return m


func _save(file: String, name: String, palette: PackedInt32Array, lit_map: PackedInt32Array,
		flash: PackedInt32Array, lamp: PackedInt32Array, effects: Dictionary) -> void:
	var w := WeatherPreset.new()
	w.car_map = _car_map(palette, CAR_SHADE.get(file, 0), CAR_LIGHTS_ON.has(file))
	w.car_lights = CAR_LIGHTS_ON.has(file)
	w.display_name = name
	w.palette_map = palette
	w.lit_map = lit_map
	w.flash_map = flash
	w.lamp_map = lamp
	for key in effects:
		w.set(key, effects[key])
	var err := ResourceSaver.save(w, OUT + file + ".tres")
	print("clima %s: %s" % [file, error_string(err)])


## Carro: quantos tons ele desce em cada clima (dentro da própria cor) e em quais climas
## as lanternas ficam acesas (o farol é o efeito `headlights` de cada clima).
const CAR_SHADE := {"noite": 1, "escuro": 1, "tempestade": 1, "tunel": 1, "gelo_noite": 1}
const CAR_LIGHTS_ON := ["noite", "escuro", "chuva", "tempestade", "tunel", "gelo_noite"]
## Rampas do carro, do mais escuro ao mais claro: cada cor desce dentro da sua.
const CAR_RAMPS: Array[Array] = [
	[P.CAR_RED_SHADOW, P.RED_DARK, P.RED, P.CAR_RED_LIGHT, P.CAR_RED_HI],
	[P.CAR_WHITE_SHADOW, P.CAR_WHITE_DARK, P.CAR_WHITE, P.CAR_WHITE_LIGHT, P.CAR_WHITE_HI],
	[P.CAR_PURPLE_SHADOW, P.CAR_PURPLE_DARK, P.CAR_PURPLE, P.CAR_PURPLE_LIGHT, P.CAR_PURPLE_HI],
	[P.CAR_BLUE_SHADOW, P.CAR_BLUE_DARK, P.CAR_BLUE, P.CAR_BLUE_LIGHT, P.CAR_BLUE_HI],
	[P.INK, P.HAZE_DARK, P.HAZE, P.GLASS_HI],
	[P.INK, P.GREY_DARK, P.GREY, P.GREY_LIGHT, P.WHITE],
	[P.INK, P.BROWN_DARK, P.BROWN, P.BROWN_LIGHT],
	[P.INK, P.GREY_DARK, P.TREAD_LINE],
]


## Mapa do carro: as cores do clima (o que sai dos pneus, areia, grama, neve, fica com a
## cor do clima), cada rampa do carro descendo `shade` tons dentro da própria cor, a placa
## legível e as lanternas acesas ou não.
func _car_map(weather: PackedInt32Array, shade: int, lights_on: bool) -> PackedInt32Array:
	var m := weather.duplicate()
	m[P.BONE] = P.BONE
	for ramp in CAR_RAMPS:
		for k in ramp.size():
			m[ramp[k]] = ramp[maxi(0, k - shade)]
	m[P.TAIL_LIGHT] = P.TAIL_LIGHT if lights_on else P.CAR_RED_LIGHT
	return m


## Tarde: céu do pôr do sol (violeta no alto → rosa → laranja → pêssego no horizonte),
## nuvens acesas por baixo, serras e cidade ao longe arroxeadas, rochas e areia douradas
## (a luz rasante esquenta tudo um tom), sombras puxando para o violeta, cactos mais
## quentes, faixas e brancos tingidos de pêssego; janelas refletem o sol.
const DUSK := {
	P.SKY_ZENITH: P.SUNSET_TOP, P.SKY_HIGH: P.SUNSET_VIOLET, P.SKY_MID: P.SUNSET_ROSE,
	P.SKY_LOW: P.SUNSET_ORANGE, P.SKY_HAZE: P.SUNSET_GLOW,
	P.CLOUD_SHADE: P.SUNSET_ROSE, P.CLOUD: P.SUNSET_GLOW, P.SUN: P.WHITE,
	P.HAZE_DARK: P.SUNSET_VIOLET, P.HAZE: P.SUNSET_HAZE, P.HAZE_LIGHT: P.SUNSET_HAZE_LIGHT,
	P.MESA_SHADOW: P.SUNSET_VIOLET, P.MESA_DARK: P.MESA_SHADOW, P.MESA: P.MESA_DARK,
	P.SAND_LIGHT: P.SUNSET_GLOW, P.SAND: P.MESA_LIGHT, P.SAND_DARK: P.SUNSET_SAND, P.SAND_SHADOW: P.SUNSET_HAZE,
	P.ASPHALT_LIGHT: P.ASPHALT, P.ASPHALT: P.ASPHALT_DARK,
	P.GREEN_HI: P.OLIVE_LIGHT, P.GREEN_LIGHT: P.GREEN, P.GREEN: P.GREEN_DARK,
	P.BROWN_LIGHT: P.BROWN, P.BROWN: P.BROWN_DARK,
	P.BONE: P.SUNSET_GLOW, P.WHITE: P.SUN, P.GREY_LIGHT: P.SUNSET_HAZE_LIGHT,
	P.WINDOW_WARM: P.SUNSET_GLOW, P.WINDOW_ORANGE: P.SUNSET_ORANGE,
	P.GRANITE_HI: P.SUNSET_GLOW, P.GRANITE_SHADOW: P.SUNSET_VIOLET,
}

const NIGHT := {
	P.SKY_ZENITH: P.NIGHT_SKY_TOP, P.SKY_HIGH: P.NIGHT_SKY_TOP, P.SKY_MID: P.NIGHT_SKY,
	P.SKY_LOW: P.NIGHT_SKY, P.SKY_HAZE: P.NIGHT_HAZE,
	P.CLOUD_SHADE: P.NIGHT_SKY, P.CLOUD: P.NIGHT_HAZE, P.SUN: P.CLOUD_SHADE,
	P.HAZE_DARK: P.NIGHT_SKY_TOP, P.HAZE: P.NIGHT_SILHOUETTE, P.HAZE_LIGHT: P.NIGHT_HAZE,
	P.MESA_SHADOW: P.NIGHT_ROAD_DARK, P.MESA_DARK: P.NIGHT_SILHOUETTE, P.MESA: P.NIGHT_GROUND_DARK,
	P.MESA_LIGHT: P.NIGHT_GROUND,
	P.SAND_SHADOW: P.NIGHT_ROAD_DARK, P.SAND_DARK: P.NIGHT_GROUND_DARK, P.SAND: P.NIGHT_GROUND,
	P.SAND_LIGHT: P.NIGHT_GROUND,
	P.ASPHALT_DARK: P.NIGHT_ROAD_DARK, P.ASPHALT: P.NIGHT_ROAD_DARK, P.ASPHALT_LIGHT: P.NIGHT_ROAD,
	P.RED_DARK: P.NIGHT_ROAD_DARK, P.RED: P.RED_DARK, P.BONE: P.GREY,
	P.GREEN_DARK: P.NIGHT_ROAD_DARK, P.GREEN: P.NIGHT_GREEN, P.GREEN_LIGHT: P.NIGHT_GREEN,
	P.GREEN_HI: P.GREEN_DARK,
	P.BROWN_DARK: P.NIGHT_ROAD_DARK, P.BROWN: P.BROWN_DARK, P.BROWN_LIGHT: P.BROWN_DARK,
	P.GREY_DARK: P.NIGHT_ROAD_DARK, P.GREY: P.GREY_DARK, P.GREY_LIGHT: P.GREY,
	P.OLIVE: P.NIGHT_GREEN, P.OLIVE_LIGHT: P.NIGHT_GREEN,
	P.LAMP: P.LAMP, P.WINDOW_WARM: P.LAMP, P.WINDOW_ORANGE: P.ORANGE,
	P.CAR_RED_LIGHT: P.RED, P.TAIL_LIGHT: P.TAIL_LIGHT,
	P.GRANITE_HI: P.GREY_DARK, P.GRANITE_LIGHT: P.NIGHT_SILHOUETTE, P.GRANITE: P.NIGHT_SILHOUETTE,
	P.GRANITE_DARK: P.NIGHT_ROAD_DARK, P.GRANITE_SHADOW: P.NIGHT_ROAD_DARK,
}

## Sob os faróis: as cores do dia, um tom mais escuras no chão (o resto do quadro é noite).
const LIT := {
	P.SKY_ZENITH: P.NIGHT_SKY_TOP, P.SKY_HIGH: P.NIGHT_SKY_TOP, P.SKY_MID: P.NIGHT_SKY,
	P.SKY_LOW: P.NIGHT_SKY, P.SKY_HAZE: P.NIGHT_HAZE,
	P.SAND_LIGHT: P.SAND, P.SAND: P.SAND_DARK, P.SAND_DARK: P.SAND_SHADOW,
	P.MESA_LIGHT: P.MESA, P.MESA: P.MESA_DARK,
	P.ASPHALT_LIGHT: P.ASPHALT, P.ASPHALT: P.ASPHALT_DARK,
	P.LAMP: P.LAMP, P.WINDOW_WARM: P.LAMP, P.WINDOW_ORANGE: P.ORANGE,
	P.HAZE_DARK: P.NIGHT_SKY_TOP, P.HAZE: P.NIGHT_SILHOUETTE, P.HAZE_LIGHT: P.NIGHT_HAZE,
	P.CLOUD_SHADE: P.NIGHT_SKY, P.CLOUD: P.NIGHT_HAZE, P.SUN: P.CLOUD_SHADE,
	P.TAIL_LIGHT: P.TAIL_LIGHT,
}

## Sob a luz de um poste à noite: tons quentes e baixos (nem noite, nem dia).
const LAMP_LIGHT := {
	P.SKY_ZENITH: P.NIGHT_SKY_TOP, P.SKY_HIGH: P.NIGHT_SKY_TOP, P.SKY_MID: P.NIGHT_SKY,
	P.SKY_LOW: P.NIGHT_SKY, P.SKY_HAZE: P.NIGHT_HAZE,
	P.CLOUD_SHADE: P.NIGHT_SKY, P.CLOUD: P.NIGHT_HAZE, P.SUN: P.CLOUD_SHADE,
	P.HAZE_DARK: P.NIGHT_SKY_TOP, P.HAZE: P.NIGHT_SILHOUETTE, P.HAZE_LIGHT: P.NIGHT_HAZE,
	P.WINDOW_WARM: P.LAMP, P.WINDOW_ORANGE: P.ORANGE, P.LAMP: P.LAMP,
	P.SAND_LIGHT: P.SAND_DARK, P.SAND: P.SAND_DARK, P.SAND_DARK: P.SAND_SHADOW, P.SAND_SHADOW: P.BROWN_DARK,
	P.MESA_LIGHT: P.MESA_DARK, P.MESA: P.MESA_DARK, P.MESA_DARK: P.MESA_SHADOW,
	P.ASPHALT_LIGHT: P.ASPHALT, P.ASPHALT: P.ASPHALT_DARK, P.ASPHALT_DARK: P.NIGHT_ROAD,
	P.GREEN_HI: P.GREEN, P.GREEN_LIGHT: P.GREEN, P.GREEN: P.GREEN_DARK,
	P.BONE: P.GREY_LIGHT, P.WHITE: P.BONE, P.TAIL_LIGHT: P.TAIL_LIGHT,
}

const RAIN := {
	P.SKY_ZENITH: P.STORM_DARK, P.SKY_HIGH: P.STORM, P.SKY_MID: P.STORM, P.SKY_LOW: P.STORM_LIGHT,
	P.SKY_HAZE: P.STORM_LIGHT, P.CLOUD_SHADE: P.STORM, P.CLOUD: P.STORM_LIGHT, P.SUN: P.STORM_LIGHT,
	P.HAZE_DARK: P.STORM_DARK, P.HAZE: P.STORM, P.HAZE_LIGHT: P.STORM_LIGHT,
	P.MESA_LIGHT: P.MESA, P.MESA: P.MESA_DARK, P.MESA_DARK: P.MESA_SHADOW,
	P.SAND_LIGHT: P.WET_SAND, P.SAND: P.WET_SAND, P.SAND_DARK: P.WET_SAND_DARK, P.SAND_SHADOW: P.BROWN_DARK,
	P.ASPHALT_LIGHT: P.WET_ROAD_SHEEN, P.ASPHALT: P.WET_ROAD, P.ASPHALT_DARK: P.WET_ROAD,
	P.GREEN_HI: P.GREEN_LIGHT, P.GREEN_LIGHT: P.GREEN, P.GREEN: P.GREEN_DARK,
	P.BONE: P.GREY_LIGHT, P.WINDOW_WARM: P.STORM_LIGHT, P.WINDOW_ORANGE: P.STORM_LIGHT,
	P.TAIL_LIGHT: P.TAIL_LIGHT,
	P.GRANITE_HI: P.GRANITE_LIGHT, P.GRANITE_LIGHT: P.GRANITE, P.GRANITE: P.GRANITE_DARK,
	P.GRANITE_DARK: P.GRANITE_SHADOW,
}

## Tempestade: céu mais fechado que na chuva.
const STORM_SKY := {
	P.SKY_ZENITH: P.STORM_DARK, P.SKY_HIGH: P.STORM_DARK, P.SKY_MID: P.STORM_DARK, P.SKY_LOW: P.STORM,
	P.SKY_HAZE: P.STORM, P.CLOUD: P.STORM, P.CLOUD_SHADE: P.STORM_DARK, P.HAZE_LIGHT: P.STORM,
	P.WINDOW_WARM: P.STORM, P.WINDOW_ORANGE: P.STORM,
}

## Sob a luz de um poste na tempestade: o chão molhado fica quente e claro (a areia
## volta à cor seca), para o círculo de luz aparecer na chuva.
const STORM_LAMP := {
	P.SAND_LIGHT: P.SAND_LIGHT, P.SAND: P.SAND, P.SAND_DARK: P.SAND_DARK, P.SAND_SHADOW: P.SAND_SHADOW,
	P.ASPHALT_LIGHT: P.GREY_LIGHT, P.ASPHALT: P.STORM_LIGHT, P.ASPHALT_DARK: P.WET_ROAD_SHEEN,
}

## Lâmpada do poste acesa (nos climas em que ela não vem acesa pelo mapa).
## Lâmpadas acesas e, onde os postes acendem (tempestade, gelo à noite), as janelas da cidade
## também (pedido do usuário: os prédios do Rio iluminados na tempestade).
const LAMP_ON := {
	P.LAMP: P.LAMP, P.WINDOW_WARM: P.LAMP, P.WINDOW_ORANGE: P.ORANGE,
}

## Túnel (pistas/08): dentro, a noite (o farol, as luminárias do teto e o nitro iluminam). As
## paredes e o teto desenhados escondem o céu; pela saída o lado de fora fica com a luz do
## clima da pista (a janela do shader, RoadView.set_weather), então este céu quase não aparece.
const TUNNEL := {
	P.SKY_ZENITH: P.INK, P.SKY_HIGH: P.INK, P.SKY_MID: P.INK, P.SKY_LOW: P.NIGHT_SKY_TOP,
	P.SKY_HAZE: P.NIGHT_SKY_TOP, P.CLOUD_SHADE: P.INK, P.CLOUD: P.INK, P.SUN: P.INK,
	P.HAZE_DARK: P.INK, P.HAZE: P.NIGHT_SKY_TOP, P.HAZE_LIGHT: P.NIGHT_SKY_TOP,
	P.WINDOW_WARM: P.NIGHT_SILHOUETTE, P.WINDOW_ORANGE: P.NIGHT_SILHOUETTE,
}

## Sob uma luminária do teto do túnel (pistas/08): os tons escuros do fundo sobem para cinzas
## neutros (sem o marrom, que em bloco parecia uma caixa), para o feixe em névoa aparecer da lente
## ao chão. Só na luz do túnel: os postes não mudam.
## O asfalto e os cinzas sob a luminária ficam mais claros que sob o farol (a luz dela aparece
## por cima do farol, pedido de 2026-11-17), subindo até o creme quente da lâmpada.
const TUNNEL_LAMP := {
	P.INK: P.NIGHT_ROAD, P.NIGHT_ROAD_DARK: P.GREY_DARK, P.NIGHT_ROAD: P.GREY_DARK,
	P.ASPHALT_DARK: P.ASPHALT, P.ASPHALT: P.ASPHALT_LIGHT, P.ASPHALT_LIGHT: P.GREY_LIGHT,
	P.GREY_DARK: P.GREY, P.GREY: P.GREY_LIGHT, P.GREY_LIGHT: P.BONE,
}

## Sob os faróis na tempestade: o chão molhado volta um tom para o dia (o asfalto brilha).
const STORM_LIT := {
	P.ASPHALT_LIGHT: P.STORM_LIGHT, P.ASPHALT: P.WET_ROAD_SHEEN, P.ASPHALT_DARK: P.ASPHALT_DARK,
	P.SAND_LIGHT: P.SAND_DARK, P.SAND: P.SAND_SHADOW, P.SAND_DARK: P.WET_SAND, P.SAND_SHADOW: P.WET_SAND_DARK,
	P.MESA_LIGHT: P.MESA_LIGHT, P.MESA: P.MESA, P.MESA_DARK: P.MESA_DARK,
	P.GREEN_HI: P.GREEN_HI, P.GREEN_LIGHT: P.GREEN_LIGHT, P.GREEN: P.GREEN, P.BONE: P.BONE,
}

## Clarão do raio: céu branco-azulado, o chão volta às cores do dia por um instante.
const FLASH := {
	P.SKY_ZENITH: P.FLASH, P.SKY_HIGH: P.FLASH, P.SKY_MID: P.FLASH, P.SKY_LOW: P.FLASH, P.SKY_HAZE: P.WHITE,
	P.CLOUD_SHADE: P.STORM_LIGHT, P.CLOUD: P.WHITE, P.SUN: P.FLASH,
	P.HAZE_DARK: P.STORM, P.HAZE: P.STORM_LIGHT, P.HAZE_LIGHT: P.FLASH,
	P.WINDOW_WARM: P.FLASH, P.WINDOW_ORANGE: P.FLASH,
	P.SAND_LIGHT: P.SAND_LIGHT, P.SAND: P.SAND, P.ASPHALT_LIGHT: P.GREY, P.ASPHALT: P.ASPHALT_LIGHT,
}

const ICE := {
	P.SKY_ZENITH: P.SKY_HIGH, P.SKY_HIGH: P.SKY_MID, P.SKY_MID: P.SKY_LOW, P.SKY_LOW: P.SKY_HAZE,
	P.SKY_HAZE: P.SNOW_SHADE, P.SUN: P.WHITE,
	P.HAZE: P.HAZE_LIGHT, P.HAZE_LIGHT: P.SNOW_SHADE,
	P.WINDOW_WARM: P.SNOW_SHADE, P.WINDOW_ORANGE: P.SNOW_SHADE,
	P.MESA_LIGHT: P.SNOW, P.MESA: P.SNOW_SHADE, P.MESA_DARK: P.HAZE, P.MESA_SHADOW: P.HAZE_DARK,
	P.SAND_LIGHT: P.SNOW, P.SAND: P.SNOW, P.SAND_DARK: P.SNOW_SHADE, P.SAND_SHADOW: P.ICE_ROAD,
	P.ASPHALT_LIGHT: P.ICE_ROAD_LIGHT, P.ASPHALT: P.ICE_ROAD, P.ASPHALT_DARK: P.ICE_ROAD,
	P.GREEN_HI: P.SNOW, P.GREEN_LIGHT: P.FROST_GREEN, P.GREEN: P.FROST_GREEN, P.OLIVE: P.FROST_GREEN,
	P.OLIVE_LIGHT: P.SNOW_SHADE, P.BONE: P.WHITE,
}

## Gelo à noite: neve e gelo escuros (azulados), por cima da noite.
const ICE_NIGHT := {
	P.MESA_LIGHT: P.SNOW_SHADE, P.MESA: P.HAZE, P.MESA_DARK: P.NIGHT_SILHOUETTE, P.MESA_SHADOW: P.NIGHT_SKY_TOP,
	P.SAND_LIGHT: P.SNOW_SHADE, P.SAND: P.HAZE, P.SAND_DARK: P.HAZE_DARK, P.SAND_SHADOW: P.NIGHT_ROAD_DARK,
	P.ASPHALT_LIGHT: P.ICE_ROAD, P.ASPHALT: P.NIGHT_ROAD, P.ASPHALT_DARK: P.NIGHT_ROAD_DARK,
	P.GREEN_HI: P.SNOW_SHADE, P.GREEN_LIGHT: P.NIGHT_GREEN, P.GREEN: P.NIGHT_GREEN, P.OLIVE: P.NIGHT_GREEN,
	P.OLIVE_LIGHT: P.HAZE, P.BONE: P.GREY_LIGHT,
}

## Só o céu da noite (para a luz do farol/poste sobre a neve, que volta à cor do dia).
const NIGHT_SKY_ONLY := {
	P.SKY_ZENITH: P.NIGHT_SKY_TOP, P.SKY_HIGH: P.NIGHT_SKY_TOP, P.SKY_MID: P.NIGHT_SKY,
	P.SKY_LOW: P.NIGHT_SKY, P.SKY_HAZE: P.NIGHT_HAZE,
	P.CLOUD_SHADE: P.NIGHT_SKY, P.CLOUD: P.NIGHT_HAZE, P.SUN: P.CLOUD_SHADE,
	P.HAZE_DARK: P.NIGHT_SKY_TOP, P.HAZE: P.NIGHT_SILHOUETTE, P.HAZE_LIGHT: P.NIGHT_HAZE,
	P.WINDOW_WARM: P.LAMP, P.WINDOW_ORANGE: P.ORANGE, P.TAIL_LIGHT: P.TAIL_LIGHT,
}

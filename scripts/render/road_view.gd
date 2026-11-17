class_name RoadView
extends Node2D
## Uma metade da tela (ADR-0005): fundo em camadas de parallax, pista pseudo-3D e
## objetos de beira, vistos pela `camera`. Quem é dono da cena move a câmera; esta
## cena só desenha.

@export var settings: RoadViewSettings
@export var road_theme: RoadTheme
## Folhas de impacto (4 quadros lado a lado) da gota de chuva e do floco de neve.
@export var rain_impact_sheet: Texture2D
@export var snow_impact_sheet: Texture2D
## Respingos de chuva (pistas/03): 6 quadros no tamanho deles — perto (metade de baixo) e
## longe (perto do horizonte). A neve continua com a folha de 4 quadros.
@export var rain_near_sheet: Texture2D = preload("res://assets/sprites/particles/splash_near_sheet.png")
@export var rain_far_sheet: Texture2D = preload("res://assets/sprites/particles/splash_far_sheet.png")
const SPLASH_FRAMES := 6
const SNOW_IMPACT_FRAMES := 4
## O pelotão levanta spray de água acima disto (km/h); forte acima de SPRAY_HEAVY_KMH.
const SPRAY_MIN_KMH := 30.0
const SPRAY_HEAVY_KMH := 120.0
const SPRAY_FPS := 12.0
## Luz dos postes: quantas cabem no shader e o tamanho do círculo de luz no chão (metros).
const MAX_POOLS := 32
## Centro da lâmpada no sprite do poste de luz (texels; ver desert_props.street_lamp).
const LAMP_HEAD_TEXEL := Vector2(6.0, 7.0)
## Halo da lâmpada acesa (pedido do usuário: o poste tem de parecer aceso à noite): raio em
## fração do raio da luz no chão, com mínimo e máximo em px.
const LAMP_GLOW_RATIO := 0.2
const LAMP_GLOW_MIN_PX := 1.5
const LAMP_GLOW_MAX_PX := 4.0
## Só tem halo o poste desenhado com pelo menos esta altura na tela (a luminária já se vê);
## ao longe, sem halo: senão viram "luzes no horizonte" subindo com o poste.
const LAMP_GLOW_MIN_SPRITE_PX := 28
@export var lamp_pool_m := Vector2(4.5, 4.0)
## Linhas do pé do poste que a pista da frente pode cobrir sem apagar a luz.
@export var lamp_hidden_px: int = 3
## Faróis do carro: meia largura do facho na frente do carro e no alcance (px), altura
## da ponta arredondada e quanto a ponta vira com o carro virado ao máximo.
@export var headlight_half_width_px := Vector2(20.0, 50.0)
@export var headlight_cap_px: float = 9.0
@export var headlight_turn_px: float = 34.0
## Luzes do pelotão (as mesmas do carro do jogador, no tamanho da distância): alcance do
## farol, ritmo da chama e altura do reflexo do nitro (como PlayerCarView).
const MAX_CAR_BEAMS := 8
const PACK_FX := preload("res://resources/cars/far_effects.tres")
@export var pack_headlight_reach_m: float = 20.0
@export var pack_flame_fps: float = 20.0
@export var pack_nitro_glow_y: float = 1.0
## Recorta o pelotão pelos objetos de beira mais perto (desligar só para comparar em prévias).
@export var pack_occlusion: bool = true
## Quantas palhas secas ficam rolando ao mesmo tempo (se o tema tiver palha).
@export var tumbleweed_count: int = 3
## Onde elas nascem à frente da câmera (metros) e quão rápido cruzam a pista
## (meias larguras de pista por segundo).
@export var tumbleweed_ahead_m := Vector2(20.0, 140.0)
@export var tumbleweed_speed := Vector2(0.8, 1.8)

var track: TrackData
var camera := RoadCamera.new()

var _projection: RoadProjection
var _strips: Array[RoadStrip] = []
var _layers: Array[Parallax2D] = []
var _tumbleweeds: Array[Tumbleweed] = []
var _weather: WeatherPreset
## Clima da pista lá fora (pistas/08): dentro do túnel `_weather` é a luz do túnel, e a saída
## mostra o lado de fora com estas cores.
var _outside_weather: WeatherPreset
## Quadros do rolador do clima atual (palha ou tufo de neve); vazio = nada rola.
var _roller_frames: Array[SpriteSizes] = []
## Luz dos postes deste quadro, por lâmpada visível: luminária (x, y) e círculo no chão
## (x, y, raio x, raio y).
var _lamp_heads := PackedVector4Array()
## Caixa na tela de cada luz (x0, y0, x1, y1): a luminária do túnel com a lente desenhada; zero no
## poste e na luminária ao longe. O halo contorna a caixa e o feixe nasce embaixo dela.
var _lamp_lens := PackedVector4Array()
var _pools := PackedVector4Array()
var _time_s: float = 0.0
var _view_size := Vector2i(256, 112)
var _horizon_y: float = 30.0
var _rng := RandomNumberGenerator.new()
var _horizon_scroll_px: float = 0.0
## Giro acumulado das curvas, para as camadas em panorama (Panorama.turns).
var _turns := PackedFloat32Array()
## Fração do passo do simulador já passada (RaceSimulator.render_alpha): os carros do pelotão
## são desenhados entre o passo anterior e o atual, lisos em qualquer monitor.
var render_alpha: float = 1.0
## Cristo aceso à noite (pistas/07g): desenhado depois da troca de paleta (cores finais, como o
## carro), alinhado com o marco da camada em panorama; textura pela cor do mês.
var _landmark_light: Sprite2D
var _landmark_layer := -1
var _month: int = 0
var _drift_s: float = 0.0
var _last_z: float = 0.0
var _rain_amounts := Vector3i.ZERO
var _rain_impact_mat := CanvasItemMaterial.new()
var _snow_impact_mat := CanvasItemMaterial.new()
## Carros na pista (o pelotão), a folha de cada um e o desta metade (não é desenhado aqui:
## é o carro grande da CarLayer). Cada quadro: (distância à frente da câmera, índice).
var _cars: Array[CarState] = []
var _car_sheets: Array[CarSheet] = []
var _own_car: int = -1
var _car_queue: Array[Vector2] = []
## Luzes do pelotão neste quadro: (halos fortes, halos fracos, chamas) e os fachos
## (distância, ponta, tamanhos) para o shader.
var _pack_lights := Vector3i.ZERO
var _beams: Array[Array] = []
var _beam_ends := PackedVector4Array()
var _beam_sizes := PackedVector4Array()
## Metros que a câmera andou neste quadro, e a velocidade dela (média suave).
var _moved_m: float = 0.0
var _camera_speed_ms: float = 50.0

@onready var _backdrop: Node2D = %Backdrop
@onready var _road: RoadRenderer = %Road
@onready var _tunnel: TunnelRenderer = %Tunnel
@onready var _roadside: RoadsideRenderer = %Roadside
@onready var _dust: CPUParticles2D = %Dust
@onready var _heat: ColorRect = %HeatHaze
@onready var _rain: CPUParticles2D = %Rain
@onready var _splash: CPUParticles2D = %Splash
@onready var _snow: CPUParticles2D = %Snow
@onready var _splash_far: CPUParticles2D = %SplashFar
@onready var _drift: CPUParticles2D = %Drift
@onready var _lightning: Lightning = %Lightning
@onready var _weather_rect: ColorRect = %Weather
@onready var _car_layer: Node2D = %CarLayer
@onready var _opponents: RoadsideRenderer = %Opponents


## Palha seca rolando: posição na frente da câmera (metros), lateral (meias larguras de
## pista), velocidade lateral e fase da rotação/quique.
class Tumbleweed:
	var ahead_m: float
	var x: float
	var speed: float
	var phase: float


## Liga a pista; `view_size` é a área útil desta metade (ex.: 256×112).
## `effects_seed` muda onde a palha seca aparece (cada metade da tela tem a sua).
## Quadro do spray de água de um carro do pelotão (−1 = nenhum): só com a pista molhada e
## acima de SPRAY_MIN_KMH; 0–1 fraco, 2–3 forte (acima de SPRAY_HEAVY_KMH); `phase` anima.
static func spray_frame(wet: bool, speed_kmh: float, phase: int) -> int:
	if not wet or speed_kmh < SPRAY_MIN_KMH:
		return -1
	return (2 if speed_kmh >= SPRAY_HEAVY_KMH else 0) + posmod(phase, 2)


func setup(track_data: TrackData, view_size: Vector2i, effects_seed: int = 1) -> void:
	track = track_data
	_turns = Panorama.turns(track)
	_projection = RoadProjection.new(settings, view_size)
	var horizon_y := roundf(_projection.horizon_y())
	_road.setup(track, settings, road_theme, view_size, horizon_y)
	_tunnel.setup(track, settings, road_theme, view_size, _projection, camera)
	_roadside.shadow_color = road_theme.shadow_color
	_roadside.shadow_soft_color = road_theme.shadow_soft_color
	_roadside.road = _road
	_build_backdrop(horizon_y)
	_setup_effects(view_size, horizon_y, effects_seed)
	_last_z = camera.z_m


func _process(delta: float) -> void:
	if track == null:
		return
	_scroll_backdrop(delta)
	var count := _projection.build_strips(track, camera, _strips)
	_road.show_strips(_strips, count)
	_tunnel.show_strips(_strips, count, fposmod(camera.z_m, track.length_m()))
	_update_exit_window()
	_update_landmark_light()
	_move_tumbleweeds(delta)
	_place_objects(count)
	_place_cars(count)
	_time_s += delta
	if _weather != null and _weather.wind_gusts:
		# rajadas: o ângulo da chuva oscila (duas ondas), parecendo redemoinhos de vento
		var gust := sin(_time_s * 0.7) * 0.28 + sin(_time_s * 2.3) * 0.1
		_rain.direction = Vector2(-0.3 + gust, 1.0)
	if _weather != null and _weather.lamp_pools:
		(_weather_rect.material as ShaderMaterial).set_shader_parameter("pool_count", _pools.size())
		(_weather_rect.material as ShaderMaterial).set_shader_parameter("pools", _pools)
		(_weather_rect.material as ShaderMaterial).set_shader_parameter("lamp_heads", _lamp_heads)
		(_weather_rect.material as ShaderMaterial).set_shader_parameter("lamp_lens", _lamp_lens)


## Uma Parallax2D por camada do tema, criadas uma vez (o tema decide quantas são).
func _build_backdrop(horizon_y: float) -> void:
	for layer in _layers:
		layer.queue_free()
	_layers.clear()
	for data in road_theme.backdrops:
		var layer := Parallax2D.new()  # godot-ok: camadas vêm do tema (dados), criadas uma vez no setup
		layer.ignore_camera_scroll = true
		layer.repeat_size = Vector2(data.texture.get_width(), 0.0)
		layer.repeat_times = 2
		var sprite := Sprite2D.new()  # godot-ok: idem, uma por camada
		sprite.texture = data.texture
		sprite.centered = false
		sprite.position = Vector2(0.0, horizon_y - data.lift_px - data.texture.get_height())
		layer.add_child(sprite)
		if not data.cableways.is_empty():
			var cars := CablewayView.new()  # godot-ok: só nas camadas com cabo, criada uma vez no setup
			cars.routes = data.cableways
			sprite.add_child(cars)
		_backdrop.add_child(layer)
		_layers.append(layer)
	_build_landmark_light()


## O desenho aceso do marco da pista (se o tema tem), logo depois do nó da troca de paleta.
func _build_landmark_light() -> void:
	if _landmark_light != null:
		_landmark_light.queue_free()
		_landmark_light = null
	_landmark_layer = -1
	if road_theme.landmark_lights.is_empty():
		return
	for i in road_theme.backdrops.size():
		if road_theme.backdrops[i].landmark_rows.has(road_theme.landmark_light_key):
			_landmark_layer = i
	if _landmark_layer < 0:
		return
	_landmark_light = Sprite2D.new()  # godot-ok: um por metade, criado no setup a partir do tema
	_landmark_light.centered = false
	add_child(_landmark_light)
	move_child(_landmark_light, _weather_rect.get_index() + 1)
	set_month(_month)


## Mês do refletor (MonthLights): 1–12 escolhido; 0 = o do computador.
func set_month(month: int) -> void:
	_month = month
	if _landmark_light != null:
		var key := StringName(MonthLights.color_name(MonthLights.resolve(month, MonthLights.today_month())))
		_landmark_light.texture = road_theme.landmark_lights.get(key)
	_update_landmark_light()


## O Cristo acende onde a luz dos postes acende (noite, escuro, tempestade): pelo clima de
## fora, também visto de dentro de um túnel, pela saída (pedido do usuário, 2026-11-17).
func landmark_light_visible() -> bool:
	return _landmark_light != null and _landmark_light.visible


## Onde o Cristo aceso está desenhado na tela (vazio se apagado).
func landmark_light_rect() -> Rect2:
	if not landmark_light_visible() or _landmark_light.texture == null:
		return Rect2()
	var size := _landmark_light.region_rect.size if _landmark_light.region_enabled else _landmark_light.texture.get_size()
	return Rect2(_landmark_light.position, size)


func _update_landmark_light() -> void:
	if _landmark_light == null:
		return
	var on := _outside_weather != null and _outside_weather.lamp_pools and _landmark_light.texture != null
	_landmark_light.visible = on
	_landmark_light.region_enabled = false
	if not on or _landmark_layer >= _layers.size():
		return
	var data := road_theme.backdrops[_landmark_layer]
	var w := data.texture.get_width()
	var key := road_theme.landmark_light_key
	var x := posmod(roundi(data.landmarks[key] + _layers[_landmark_layer].scroll_offset.x), w)
	if x > _view_size.x + 32:
		x -= w
	var sprite_top: float = (_layers[_landmark_layer].get_child(0) as Sprite2D).position.y
	_landmark_light.position = Vector2(x - road_theme.landmark_light_anchor.x,
		sprite_top + data.landmark_rows[key] - road_theme.landmark_light_anchor.y)
	if _tunnel == null:
		return
	if track.is_tunnel_at(camera.z_m):
		# de dentro do túnel: só a parte que aparece pela saída (o resto é parede e teto)
		var rect := Rect2i(Vector2i(_landmark_light.position.round()), Vector2i(_landmark_light.texture.get_size()))
		var shown := rect.intersection(_tunnel.nearest_window())
		if not shown.has_area():
			_landmark_light.visible = false
		elif shown != rect:
			_landmark_light.region_enabled = true
			_landmark_light.region_rect = Rect2(shown.position - rect.position, shown.size)
			_landmark_light.position = shown.position
	elif _tunnel.covers(Vector2(x, sprite_top + data.landmark_rows[key])):
		# atrás da encosta de um túnel, o Cristo aceso (desenhado por cima de tudo) some
		_landmark_light.visible = false


## O fundo desliza para o lado de fora da curva, proporcional ao quanto a câmera andou;
## camadas com vento ainda deslizam sozinhas.
func _scroll_backdrop(delta: float) -> void:
	_moved_m = camera.z_m - _last_z
	_last_z = camera.z_m
	if delta > 0.0 and _moved_m > 0.0:
		_camera_speed_ms = lerpf(_camera_speed_ms, _moved_m / delta, 0.2)
	_drift_s += delta
	var curve := track.segments[track.segment_index_at(camera.z_m)].curve
	_horizon_scroll_px -= curve * _moved_m * settings.sky_scroll_px_per_m
	for i in _layers.size():
		var data := road_theme.backdrops[i]
		if data.panorama:
			_layers[i].scroll_offset.x = Panorama.scroll_px(_turns, track, camera.z_m, data.texture.get_width())
		else:
			_layers[i].scroll_offset.x = roundf(_horizon_scroll_px * data.scroll_factor - _drift_s * data.drift_px_s)


## Objetos de beira e palha seca, de longe para perto (os de perto ficam por cima),
## cortados pela pista da frente nos morros.
func _place_objects(count: int) -> void:
	_roadside.clear()
	_pools.clear()
	_lamp_heads.clear()
	_lamp_lens.clear()
	var cam_z := fposmod(camera.z_m, track.length_m())
	for k in range(count - 1, -1, -1):
		var strip := _strips[k]
		for obj in track.segments[strip.index].objects:
			_place_object(obj, strip, strip.near_z_m - cam_z)
		for t in _tumbleweeds:
			if t.ahead_m >= strip.near_z_m - cam_z and t.ahead_m < strip.far_z_m - cam_z:
				_place_tumbleweed(t, strip, cam_z)
	_roadside.commit()
	if _weather != null and _weather.lamp_pools:
		# luminárias do teto dos túneis (pistas/08), as mais perto primeiro, depois dos postes: a
		# lista cheia não tira a luminária de perto
		for light: Array in _tunnel.lamp_lights():
			if _pools.size() == MAX_POOLS:
				break
			_lamp_heads.append(light[0])
			_pools.append(light[1])
			_lamp_lens.append(light[2])


func _place_object(obj: RoadsideObject, strip: RoadStrip, depth_m: float) -> void:
	var art := obj.kind
	var left := obj.offset < 0.0 and road_theme.left_variants.has(obj.kind)
	if left:
		art = road_theme.left_variants[obj.kind]
	var sizes: SpriteSizes = road_theme.object_sizes.get(art)
	if sizes == null:
		return
	var height_m: float = road_theme.object_heights_m.get(art, 1.0)
	var pick := sizes.pick(strip.near_scale * height_m)
	if pick.x < 0:
		return
	var x := strip.near.x + obj.offset * strip.near.z
	var texture := sizes.textures[pick.x]
	if not _roadside.add(texture, pick.y, x, strip.near.y, strip.clip_y, true, depth_m):
		return
	# o que o morro deixou à mostra, antes do recorte pelo vão de um túnel
	var shown := _roadside.last_drawn_rect()
	if not _clip_to_tunnel(_roadside, depth_m):
		return
	if obj.kind == RoadsideObject.STREET_LAMP:
		# Acende o poste que aparece quase inteiro (o facho sai da luminária desenhada); um
		# morro na frente que corta só o pé (arredondamento da pista) não o apaga. O vão de um
		# túnel cortando o poste não o apaga: visto de dentro, ele acende com a luz de fora.
		var full := _roadside.last_full_rect()
		if full.size.y - shown.size.y > lamp_hidden_px:
			return
		var through: bool = _tunnel.clips(depth_m)
		if through and not _outside_weather.lamp_pools:
			return
		# círculo de luz no chão em perspectiva: linhas onde o chão está a ±raio de profundidade
		var rows := Vector2(ground_y_at(depth_m + lamp_pool_m.y), ground_y_at(maxf(depth_m - lamp_pool_m.y, settings.near_m)))
		var light := lamp_light(full, Vector2i(texture.get_size()), lamp_pool_m, strip.near_scale, _view_size.x, left, rows,
			lens_center(texture))
		if through and not light.is_empty():
			var window := Rect2(_tunnel.window_for(depth_m))
			if not window.has_point(Vector2(light[0].x, light[0].y)):  # godot-ok: vão do túnel projetado na tela, não clique
				# a lente ficou atrás da parede ou do teto do túnel: só a luz no chão, pelo vão
				light[0] = Vector4(light[0].x, light[0].y, 0.0, 0.0)
		if not light.is_empty():
			# de longe para perto: cheio, sai o mais longe (o de perto fica aceso)
			if _lamp_heads.size() == MAX_POOLS:
				_lamp_heads.remove_at(0)
				_pools.remove_at(0)
				_lamp_lens.remove_at(0)
			_lamp_heads.append(light[0])
			_pools.append(light[1])
			_lamp_lens.append(Vector4.ZERO)


## Dentro do túnel, o vão da saída usa as cores do clima de fora (pistas/08).
func _update_exit_window() -> void:
	var mat := _weather_rect.material as ShaderMaterial
	var r := _tunnel.nearest_window()
	if _outside_weather == _weather or not r.has_area() or not track.is_tunnel_at(camera.z_m):
		mat.set_shader_parameter("window_rect", Vector4.ZERO)
		return
	mat.set_shader_parameter("window_rect", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	mat.set_shader_parameter("window_chamfer", TunnelRenderer.window_chamfer(r))


## Depois da boca de um túnel, o último sprite só aparece pelo vão (pistas/08). False se ele
## ficou todo atrás da encosta ou das paredes.
func _clip_to_tunnel(renderer: RoadsideRenderer, depth_m: float) -> bool:
	if not _tunnel.clips(depth_m):
		return true
	return renderer.clip_last(_tunnel.window_for(depth_m))


# --- o pelotão -----------------------------------------------------------------------

## Liga os carros da corrida a esta metade: `sheets[i]` desenha `cars[i]`; `own` é o carro
## que a câmera desta metade segue (fica de fora: ele é o carro grande).
func set_cars(cars: Array[CarState], sheets: Array[CarSheet], own: int) -> void:
	_cars = cars
	_car_sheets = sheets
	_own_car = own


## Troca o carro desta metade (-1 = nenhum: no sobrevoo o carro dela aparece com o
## pelotão, chegando do tamanho de longe ao tamanho do carro grande).
func set_own_car(own: int) -> void:
	_own_car = own


func own_car() -> int:
	return _own_car


## Quantos carros do pelotão aparecem nesta metade agora.
func cars_drawn() -> int:
	return _opponents.item_count()


## Os outros carros, de longe para perto, no tamanho pronto da distância (em 1:1, sem
## reamostrar), cortados pela pista da frente nos morros. Ficam na CarLayer (depois da
## troca de paleta, com as cores do carro no clima, como o carro grande) e antes dele.
func _place_cars(count: int) -> void:
	_opponents.clear()
	_car_queue.clear()
	_pack_lights = Vector3i.ZERO
	_beams.clear()
	var lap_m := track.length_m()
	for i in _cars.size():
		if i == _own_car:
			continue
		var ahead := fposmod(_cars[i].z_at(render_alpha) - camera.z_m, lap_m)
		if ahead >= settings.car_distance_m * 0.5:
			_car_queue.append(Vector2(ahead, i))
	_car_queue.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x > b.x)
	var cam_z := fposmod(camera.z_m, lap_m)
	var k := count - 1
	for item in _car_queue:
		while k >= 0 and _strips[k].near_z_m - cam_z > item.x:
			k -= 1
		if k < 0:
			break
		if item.x < _strips[k].far_z_m - cam_z:
			_place_car(int(item.y), _strips[k], item.x, cam_z, count)
	_opponents.commit()
	_send_beams()


## Pelotão pelos olhos desta metade: o carro no tamanho pronto da distância e as luzes do
## carro do jogador (PlayerCarView) no mesmo tamanho — reflexo do nitro no asfalto (com
## luz), o carro, o halo das lanternas (aceso com luz, forte freando) e a chama do nitro;
## o facho do farol vai para o shader. Tudo recortado pelos objetos de beira mais perto.
func _place_car(index: int, s: RoadStrip, ahead_m: float, cam_z: float, count: int) -> void:
	var car := _cars[index]
	var sheet := _car_sheets[index]
	var p := _ground_point(s, ahead_m, cam_z)
	var yaw := far_yaw(car.steer, sheet.yaw_count)
	var sizes := sheet.far_sizes(yaw, car.braking)
	var pick := sizes.pick(sizes.textures[0].get_height() * settings.car_distance_m / ahead_m)
	if pick.x < 0:
		return
	var size := pick.x
	var mult := pick.y
	var body := sizes.textures[size]
	var e := sheet.far_scales[size] * mult
	var x := p.x + car.x_at(render_alpha) * p.z
	# pé do carro (meio do eixo de trás) dentro do quadro de longe
	var foot := Vector2(x, p.y - (body.get_height() - sheet.origin.y * sheet.far_scales[size]) * mult)
	var lights := _weather != null and _weather.car_lights
	var pitch := sheet.level_pitch()
	var pipes := sheet.exhausts_of(yaw, pitch)
	var single := pipes[0].is_equal_approx(pipes[1])
	var wide := sheet.paired_exhausts
	var phase := int(_time_s * pack_flame_fps) + index
	if car.nitro_active and lights:
		for i in (1 if single else 2):
			var g := PACK_FX.glow(size, wide, phase + i * 2)
			_add_centered(g, mult, foot + Vector2(pipes[i].x * e, pack_nitro_glow_y * e), s.clip_y, ahead_m)
	_add_pack(body, mult, x, p.y, s.clip_y, ahead_m)
	var spray := spray_frame(car_wet(index), car.speed_kmh, int(_time_s * SPRAY_FPS) + index)
	if spray >= 0:
		# na frente do carro (o spray espirra para trás, para a câmera), com o chão do quadro
		# na linha do chão do carro
		var sp := PACK_FX.spray(size, spray)
		_add_pack(sp, mult, x, p.y + (sp.get_height() - PACK_FX.spray_ground(size) - 1) * mult, s.clip_y, ahead_m)
	if lights or car.braking:
		for lamp in sheet.lamps_of(yaw, pitch):
			_add_centered(PACK_FX.lamp(size, car.braking), mult, foot + lamp * e, s.clip_y, ahead_m)
		_pack_lights += Vector3i(2, 0, 0) if car.braking else Vector3i(0, 2, 0)
	if car.nitro_active:
		for i in (1 if single else 2):
			var f := PACK_FX.flame(size, wide, phase + i * 2)
			# a chama começa no escape e desce
			var top := foot.y + pipes[i].y * e - mult
			_add_pack(f, mult, foot.x + pipes[i].x * e, top + f.get_height() * mult, s.clip_y, ahead_m)
			_pack_lights.z += 1
	if _weather != null and _weather.headlights:
		_queue_beam(car, sheet, yaw, foot, e, ahead_m, cam_z, count)


## O carro `index` levanta água: chove lá fora e ele não está num túnel (pedido do usuário,
## 2026-11-17: cada carro some e volta com o spray quando ELE entra e sai do túnel, não
## quando o carro desta metade entra).
func car_wet(index: int) -> bool:
	if _outside_weather == null or _outside_weather.condition != TuningData.Condition.WET:
		return false
	return not track.is_tunnel_at(_cars[index].z_at(render_alpha))


func _add_pack(texture: Texture2D, mult: int, x: float, bottom_y: float, clip_y: float, depth_m: float) -> void:
	if _opponents.add(texture, mult, x, bottom_y, clip_y, false, depth_m) and _clip_to_tunnel(_opponents, depth_m) and pack_occlusion:
		# atrás de um objeto de beira mais perto: recortado por ele (ordem de desenho)
		_opponents.cut_last(_roadside.occluders_of(_opponents.last_drawn_rect(), depth_m))


func _add_centered(texture: Texture2D, mult: int, center: Vector2, clip_y: float, depth_m: float) -> void:
	_add_pack(texture, mult, center.x, center.y + texture.get_height() * mult / 2.0, clip_y, depth_m)


## Facho do farol de um carro à frente: nasce na frente dele e vai até o chão a
## `pack_headlight_reach_m` metros, com o tamanho do facho do jogador na distância.
func _queue_beam(car: CarState, sheet: CarSheet, yaw: int, foot: Vector2, e: float, ahead_m: float, cam_z: float, count: int) -> void:
	var reach_ahead := ahead_m + pack_headlight_reach_m
	var k := 0
	while k < count and _strips[k].far_z_m - cam_z <= reach_ahead:
		k += 1
	if k >= count:
		return
	var q := _ground_point(_strips[k], reach_ahead, cam_z)
	var far_k := (settings.car_distance_m + pack_headlight_reach_m) / reach_ahead
	var origin := foot + sheet.front_of(yaw, sheet.level_pitch()) * e
	var cap := headlight_cap_px * far_k
	var far := Vector2(q.x + car.x_at(render_alpha) * q.z + car.steer * headlight_turn_px * far_k, q.y)
	far.y = clampf(far.y, _horizon_y + cap, origin.y - cap)
	var half := Vector2(headlight_half_width_px.x * e, headlight_half_width_px.y * far_k)
	_beams.append([ahead_m, Vector4(origin.x, origin.y, far.x, far.y), Vector4(half.x, half.y, cap, 0.0)])


## Os fachos dos carros mais perto (até MAX_CAR_BEAMS) para o shader.
func _send_beams() -> void:
	_beams.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	_beam_ends.resize(MAX_CAR_BEAMS)
	_beam_sizes.resize(MAX_CAR_BEAMS)
	var n := mini(_beams.size(), MAX_CAR_BEAMS)
	for i in n:
		_beam_ends[i] = _beams[i][1]
		_beam_sizes[i] = _beams[i][2]
	var mat := _weather_rect.material as ShaderMaterial
	mat.set_shader_parameter("car_beam_count", n)
	mat.set_shader_parameter("car_beam_ends", _beam_ends)
	mat.set_shader_parameter("car_beam_sizes", _beam_sizes)


## Luzes do pelotão desenhadas neste quadro: (halos fortes, halos fracos, chamas).
func pack_lights() -> Vector3i:
	return _pack_lights


## Quadro de virada de um carro pelo volante (-1..1): forte, leve ou reto.
static func far_yaw(steer: float, yaw_count: int) -> int:
	var mid := yaw_count >> 1
	if absf(steer) < 0.15:
		return mid
	var step := 2 if absf(steer) >= 0.6 else 1
	return clampi(mid + step * int(signf(steer)), 0, yaw_count - 1)


## Ponto do chão a `ahead_m` da câmera dentro da faixa `s`: (centro da pista na tela,
## linha da tela, pixels por meia largura).
func _ground_point(s: RoadStrip, ahead_m: float, cam_z: float) -> Vector3:
	var z1 := s.near_z_m - cam_z
	var z2 := s.far_z_m - cam_z
	var frac := (ahead_m - z1) / (z2 - z1)
	var hw := 1.0 / lerpf(1.0 / s.near.z, 1.0 / s.far.z, frac)
	var row_t := (hw - s.near.z) / (s.far.z - s.near.z) if s.far.z != s.near.z else 0.0
	return Vector3(lerpf(s.near.x, s.far.x, row_t), lerpf(s.near.y, s.far.y, row_t), hw)


# --- efeitos do tema: palha seca, poeira e calor ----------------------------------------

func _setup_effects(view_size: Vector2i, horizon_y: float, effects_seed: int) -> void:
	_view_size = view_size
	_horizon_y = horizon_y
	_rng.seed = effects_seed
	_rain_amounts = Vector3i(_rain.amount, _splash.amount, _splash_far.amount)
	for pair: Array in [[_rain_impact_mat, SPLASH_FRAMES], [_snow_impact_mat, SNOW_IMPACT_FRAMES]]:
		var mat: CanvasItemMaterial = pair[0]
		mat.particles_animation = true
		mat.particles_anim_h_frames = pair[1]
		mat.particles_anim_v_frames = 1
		mat.particles_anim_loop = false
	_dust.color = road_theme.dust_color
	_dust.position = Vector2(-8.0, (horizon_y + view_size.y) / 2.0)
	_dust.emission_rect_extents = Vector2(8.0, (view_size.y - horizon_y) / 2.0)
	_heat.position = Vector2(0.0, horizon_y - 6.0)
	_heat.size = Vector2(view_size.x, 20.0)
	(_heat.material as ShaderMaterial).set_shader_parameter("horizon_y", horizon_y)
	var h := float(view_size.y)
	_rain.position = Vector2(view_size.x / 2.0 + 20.0, -4.0)
	_rain.emission_rect_extents = Vector2(view_size.x / 2.0 + 30.0, 2.0)
	# impactos: perto (grandes, metade de baixo) e longe (pequenos, perto do horizonte)
	var mid := horizon_y + (h - horizon_y) * 0.45
	_splash.position = Vector2(view_size.x / 2.0, (mid + h) / 2.0)
	_splash.emission_rect_extents = Vector2(view_size.x / 2.0, (h - mid) / 2.0)
	_splash_far.position = Vector2(view_size.x / 2.0, (horizon_y + 4.0 + mid) / 2.0)
	_splash_far.emission_rect_extents = Vector2(view_size.x / 2.0, (mid - horizon_y - 4.0) / 2.0)
	_drift.position = Vector2(-10.0, (mid + h) / 2.0 + 6.0)
	_drift.emission_rect_extents = Vector2(4.0, (h - mid) / 2.0)
	_snow.position = Vector2(view_size.x / 2.0, -4.0)
	_snow.emission_rect_extents = Vector2(view_size.x / 2.0 + 40.0, 2.0)
	_lightning.horizon_y = horizon_y
	_lightning.view_width = view_size.x
	_lightning.start(effects_seed * 31 + 7)
	var mat := _weather_rect.material as ShaderMaterial
	mat.set_shader_parameter("lookup", palette_lookup())
	mat.set_shader_parameter("view_height", h)
	mat.set_shader_parameter("asphalt_indices", Vector3i(TopRacerPalette.ASPHALT_DARK, TopRacerPalette.ASPHALT, TopRacerPalette.ASPHALT_LIGHT))
	var glint := TopRacerPalette.color(TopRacerPalette.WET_GLINT)
	mat.set_shader_parameter("glint_color", Vector3(glint.r, glint.g, glint.b))
	# facho fixo (metade sem carro); a metade do jogador chama set_headlights a cada quadro
	set_headlights(Vector2(view_size.x / 2.0, h), Vector2(view_size.x / 2.0, horizon_y + (h - horizon_y) * 0.35), 0.0)
	var car_mat := _car_layer.material as ShaderMaterial
	car_mat.set_shader_parameter("lookup", palette_lookup())
	_weather_rect.size = Vector2(view_size)
	if _weather == null:
		set_weather(load("res://resources/weather/arido.tres"))
	else:
		set_weather(_weather)


## Troca o clima desta metade: cores (troca de paleta) e efeitos ligados. `outside` = o clima
## da pista quando `weather` é a luz de um túnel (a saída fica com as cores de fora).
func set_weather(weather: WeatherPreset, outside: WeatherPreset = null) -> void:
	_roadside.shadow_stretch = weather.shadow_stretch
	_weather = weather
	_outside_weather = outside if outside != null else weather
	var mat := _weather_rect.material as ShaderMaterial
	mat.set_shader_parameter("window_maps", _maps_texture(_outside_weather) if _outside_weather != weather else null)
	mat.set_shader_parameter("window_lamps", _outside_weather.lamp_pools)
	mat.set_shader_parameter("window_rect", Vector4.ZERO)
	var maps := _maps_texture(weather)
	mat.set_shader_parameter("maps", maps)
	var car_mat := _car_layer.material as ShaderMaterial
	car_mat.set_shader_parameter("maps", _car_maps_texture(weather))
	car_mat.set_shader_parameter("active", true)
	mat.set_shader_parameter("headlights", weather.headlights)
	mat.set_shader_parameter("lamp_pools", weather.lamp_pools)
	_update_landmark_light()
	mat.set_shader_parameter("lamp_glow_color", TopRacerPalette.color(TopRacerPalette.LAMP))
	mat.set_shader_parameter("lamp_glow_rim", TopRacerPalette.color(TopRacerPalette.SUN))
	mat.set_shader_parameter("pool_count", 0)
	mat.set_shader_parameter("wet_glints", weather.wet_glints)
	mat.set_shader_parameter("flash", false)
	match weather.roller:
		WeatherPreset.Roller.TUMBLEWEED:
			_roller_frames = road_theme.tumbleweed_frames
		WeatherPreset.Roller.SNOW:
			_roller_frames = road_theme.snow_roller_frames
		_:
			_roller_frames = []
	_tumbleweeds.clear()
	if not _roller_frames.is_empty():
		for i in tumbleweed_count:
			var t := Tumbleweed.new()
			_respawn(t, true)
			_tumbleweeds.append(t)
	_dust.emitting = weather.dust and road_theme.dust_color.a > 0.0
	_dust.visible = _dust.emitting
	_heat.visible = weather.heat_haze and road_theme.heat_haze
	_rain.emitting = weather.rain
	_rain.visible = weather.rain
	var impacts := weather.rain or weather.snow
	if weather.rain:
		# respingos em coroa no tamanho deles (sem blocos 2×2); a tempestade é mais densa
		_splash.texture = rain_near_sheet
		_splash_far.texture = rain_far_sheet
		_splash.material = _rain_impact_mat
		_splash_far.material = _rain_impact_mat
		_splash.scale_amount_min = 1.0
		_splash.scale_amount_max = 1.0
		_set_amount(_rain, roundi(_rain_amounts.x * weather.rain_density))
		_set_amount(_splash, roundi(_rain_amounts.y * weather.rain_density))
		_set_amount(_splash_far, roundi(_rain_amounts.z * weather.rain_density))
	else:
		for node: CPUParticles2D in [_splash, _splash_far]:
			node.texture = snow_impact_sheet
			node.material = _snow_impact_mat
		_splash.scale_amount_min = 2.0
		_splash.scale_amount_max = 2.0
		_set_amount(_rain, _rain_amounts.x)
		_set_amount(_splash, _rain_amounts.y)
		_set_amount(_splash_far, _rain_amounts.z)
	for node: CPUParticles2D in [_splash, _splash_far]:
		node.emitting = impacts
		node.visible = impacts
	_snow.emitting = weather.snow
	_snow.visible = weather.snow
	_drift.emitting = weather.snow_drift
	_drift.visible = weather.snow_drift
	_lightning.visible = weather.lightning
	_lightning.set_process(weather.lightning)


## Linha da tela onde fica o chão a `ahead_m` metros à frente da câmera (com os morros).
## Muda a quantidade de partículas só quando precisa (mudar reinicia o emissor).
static func _set_amount(node: CPUParticles2D, amount: int) -> void:
	if node.amount != maxi(1, amount):
		node.amount = maxi(1, amount)


func ground_y_at(ahead_m: float) -> float:
	return _projection.ground_y_ahead(track, camera, ahead_m)


## Faróis de um carro: o facho nasce em `origin` (a frente do carro, na tela), vai até
## `far` (o chão no alcance) e a ponta vira `turn` (−1 a 1, a virada do carro) para o lado.
func set_headlights(origin: Vector2, far: Vector2, turn: float) -> void:
	var mat := _weather_rect.material as ShaderMaterial
	var far_y := clampf(far.y, _horizon_y + headlight_cap_px, origin.y - headlight_cap_px)
	mat.set_shader_parameter("beam_origin", origin)
	mat.set_shader_parameter("beam_far", Vector2(far.x + turn * headlight_turn_px, far_y))
	mat.set_shader_parameter("beam_half", headlight_half_width_px)
	mat.set_shader_parameter("beam_cap", headlight_cap_px)


## Pixels de tela por meia largura de pista a `ahead_m` metros da câmera.
func px_per_half_width(ahead_m: float) -> float:
	return _projection.focal_px() / ahead_m * settings.road_half_width_m


func weather() -> WeatherPreset:
	return _weather


## O raio desta metade (para quem quiser tocar o trovão).
func lightning() -> Lightning:
	return _lightning


func _on_flash_changed(on: bool) -> void:
	(_weather_rect.material as ShaderMaterial).set_shader_parameter("flash", on)
	(_car_layer.material as ShaderMaterial).set_shader_parameter("row", 2 if on else 0)


## Luz de um poste desenhado em `full` (retângulo inteiro na tela, textura de `tex`). Com
## `pool_rows` (linhas da tela do chão a ±pool_m.y de profundidade), o círculo fica em
## perspectiva; sem, centrado no pé com raio vertical pool_m.y × px_per_m.
## [luminária (x, y, raio do halo, 0), círculo no chão (x, y, raio x, raio y)]. O círculo fica bem
## embaixo da luminária, na linha do pé do poste. Vazio se o poste não aparece ou se a
## luminária está fora da tela. `mirrored`: o poste da esquerda, com a luminária à direita.
static func lamp_light(full: Rect2i, tex: Vector2i, pool_m: Vector2, px_per_m: float, view_width: int = 256,
		mirrored: bool = false, pool_rows: Vector2 = Vector2(NAN, NAN), lens: Vector2 = Vector2(NAN, NAN)) -> Array[Vector4]:
	var out: Array[Vector4] = []
	if not full.has_area():
		return out
	var s := float(full.size.x) / tex.x
	var head: Vector2
	if not is_nan(lens.x):
		# centro da lente achado na própria textura (lens_center): o halo fica nela
		head = Vector2(full.position) + lens * s
	else:
		var head_x := tex.x - LAMP_HEAD_TEXEL.x if mirrored else LAMP_HEAD_TEXEL.x
		head = Vector2(full.position.x + head_x * s, full.position.y + LAMP_HEAD_TEXEL.y * s)
	if head.x < 0.0 or head.x >= view_width:
		return out
	var glow := 0.0
	if full.size.y >= LAMP_GLOW_MIN_SPRITE_PX:
		glow = clampf(pool_m.x * px_per_m * LAMP_GLOW_RATIO, LAMP_GLOW_MIN_PX, LAMP_GLOW_MAX_PX)
	out.append(Vector4(head.x, head.y, glow, 0.0))
	if is_nan(pool_rows.x):
		out.append(Vector4(head.x, full.end.y, pool_m.x * px_per_m, pool_m.y * px_per_m))
	else:
		# pool_rows = (linha de longe, linha de perto) do círculo no chão
		out.append(Vector4(head.x, (pool_rows.x + pool_rows.y) / 2.0, pool_m.x * px_per_m,
			maxf(1.0, (pool_rows.y - pool_rows.x) / 2.0)))
	return out


static var _lenses: Dictionary[Texture2D, Vector2] = {}


## Centro da lente (pixels LAMP) de um sprite de poste, em texels da própria textura (cada
## tamanho pronto tem a lente num lugar). Calculado uma vez por textura. (NAN se não tem lente.)
static func lens_center(texture: Texture2D) -> Vector2:
	if _lenses.has(texture):
		return _lenses[texture]
	var img := texture.get_image()
	var lamp := TopRacerPalette.color(TopRacerPalette.LAMP)
	var sum := Vector2.ZERO
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and absf(c.r - lamp.r) < 0.02 and absf(c.g - lamp.g) < 0.02 and absf(c.b - lamp.b) < 0.02:
				sum += Vector2(x + 0.5, y + 0.5)
				n += 1
	var out := sum / n if n > 0 else Vector2(NAN, NAN)
	_lenses[texture] = out
	return out


static var _lookup: ImageTexture


## Tabela de consulta da paleta (cor de 5 bits por canal -> índice + 1), feita uma vez.
static func palette_lookup() -> ImageTexture:
	if _lookup == null:
		var img := Image.create_empty(1024, 32, false, Image.FORMAT_R8)
		for i in TopRacerPalette.count():
			var c := TopRacerPalette.RGB5[i]
			img.set_pixel(c.x + 32 * c.z, c.y, Color8(i + 1, 0, 0))
		_lookup = ImageTexture.create_from_image(img)
	return _lookup


## Cores do clima e do carro no clima, para outras cenas com a mesma troca de paleta (o pit).
static func weather_maps(weather: WeatherPreset) -> ImageTexture:
	return _maps_texture(weather)


static func car_weather_maps(weather: WeatherPreset) -> ImageTexture:
	return _car_maps_texture(weather)


## Cores de destino do clima numa textura: x = índice; linhas: 0 = clima, 1 = faróis,
## 2 = clarão, 3 = luz de poste.
static func _maps_texture(weather: WeatherPreset) -> ImageTexture:
	var n := TopRacerPalette.count()
	var img := Image.create_empty(n, 4, false, Image.FORMAT_RGB8)
	var rows := [weather.palette_map, weather.lit_map, weather.flash_map, weather.lamp_map]
	for row in 4:
		for i in n:
			img.set_pixel(i, row, TopRacerPalette.color(rows[row][i]))
	return ImageTexture.create_from_image(img)


## Cores do carro no clima: linha 0 = clima, 2 = clarão do raio (as cores do dia).
static func _car_maps_texture(weather: WeatherPreset) -> ImageTexture:
	var n := TopRacerPalette.count()
	var img := Image.create_empty(n, 3, false, Image.FORMAT_RGB8)
	for i in n:
		var c := weather.car_map[i] if weather.car_map.size() == n else i
		img.set_pixel(i, 0, TopRacerPalette.color(c))
		img.set_pixel(i, 1, TopRacerPalette.color(c))
		img.set_pixel(i, 2, TopRacerPalette.color(i))
	return ImageTexture.create_from_image(img)


func _respawn(t: Tumbleweed, anywhere: bool) -> void:
	t.ahead_m = _rng.randf_range(tumbleweed_ahead_m.x, tumbleweed_ahead_m.y)
	t.speed = _rng.randf_range(tumbleweed_speed.x, tumbleweed_speed.y)
	t.phase = _rng.randf() * TAU
	# Nasce no ponto certo para atravessar o asfalto à frente da câmera: estará em
	# `target_x` (dentro da pista) quando faltarem `cross_at` metros.
	var cross_at := _rng.randf_range(18.0, clampf(t.ahead_m - 5.0, 18.0, 60.0))
	var target_x := _rng.randf_range(-0.8, 0.8)
	t.x = crossing_start(t.ahead_m, cross_at, target_x, t.speed, maxf(_camera_speed_ms, 5.0))
	if anywhere:
		t.x += _rng.randf_range(-0.5, 0.5)


## Posição lateral de nascimento para um rolador a `ahead_m` à frente cruzar `target_x`
## quando estiver a `cross_at_m`, andando `lateral_speed` meias larguras/s com a câmera a
## `camera_speed_ms`.
static func crossing_start(ahead_m: float, cross_at_m: float, target_x: float, lateral_speed: float, camera_speed_ms: float) -> float:
	var t := (ahead_m - cross_at_m) / camera_speed_ms
	return target_x - lateral_speed * t


## A palha fica parada no mundo (a câmera se aproxima dela) e cruza a pista com o vento,
## quicando. Quando passa da câmera ou sai pela direita, nasce de novo lá na frente.
func _move_tumbleweeds(delta: float) -> void:
	for t in _tumbleweeds:
		t.ahead_m -= _moved_m
		t.x += t.speed * delta
		t.phase += t.speed * delta * 3.0
		if t.ahead_m < 3.0 or t.x > 9.0:
			_respawn(t, false)


func _place_tumbleweed(t: Tumbleweed, s: RoadStrip, cam_z: float) -> void:
	var p := _ground_point(s, t.ahead_m, cam_z)
	var hw := p.z
	var ground_y := p.y
	var px_per_m := hw / settings.road_half_width_m
	var frames := _roller_frames
	var sizes := frames[int(t.phase * 2.0) % frames.size()]
	var pick := sizes.pick(px_per_m * road_theme.tumbleweed_height_m)
	if pick.x < 0:
		return
	var hop := absf(sin(t.phase)) * 0.6 * px_per_m
	if _roadside.add(sizes.textures[pick.x], pick.y, p.x + t.x * hw, ground_y - hop, s.clip_y, hop < 1.0, t.ahead_m):
		_clip_to_tunnel(_roadside, t.ahead_m)

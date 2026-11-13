class_name RoadView
extends Node2D
## Uma metade da tela (ADR-0005): fundo em camadas de parallax, pista pseudo-3D e
## objetos de beira, vistos pela `camera`. Quem é dono da cena move a câmera; esta
## cena só desenha.

@export var settings: RoadViewSettings
@export var road_theme: RoadTheme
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
var _view_size := Vector2i(256, 112)
var _horizon_y: float = 30.0
var _rng := RandomNumberGenerator.new()
var _horizon_scroll_px: float = 0.0
var _drift_s: float = 0.0
var _last_z: float = 0.0
## Metros que a câmera andou neste quadro.
var _moved_m: float = 0.0

@onready var _backdrop: Node2D = %Backdrop
@onready var _road: RoadRenderer = %Road
@onready var _roadside: RoadsideRenderer = %Roadside
@onready var _dust: CPUParticles2D = %Dust
@onready var _heat: ColorRect = %HeatHaze
@onready var _rain: CPUParticles2D = %Rain
@onready var _splash: CPUParticles2D = %Splash
@onready var _snow: CPUParticles2D = %Snow
@onready var _lightning: Lightning = %Lightning
@onready var _weather_rect: ColorRect = %Weather


## Palha seca rolando: posição na frente da câmera (metros), lateral (meias larguras de
## pista), velocidade lateral e fase da rotação/quique.
class Tumbleweed:
	var ahead_m: float
	var x: float
	var speed: float
	var phase: float


## Liga a pista; `view_size` é a área útil desta metade (ex.: 256×112).
## `effects_seed` muda onde a palha seca aparece (cada metade da tela tem a sua).
func setup(track_data: TrackData, view_size: Vector2i, effects_seed: int = 1) -> void:
	track = track_data
	_projection = RoadProjection.new(settings, view_size)
	var horizon_y := roundf(_projection.horizon_y())
	_road.setup(track, settings, road_theme, view_size, horizon_y)
	_roadside.shadow_color = road_theme.shadow_color
	_build_backdrop(horizon_y)
	_setup_effects(view_size, horizon_y, effects_seed)
	_last_z = camera.z_m


func _process(delta: float) -> void:
	if track == null:
		return
	_scroll_backdrop(delta)
	var count := _projection.build_strips(track, camera, _strips)
	_road.show_strips(_strips, count)
	_move_tumbleweeds(delta)
	_place_objects(count)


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
		_backdrop.add_child(layer)
		_layers.append(layer)


## O fundo desliza para o lado de fora da curva, proporcional ao quanto a câmera andou;
## camadas com vento ainda deslizam sozinhas.
func _scroll_backdrop(delta: float) -> void:
	_moved_m = camera.z_m - _last_z
	_last_z = camera.z_m
	_drift_s += delta
	var curve := track.segments[track.segment_index_at(camera.z_m)].curve
	_horizon_scroll_px -= curve * _moved_m * settings.sky_scroll_px_per_m
	for i in _layers.size():
		var data := road_theme.backdrops[i]
		_layers[i].scroll_offset.x = roundf(_horizon_scroll_px * data.scroll_factor - _drift_s * data.drift_px_s)


## Objetos de beira e palha seca, de longe para perto (os de perto ficam por cima),
## cortados pela pista da frente nos morros.
func _place_objects(count: int) -> void:
	_roadside.clear()
	var cam_z := fposmod(camera.z_m, track.length_m())
	for k in range(count - 1, -1, -1):
		var strip := _strips[k]
		for obj in track.segments[strip.index].objects:
			_place_object(obj, strip)
		for t in _tumbleweeds:
			if t.ahead_m >= strip.near_z_m - cam_z and t.ahead_m < strip.far_z_m - cam_z:
				_place_tumbleweed(t, strip, cam_z)
	_roadside.commit()


func _place_object(obj: RoadsideObject, strip: RoadStrip) -> void:
	var sizes: SpriteSizes = road_theme.object_sizes.get(obj.kind)
	if sizes == null:
		return
	var height_m: float = road_theme.object_heights_m.get(obj.kind, 1.0)
	var pick := sizes.pick(strip.near_scale * height_m)
	if pick.x < 0:
		return
	_roadside.add(sizes.textures[pick.x], pick.y, strip.near.x + obj.offset * strip.near.z, strip.near.y, strip.clip_y)


# --- efeitos do tema: palha seca, poeira e calor ----------------------------------------

func _setup_effects(view_size: Vector2i, horizon_y: float, effects_seed: int) -> void:
	_view_size = view_size
	_horizon_y = horizon_y
	_rng.seed = effects_seed
	_dust.color = road_theme.dust_color
	_dust.position = Vector2(-8.0, (horizon_y + view_size.y) / 2.0)
	_dust.emission_rect_extents = Vector2(8.0, (view_size.y - horizon_y) / 2.0)
	_heat.position = Vector2(0.0, horizon_y - 6.0)
	_heat.size = Vector2(view_size.x, 20.0)
	(_heat.material as ShaderMaterial).set_shader_parameter("horizon_y", horizon_y)
	var h := float(view_size.y)
	_rain.position = Vector2(view_size.x / 2.0 + 20.0, -4.0)
	_rain.emission_rect_extents = Vector2(view_size.x / 2.0 + 30.0, 2.0)
	_splash.position = Vector2(view_size.x / 2.0, (horizon_y + 12.0 + h) / 2.0)
	_splash.emission_rect_extents = Vector2(view_size.x / 2.0, (h - horizon_y - 12.0) / 2.0)
	_snow.position = Vector2(view_size.x / 2.0, -4.0)
	_snow.emission_rect_extents = Vector2(view_size.x / 2.0 + 40.0, 2.0)
	_lightning.horizon_y = horizon_y
	_lightning.view_width = view_size.x
	_lightning.start(effects_seed * 31 + 7)
	var mat := _weather_rect.material as ShaderMaterial
	var from := PackedVector3Array()
	for c in TopRacerPalette.colors():
		from.append(Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("count", from.size())
	mat.set_shader_parameter("from_colors", from)
	mat.set_shader_parameter("view_height", h)
	mat.set_shader_parameter("cone", Vector4(view_size.x / 2.0, horizon_y + (h - horizon_y) * 0.3, view_size.x * 0.46, view_size.x * 0.06))
	_weather_rect.size = Vector2(view_size)
	if _weather == null:
		set_weather(load("res://resources/weather/arido.tres"))
	else:
		set_weather(_weather)


## Troca o clima desta metade: cores (troca de paleta) e efeitos ligados.
func set_weather(weather: WeatherPreset) -> void:
	_weather = weather
	var mat := _weather_rect.material as ShaderMaterial
	mat.set_shader_parameter("to_colors", _colors_of(weather.palette_map))
	mat.set_shader_parameter("lit_colors", _colors_of(weather.lit_map))
	mat.set_shader_parameter("flash_colors", _colors_of(weather.flash_map))
	mat.set_shader_parameter("headlights", weather.headlights)
	mat.set_shader_parameter("flash", false)
	var tumble := weather.tumbleweeds and not road_theme.tumbleweed_frames.is_empty()
	_tumbleweeds.clear()
	if tumble:
		for i in tumbleweed_count:
			var t := Tumbleweed.new()
			_respawn(t, true)
			_tumbleweeds.append(t)
	_dust.emitting = weather.dust and road_theme.dust_color.a > 0.0
	_dust.visible = _dust.emitting
	_heat.visible = weather.heat_haze and road_theme.heat_haze
	_rain.emitting = weather.rain
	_rain.visible = weather.rain
	_splash.emitting = weather.rain
	_splash.visible = weather.rain
	_snow.emitting = weather.snow
	_snow.visible = weather.snow
	_lightning.visible = weather.lightning
	_lightning.set_process(weather.lightning)


func weather() -> WeatherPreset:
	return _weather


## O raio desta metade (para quem quiser tocar o trovão).
func lightning() -> Lightning:
	return _lightning


func _on_flash_changed(on: bool) -> void:
	(_weather_rect.material as ShaderMaterial).set_shader_parameter("flash", on)


static func _colors_of(index_map: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in index_map:
		var c := TopRacerPalette.color(i)
		out.append(Vector3(c.r, c.g, c.b))
	return out


func _respawn(t: Tumbleweed, anywhere: bool) -> void:
	t.ahead_m = _rng.randf_range(tumbleweed_ahead_m.x, tumbleweed_ahead_m.y)
	t.x = _rng.randf_range(-6.0, 6.0) if anywhere else _rng.randf_range(-9.0, -6.0)
	t.speed = _rng.randf_range(tumbleweed_speed.x, tumbleweed_speed.y)
	t.phase = _rng.randf() * TAU


## A palha fica parada no mundo (a câmera se aproxima dela) e cruza a pista com o vento,
## quicando. Quando passa da câmera ou sai pela direita, nasce de novo lá na frente.
func _move_tumbleweeds(delta: float) -> void:
	for t in _tumbleweeds:
		t.ahead_m -= _moved_m
		t.x += t.speed * delta
		t.phase += t.speed * delta * 3.0
		if t.ahead_m < 3.0 or t.x > 7.0:
			_respawn(t, false)


func _place_tumbleweed(t: Tumbleweed, s: RoadStrip, cam_z: float) -> void:
	var z1 := s.near_z_m - cam_z
	var z2 := s.far_z_m - cam_z
	var frac := (t.ahead_m - z1) / (z2 - z1)
	var hw := 1.0 / lerpf(1.0 / s.near.z, 1.0 / s.far.z, frac)
	var row_t := (hw - s.near.z) / (s.far.z - s.near.z) if s.far.z != s.near.z else 0.0
	var ground_y := lerpf(s.near.y, s.far.y, row_t)
	var px_per_m := hw / settings.road_half_width_m
	var frames := road_theme.tumbleweed_frames
	var sizes := frames[int(t.phase * 2.0) % frames.size()]
	var pick := sizes.pick(px_per_m * road_theme.tumbleweed_height_m)
	if pick.x < 0:
		return
	var hop := absf(sin(t.phase)) * 0.6 * px_per_m
	_roadside.add(sizes.textures[pick.x], pick.y, lerpf(s.near.x, s.far.x, row_t) + t.x * hw, ground_y - hop, s.clip_y, hop < 1.0)

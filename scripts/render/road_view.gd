class_name RoadView
extends Node2D
## Uma metade da tela (ADR-0005): fundo em camadas de parallax, pista pseudo-3D e
## objetos de beira, vistos pela `camera`. Quem é dono da cena move a câmera; esta
## cena só desenha.

@export var settings: RoadViewSettings
@export var road_theme: RoadTheme
## Sprites de objetos reutilizados; criados uma vez no _ready.
@export var sprite_pool_size: int = 320
## Objetos menores que isto na tela (em px de altura) não são desenhados.
@export var min_sprite_height_px: float = 2.0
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
var _sprites: Array[Sprite2D] = []
var _layers: Array[Parallax2D] = []
var _tumbleweeds: Array[Tumbleweed] = []
var _tumble_sprites: Array[Sprite2D] = []
var _rng := RandomNumberGenerator.new()
var _horizon_scroll_px: float = 0.0
var _drift_s: float = 0.0
var _last_z: float = 0.0
## Metros que a câmera andou neste quadro.
var _moved_m: float = 0.0

@onready var _backdrop: Node2D = %Backdrop
@onready var _road: RoadRenderer = %Road
@onready var _pool: Node2D = %SpritePool
@onready var _effects: Node2D = %Effects
@onready var _dust: CPUParticles2D = %Dust
@onready var _heat: ColorRect = %HeatHaze


## Palha seca rolando: posição na frente da câmera (metros), lateral (meias larguras de
## pista), velocidade lateral e fase da rotação/quique.
class Tumbleweed:
	var ahead_m: float
	var x: float
	var speed: float
	var phase: float


func _ready() -> void:
	for i in sprite_pool_size:
		var sprite := Sprite2D.new()  # godot-ok: pool criado uma vez (ticket 03), reaproveitado a cada quadro
		sprite.region_enabled = true
		sprite.visible = false
		_pool.add_child(sprite)
		_sprites.append(sprite)


## Liga a pista; `view_size` é a área útil desta metade (ex.: 256×112).
## `effects_seed` muda onde a palha seca aparece (cada metade da tela tem a sua).
func setup(track_data: TrackData, view_size: Vector2i, effects_seed: int = 1) -> void:
	track = track_data
	_projection = RoadProjection.new(settings, view_size)
	var horizon_y := roundf(_projection.horizon_y())
	_road.setup(track, settings, road_theme, view_size, horizon_y)
	_build_backdrop(horizon_y)
	_setup_effects(view_size, horizon_y, effects_seed)
	_last_z = camera.z_m


func _process(delta: float) -> void:
	if track == null:
		return
	_scroll_backdrop(delta)
	var count := _projection.build_strips(track, camera, _strips)
	_road.show_strips(_strips, count)
	_place_objects(count)
	_update_tumbleweeds(delta, count)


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


## Objetos de beira de longe para perto (os de perto ficam por cima), cortados pela
## pista da frente nos morros.
func _place_objects(count: int) -> void:
	var used := 0
	for k in range(count - 1, -1, -1):
		var strip := _strips[k]
		for obj in track.segments[strip.index].objects:
			if used == _sprites.size():
				break
			if _place_sprite(_sprites[used], obj, strip):
				used += 1
	for i in range(used, _sprites.size()):
		_sprites[i].visible = false


func _place_sprite(sprite: Sprite2D, obj: RoadsideObject, strip: RoadStrip) -> bool:
	var texture: Texture2D = road_theme.object_textures.get(obj.kind)
	if texture == null:
		return false
	var height_m: float = road_theme.object_heights_m.get(obj.kind, 1.0)
	if strip.near_scale * height_m < min_sprite_height_px:
		return false
	var tex_size := Vector2(texture.get_size())
	var sprite_scale := settings.snap_sprite_scale(strip.near_scale * height_m / tex_size.y)
	var bottom := strip.near.y
	# Só a parte acima de clip_y aparece: o resto está atrás do morro da frente.
	var visible_h := floorf(minf(tex_size.y, (strip.clip_y - (bottom - tex_size.y * sprite_scale)) / sprite_scale))
	if visible_h <= 0.0:
		return false
	sprite.texture = texture
	sprite.scale = Vector2(sprite_scale, sprite_scale)
	sprite.region_rect = Rect2(0.0, 0.0, tex_size.x, visible_h)
	sprite.offset = Vector2(0.0, -tex_size.y + visible_h / 2.0)
	sprite.position = Vector2(roundf(strip.near.x + obj.offset * strip.near.z), roundf(bottom))
	sprite.visible = true
	return true


# --- efeitos do tema: palha seca, poeira e calor ----------------------------------------

func _setup_effects(view_size: Vector2i, horizon_y: float, effects_seed: int) -> void:
	_rng.seed = effects_seed
	for sprite in _tumble_sprites:
		sprite.queue_free()
	_tumble_sprites.clear()
	_tumbleweeds.clear()
	if not road_theme.tumbleweed_frames.is_empty():
		for i in tumbleweed_count:
			var sprite := Sprite2D.new()  # godot-ok: uma por palha, criadas uma vez no setup
			sprite.region_enabled = true
			sprite.visible = false
			_effects.add_child(sprite)
			_tumble_sprites.append(sprite)
			var t := Tumbleweed.new()
			_respawn(t, true)
			_tumbleweeds.append(t)
	_dust.emitting = road_theme.dust_color.a > 0.0
	_dust.color = road_theme.dust_color
	_dust.position = Vector2(-8.0, (horizon_y + view_size.y) / 2.0)
	_dust.emission_rect_extents = Vector2(8.0, (view_size.y - horizon_y) / 2.0)
	_heat.visible = road_theme.heat_haze
	_heat.position = Vector2(0.0, horizon_y - 6.0)
	_heat.size = Vector2(view_size.x, 20.0)
	(_heat.material as ShaderMaterial).set_shader_parameter("horizon_y", horizon_y)


func _respawn(t: Tumbleweed, anywhere: bool) -> void:
	t.ahead_m = _rng.randf_range(tumbleweed_ahead_m.x, tumbleweed_ahead_m.y)
	t.x = _rng.randf_range(-6.0, 6.0) if anywhere else _rng.randf_range(-9.0, -6.0)
	t.speed = _rng.randf_range(tumbleweed_speed.x, tumbleweed_speed.y)
	t.phase = _rng.randf() * TAU


## A palha fica parada no mundo (a câmera se aproxima dela) e cruza a pista com o vento,
## quicando. Quando passa da câmera ou sai pela direita, nasce de novo lá na frente.
func _update_tumbleweeds(delta: float, count: int) -> void:
	for i in _tumbleweeds.size():
		var t := _tumbleweeds[i]
		t.ahead_m -= _moved_m
		t.x += t.speed * delta
		t.phase += t.speed * delta * 3.0
		if t.ahead_m < 3.0 or t.x > 7.0:
			_respawn(t, false)
		_place_tumbleweed(_tumble_sprites[i], t, count)


func _place_tumbleweed(sprite: Sprite2D, t: Tumbleweed, count: int) -> void:
	sprite.visible = false
	var cam_z := fposmod(camera.z_m, track.length_m())
	for k in count:
		var s := _strips[k]
		var z1 := s.near_z_m - cam_z
		var z2 := s.far_z_m - cam_z
		if t.ahead_m < z1 or t.ahead_m >= z2:
			continue
		var frac := (t.ahead_m - z1) / (z2 - z1)
		var hw := 1.0 / lerpf(1.0 / s.near.z, 1.0 / s.far.z, frac)
		var row_t := (hw - s.near.z) / (s.far.z - s.near.z) if s.far.z != s.near.z else 0.0
		var ground_y := lerpf(s.near.y, s.far.y, row_t)
		if ground_y > s.clip_y:
			return
		var px_per_m := hw / settings.road_half_width_m
		var frames := road_theme.tumbleweed_frames
		var texture := frames[int(t.phase * 2.0) % frames.size()]
		var tex := Vector2(texture.get_size())
		var sprite_scale := settings.snap_sprite_scale(px_per_m * road_theme.tumbleweed_height_m / tex.y)
		var hop := absf(sin(t.phase)) * 0.6 * px_per_m
		sprite.texture = texture
		sprite.region_rect = Rect2(Vector2.ZERO, tex)
		sprite.scale = Vector2(sprite_scale, sprite_scale)
		sprite.offset = Vector2(0.0, -tex.y / 2.0)
		sprite.position = Vector2(roundf(lerpf(s.near.x, s.far.x, row_t) + t.x * hw), roundf(ground_y - hop))
		sprite.visible = true
		return

class_name RoadView
extends Node2D
## Uma metade da tela (ADR-0005): céu em parallax, pista pseudo-3D e objetos de beira,
## vistos pela `camera`. Quem é dono da cena move a câmera; esta cena só desenha.

@export var settings: RoadViewSettings
@export var road_theme: RoadTheme
## Sprites de objetos reutilizados; criados uma vez no _ready.
@export var sprite_pool_size: int = 160

var track: TrackData
var camera := RoadCamera.new()

var _projection: RoadProjection
var _strips: Array[RoadStrip] = []
var _sprites: Array[Sprite2D] = []
var _sky_scroll_px: float = 0.0
var _last_z: float = 0.0

@onready var _road: RoadRenderer = %Road
@onready var _pool: Node2D = %SpritePool
@onready var _sky: Parallax2D = %Sky
@onready var _horizon: Parallax2D = %Horizon


func _ready() -> void:
	for i in sprite_pool_size:
		var sprite := Sprite2D.new()  # godot-ok: pool criado uma vez (ticket 03), reaproveitado a cada quadro
		sprite.region_enabled = true
		sprite.visible = false
		_pool.add_child(sprite)
		_sprites.append(sprite)


## Liga a pista; `view_size` é a área útil desta metade (ex.: 256×112).
func setup(track_data: TrackData, view_size: Vector2i) -> void:
	track = track_data
	_projection = RoadProjection.new(settings, view_size)
	var horizon_y := _projection.horizon_y()
	_road.setup(track, settings, road_theme, view_size, horizon_y)
	_place_backdrop(_sky, road_theme.sky, horizon_y)
	_place_backdrop(_horizon, road_theme.horizon, horizon_y)
	_last_z = camera.z_m


func _process(_delta: float) -> void:
	if track == null:
		return
	_scroll_sky()
	var count := _projection.build_strips(track, camera, _strips)
	_road.show_strips(_strips, count)
	_place_objects(count)


func _place_backdrop(layer: Parallax2D, texture: Texture2D, horizon_y: float) -> void:
	var sprite: Sprite2D = layer.get_child(0)
	sprite.texture = texture
	sprite.centered = false
	sprite.position = Vector2(0.0, roundf(horizon_y) - texture.get_height())
	layer.repeat_size = Vector2(texture.get_width(), 0.0)


## O céu desliza para o lado de fora da curva, proporcional ao quanto a câmera andou.
func _scroll_sky() -> void:
	var moved := camera.z_m - _last_z
	_last_z = camera.z_m
	var curve := track.segments[track.segment_index_at(camera.z_m)].curve
	_sky_scroll_px -= curve * moved * settings.sky_scroll_px_per_m
	_sky.scroll_offset.x = roundf(_sky_scroll_px * settings.sky_layer_factor)
	_horizon.scroll_offset.x = roundf(_sky_scroll_px)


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
	var tex_size := Vector2(texture.get_size())
	var height_m: float = road_theme.object_heights_m.get(obj.kind, 1.0)
	var step := settings.sprite_scale_step
	var sprite_scale := maxf(snappedf(strip.near_scale * height_m / tex_size.y, step), step)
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

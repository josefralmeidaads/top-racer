class_name Minimap
extends Control
## Mini-mapa do HUD (ticket 10): o traçado (TrackMapView, desenhado uma vez) e um ponto por
## carro, que só muda de lugar a cada quadro (sem redesenhar). O carro desta metade fica
## por cima (amarelo, maior); o rival em vermelho; o pelotão em cinza. Todos com contorno,
## para ler em cima do traço branco (arte em tools/art/hud_art.gd).

@export var own_dot: Texture2D = preload("res://assets/sprites/hud/dot_own.png")
@export var rival_dot: Texture2D = preload("res://assets/sprites/hud/dot_rival.png")
@export var field_dot: Texture2D = preload("res://assets/sprites/hud/dot_field.png")

var _track: TrackData
var _dots: Array[TextureRect] = []

@onready var _track_view: TrackMapView = $Track
@onready var _dot_layer: Control = $Dots


func set_track(track: TrackData) -> void:
	_track = track
	_track_view.set_track(track)


func points() -> PackedVector2Array:
	return _track_view.points()


## Um ponto por carro; `own` vai por cima de todos.
func set_cars(count: int, own: int, rival: int) -> void:
	for dot in _dots:
		dot.free()
	_dots.clear()
	for i in count:
		# godot-ok: um ponto por carro; quantos carros correm vem do simulador
		var dot := TextureRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.texture = own_dot if i == own else (rival_dot if i == rival else field_dot)
		dot.size = dot.texture.get_size()
		_dots.append(dot)
	for i in count:
		if i != own:
			_dot_layer.add_child(_dots[i])
	if own >= 0 and own < count:
		_dot_layer.add_child(_dots[own])


## Põe cada ponto onde o carro está na volta.
func update_cars(cars: Array[CarState]) -> void:
	var pts := points()
	if pts.size() < 2:
		return
	for i in mini(cars.size(), _dots.size()):
		var dot := _dots[i]
		dot.position = (TrackMap.point_at(pts, _track, cars[i].track_z_m) - dot.size / 2.0).floor()


func dot_of(index: int) -> TextureRect:
	return _dots[index]


func dots() -> Array[TextureRect]:
	return _dots

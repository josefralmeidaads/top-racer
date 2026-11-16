class_name CablewayView
extends Node2D
## Bondinhos andando nos cabos de uma camada do fundo (pistas/07i, pedido do usuário: os do Pão
## de Açúcar sobem e descem). Fica dentro da camada (rola junto com o panorama e passa pela troca
## de paleta do clima: de dia a janela é vidro, à noite acende). Em cada trecho (`routes`, pontos
## em pixels da textura, da estação de baixo para a de cima) andam dois bondinhos em sentidos
## opostos, que se cruzam no meio e param nas estações.

## Segundos de uma viagem e de parada em cada estação.
const TRIP_S := 10.0
const DWELL_S := 2.5

## Tamanho do desenho do bondinho e o canto de cima à esquerda em relação ao ponto do cabo.
const CAR_SIZE := Vector2i(3, 3)
const CAR_ORIGIN := Vector2i(-1, 0)

var routes: Array[PackedVector2Array] = []
var _time_s := 0.0


## Posição no cabo (0 = embaixo, 1 = em cima) no instante `time_s`: parada embaixo, sobe com
## partida e chegada suaves, parada em cima, desce. `phase` (0–1) desloca o ciclo.
static func car_t(time_s: float, trip_s: float, dwell_s: float, phase: float) -> float:
	var cycle := 2.0 * (trip_s + dwell_s)
	var u := fposmod(time_s + phase * cycle, cycle)
	if u < dwell_s:
		return 0.0
	u -= dwell_s
	if u < trip_s:
		return smoothstep(0.0, 1.0, u / trip_s)
	u -= trip_s
	if u < dwell_s:
		return 1.0
	u -= dwell_s
	return 1.0 - smoothstep(0.0, 1.0, u / trip_s)


## O bondinho em (dx, dy, cor da paleta) a partir do ponto do cabo: a haste (roldana no cabo),
## o teto vermelho com o brilho à esquerda (luz do alto à esquerda) e a quina da sombra, e a
## faixa de vidro LAMP (vidro de dia, acesa à noite) com a coluna escura da porta.
static func car_pixels() -> Array[Vector3i]:
	var P := TopRacerPalette
	return [
		Vector3i(0, 0, P.GREY_DARK),
		Vector3i(-1, 1, P.CAR_RED_LIGHT), Vector3i(0, 1, P.RED), Vector3i(1, 1, P.RED_DARK),
		Vector3i(-1, 2, P.LAMP), Vector3i(0, 2, P.LAMP), Vector3i(1, 2, P.CAR_RED_SHADOW),
	]


## Ponto do cabo (pixel inteiro) na fração `t` do trecho.
static func point_at(route: PackedVector2Array, t: float) -> Vector2i:
	var f := clampf(t, 0.0, 1.0) * float(route.size() - 1)
	var i := mini(floori(f), route.size() - 2)
	return Vector2i(route[i].lerp(route[i + 1], f - float(i)).round())


## Textura do bondinho (feita uma vez de `car_pixels`); a origem é o ponto do cabo.
static func car_texture() -> ImageTexture:
	var img := Image.create_empty(CAR_SIZE.x, CAR_SIZE.y, false, Image.FORMAT_RGBA8)
	for p: Vector3i in car_pixels():
		img.set_pixel(p.x - CAR_ORIGIN.x, p.y - CAR_ORIGIN.y, TopRacerPalette.color(p.z))
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	var tex := car_texture()
	for i: int in routes.size() * 2:
		var car := Sprite2D.new()  # godot-ok: 2 por cabo, criados uma vez
		car.texture = tex
		car.centered = false
		add_child(car)
	_place()


func _process(delta: float) -> void:
	_time_s += delta
	_place()


## Cada trecho com o horário desencontrado (não chegam juntos na estação do meio); os dois do
## mesmo trecho em sentidos opostos.
func _place() -> void:
	for i: int in routes.size():
		for k: int in 2:
			var p := point_at(routes[i], car_t(_time_s, TRIP_S, DWELL_S, 0.5 * k + 0.25 * i))
			(get_child(i * 2 + k) as Sprite2D).position = Vector2(p + CAR_ORIGIN)

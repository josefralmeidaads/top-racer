class_name Lightning
extends Node2D
## Raios da tempestade: de tempos em tempos (sorteado com semente) desenha um raio
## ramificado do alto do céu até perto do horizonte, em pixels inteiros, e pede o clarão
## (troca para as cores do clarão) em dois pulsos, como nos jogos de 16 bits.

## Um raio caiu: `delay_s` é quanto o trovão demora a chegar (raio mais longe, mais demora).
signal struck(delay_s: float)
## O clarão acendeu ou apagou.
signal flash_changed(on: bool)

## Intervalo entre raios, em segundos.
@export var interval_s := Vector2(3.0, 7.0)
@export var bolt_color: Color = Color.WHITE

var horizon_y: float = 30.0
var view_width: int = 256

var _rng := RandomNumberGenerator.new()
var _wait_s: float = 0.0
var _age_s: float = -1.0
var _bolt := PackedVector2Array()
var _branch := PackedVector2Array()
var _flash: bool = false


func start(rng_seed: int) -> void:
	_rng.seed = rng_seed
	_wait_s = _rng.randf_range(1.0, interval_s.y)
	_age_s = -1.0
	_set_flash(false)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	if _age_s >= 0.0:
		_age_s += delta
		# dois pulsos: 0–0,07 s e 0,12–0,2 s; o raio fica até 0,25 s
		_set_flash(_age_s < 0.07 or (_age_s > 0.12 and _age_s < 0.2))
		if _age_s > 0.25:
			_age_s = -1.0
			_bolt.clear()
			_branch.clear()
			queue_redraw()  # godot-ok: só quando o raio some, não a cada quadro
		return
	_wait_s -= delta
	if _wait_s <= 0.0:
		_strike()


func _strike() -> void:
	_wait_s = _rng.randf_range(interval_s.x, interval_s.y)
	_age_s = 0.0
	_bolt = _zigzag(Vector2(_rng.randi_range(24, view_width - 24), 0), horizon_y - 2.0)
	var from := _bolt[_rng.randi_range(1, _bolt.size() / 2)]
	_branch = _zigzag(from, from.y + (horizon_y - from.y) * 0.5)
	queue_redraw()
	struck.emit(_rng.randf_range(0.3, 1.6))


func _zigzag(from: Vector2, bottom: float) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var p := from
	while p.y < bottom:
		p = Vector2(roundf(p.x + _rng.randi_range(-4, 4)), minf(bottom, p.y + _rng.randi_range(2, 5)))
		pts.append(p)
	return pts


func _set_flash(on: bool) -> void:
	if on != _flash:
		_flash = on
		flash_changed.emit(on)


func _draw() -> void:
	for pts in [_bolt, _branch]:
		for i in range(1, pts.size()):
			draw_line(pts[i - 1], pts[i], bolt_color, 1.0)

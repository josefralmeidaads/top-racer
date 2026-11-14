class_name PitCrew
extends RefCounted
## Coreografia da equipe de boxes (ticket 07, polimento): função pura do tempo desde que o
## carro parou (`stop_s`, negativo = ainda chegando) e desde que ele começou a sair
## (`leave_s`, negativo = não saiu). Só visual: quem decide parada, combustível e saída é o
## simulador. Coordenadas em px relativas ao meio do carro parado na marca (o carro, visto de
## cima, vai de x -36 a 36 e de y -17 a 17, frente para a direita; a calçada do box fica
## abaixo, de y 38 em diante).
##
## Uma vez por parada, sem repetir: cada mecânico de pneu chega com o pneu novo e o deixa no
## chão, solta a roda, tira o pneu velho e o larga, pega o novo, monta e aperta; o frentista
## chega com o bico, encaixa no bocal e o combustível corre enquanto o carro abastece; o
## mecânico do nitro chega com a garrafa cheia, deixa no chão, puxa a vazia de baixo da
## traseira, encaixa a cheia e fica com a vazia. Na saída todos voltam para a calçada levando
## o que tiraram. Ninguém fica na faixa enquanto o carro chega, nem na frente dele na saída.
## Se o carro sair antes do fim do trabalho, a equipe vai do estado "pronto" de volta (corte).

## Quadros da folha pit/crew.png.
enum Pose { IDLE, GUN_A, GUN_B, HOSE, CARRY, WALK_A, WALK_B, CARRY_WALK_A, CARRY_WALK_B }
## Poses que se resolvem em dois quadros alternados (andar, parafusadeira).
const WALK := 100
const CARRY_WALK := 101
const GUN := 102

const UP := Vector2(0, -1)
const DOWN := Vector2(0, 1)
const LEFT := Vector2(-1, 0)
const RIGHT := Vector2(1, 0)
## Mãos a esta distância do meio do mecânico, para onde ele está virado.
const REACH := 7.0
## Passo das poses alternadas (s).
const STRIDE_S := 0.12

## Bocal de combustível (lado de baixo do carro), saída do galão e prateleira das garrafas.
const FILLER := Vector2(0, 18)
const CAN_OUTLET := Vector2(-24, 46)
const RACK_SLOT := Vector2(-80, 52)
## Pneu de baixo de cada roda, onde ele fica montado, e a portinhola do nitro (sob o carro).
const WHEEL_REAR := Vector2(-20, 15)
const WHEEL_FRONT := Vector2(20, 15)
const HATCH := Vector2(-30, 0)

## Atraso de cada um em relação à parada (s): a equipe não se mexe toda junta.
const LAG := {&"rear": 0.0, &"front": 0.15, &"fueler": 0.1, &"nitro": 0.25}


## Estado da equipe: `actors[nome] = {name, pos, pose (Pose), facing}`,
## `items[nome] = {pos, visible}`, `car_tires = {rear, front}` (pneu de baixo montado no
## carro), `nozzle_in` (bico no bocal) e `flow` (fase 0..1 do combustível correndo na
## mangueira, ou -1).
static func state(stop_s: float, leave_s: float) -> Dictionary:
	var out := {actors = {}, items = {}, car_tires = {rear = true, front = true}, nozzle_in = false, flow = -1.0}
	var tracks := _tracks()
	for actor: StringName in tracks:
		var work: Array = tracks[actor].work
		var t := stop_s - float(LAG[actor])
		var a: Dictionary
		if leave_s >= 0.0:
			a = _eval(tracks[actor].leave, leave_s, _last(work).pos)
		elif stop_s < 0.0 or t < 0.0:
			a = _eval(work, 0.0, work[0].pos)
		else:
			a = _eval(work, t, work[0].pos)
		a.name = String(actor)
		out.actors[actor] = a
	for wheel: StringName in [&"rear", &"front"]:
		_tire_items(out, wheel, stop_s, leave_s)
	_fuel_items(out, stop_s, leave_s)
	_bottle_items(out, stop_s, leave_s)
	return out


## Onde ficam as mãos de um mecânico.
static func hands(a: Dictionary) -> Vector2:
	return a.pos + a.facing * REACH


# --- trilhas dos mecânicos ----------------------------------------------------------------
# Cada chave: até `t` (s) o mecânico vai do ponto anterior a `pos`, na pose `pose`, virado
# para `face` (zero = para onde anda). A primeira chave é o ponto de partida.

static func _key(t: float, pos: Vector2, pose: int, face: Vector2 = Vector2.ZERO) -> Dictionary:
	return {t = t, pos = pos, pose = pose, face = face}


static func _tracks() -> Dictionary:
	var out := {}
	for wheel: StringName in [&"rear", &"front"]:
		var m := -1.0 if wheel == &"rear" else 1.0
		var side := LEFT if wheel == &"rear" else RIGHT
		var w := _tire_spots(wheel)
		out[wheel] = {
			work = [
				_key(0.0, w.wait, Pose.CARRY, UP),
				_key(0.40, w.stand, CARRY_WALK),
				_key(0.55, w.stand, Pose.CARRY, side),
				_key(0.80, w.work, WALK),
				_key(1.20, w.work, GUN, UP),
				_key(1.45, w.work, Pose.CARRY, UP),
				_key(1.70, w.stand2, CARRY_WALK),
				_key(1.82, w.stand2, Pose.CARRY, side),
				_key(1.97, w.stand, WALK, side),
				_key(2.10, w.stand, Pose.CARRY, side),
				_key(2.35, w.work, CARRY_WALK),
				_key(2.55, w.work, Pose.CARRY, UP),
				_key(2.95, w.work, GUN, UP),
				_key(3.10, w.work + Vector2(0, 2), Pose.IDLE, UP),
			],
			leave = [
				_key(0.0, w.work + Vector2(0, 2), Pose.IDLE, UP),
				_key(0.25, w.stand2, WALK),
				_key(0.38, w.stand2, Pose.CARRY, side),
				_key(0.65, w.wait, CARRY_WALK),
				_key(0.78, w.wait, Pose.CARRY, Vector2(-m, 0)),
				_key(0.90, w.wait, Pose.IDLE, UP),
			],
		}
	var fw := Vector2(-10, 50)
	var fk := Vector2(0, 30)
	out[&"fueler"] = {
		work = [
			_key(0.0, fw, Pose.HOSE, UP),
			_key(0.40, fk, CARRY_WALK),
			_key(0.70, fk, Pose.HOSE, UP),
		],
		leave = [
			_key(0.0, fk, Pose.HOSE, UP),
			_key(0.15, fk, Pose.HOSE, UP),
			_key(0.50, fw, CARRY_WALK),
			_key(0.60, fw, Pose.HOSE, UP),
		],
	}
	var nw := Vector2(-66, 50)
	var nv := Vector2(-58, 24)
	var nk := Vector2(-50, 0)
	out[&"nitro"] = {
		work = [
			_key(0.0, nw, Pose.CARRY, UP),
			_key(0.30, nv, CARRY_WALK),
			_key(0.50, nk, CARRY_WALK),
			_key(0.65, nk, Pose.CARRY, UP),
			_key(1.05, nk, Pose.CARRY, RIGHT),
			_key(1.20, nk, Pose.CARRY, DOWN),
			_key(1.35, nk, Pose.CARRY, UP),
			_key(1.75, nk, Pose.CARRY, RIGHT),
			_key(1.90, nk, Pose.CARRY, DOWN),
			_key(2.05, nk, Pose.IDLE, RIGHT),
		],
		leave = [
			_key(0.0, nk, Pose.CARRY, RIGHT),
			_key(0.30, nv, CARRY_WALK),
			_key(0.60, nw, CARRY_WALK),
			_key(0.75, nw, Pose.CARRY, LEFT),
			_key(0.85, nw, Pose.IDLE, UP),
		],
	}
	return out


## Pontos de cada mecânico de pneu (a dianteira espelha a traseira).
static func _tire_spots(wheel: StringName) -> Dictionary:
	var m := -1.0 if wheel == &"rear" else 1.0
	return {
		wait = Vector2(38 * m, 50),
		stand = Vector2(40 * m, 33),
		stand2 = Vector2(40 * m, 41),
		work = Vector2(20 * m, 29),
		new_spot = Vector2(48 * m, 33),
		old_spot = Vector2(48 * m, 41),
		sidewalk = Vector2(46 * m, 52),
	}


static func _last(track: Array) -> Dictionary:
	return track[track.size() - 1]


## Posição, pose e direção na trilha `track` no instante `t` (antes da primeira chave fica
## em `start`).
static func _eval(track: Array, t: float, start: Vector2) -> Dictionary:
	var prev_t := 0.0
	var prev_pos := start
	for k: Dictionary in track:
		if t <= k.t:
			var span := maxf(k.t - prev_t, 1e-6)
			var u := clampf((t - prev_t) / span, 0.0, 1.0)
			var pos: Vector2 = prev_pos.lerp(k.pos, u)
			var move: Vector2 = k.pos - prev_pos
			var face: Vector2 = k.face
			if face == Vector2.ZERO:
				face = _axis(move) if move.length() > 0.5 else UP
			return {pos = pos.round(), pose = _frame(k.pose, t), facing = face}
		prev_t = k.t
		prev_pos = k.pos
	var last := _last(track)
	return {pos = (last.pos as Vector2).round(), pose = _frame(last.pose, t), facing = last.face if last.face != Vector2.ZERO else UP}


## A direção principal (das 4) de um deslocamento.
static func _axis(v: Vector2) -> Vector2:
	if absf(v.x) > absf(v.y):
		return RIGHT if v.x > 0.0 else LEFT
	return DOWN if v.y > 0.0 else UP


static func _frame(pose: int, t: float) -> int:
	var alt := int(t / STRIDE_S) % 2 == 0
	match pose:
		WALK:
			return Pose.WALK_A if alt else Pose.WALK_B
		CARRY_WALK:
			return Pose.CARRY_WALK_A if alt else Pose.CARRY_WALK_B
		GUN:
			return Pose.GUN_A if int(t / (STRIDE_S * 0.5)) % 2 == 0 else Pose.GUN_B
	return pose


# --- itens --------------------------------------------------------------------------------
# Um item vai de um lugar a outro dentro de um intervalo (lerp), e entre os intervalos fica
# onde está ou na mão de quem o segura.

static func _between(a: Vector2, b: Vector2, t: float, t0: float, t1: float) -> Vector2:
	return a.lerp(b, clampf((t - t0) / maxf(t1 - t0, 1e-6), 0.0, 1.0)).round()


static func _tire_items(out: Dictionary, wheel: StringName, stop_s: float, leave_s: float) -> void:
	var w := _tire_spots(wheel)
	var a: Dictionary = out.actors[wheel]
	var h := hands(a)
	var wheel_pos := WHEEL_REAR if wheel == &"rear" else WHEEL_FRONT
	var new_item := {pos = wheel_pos, visible = false}
	var old_item := {pos = wheel_pos, visible = false}
	var t := stop_s - float(LAG[wheel])
	if leave_s >= 0.0:
		# pneu novo montado; o velho vai do chão para a mão e para a calçada
		if leave_s < 0.25:
			old_item = {pos = w.old_spot, visible = true}
		elif leave_s < 0.65:
			old_item = {pos = _between(w.old_spot, h, leave_s, 0.25, 0.38) if leave_s < 0.38 else h, visible = true}
		else:
			old_item = {pos = _between(h, w.sidewalk, leave_s, 0.65, 0.78), visible = true}
	elif t < 0.0:
		new_item = {pos = h, visible = true}
	elif t < 0.55:
		new_item = {pos = h if t < 0.40 else _between(h, w.new_spot, t, 0.40, 0.55), visible = true}
	elif t < 1.20:
		new_item = {pos = w.new_spot, visible = true}
	elif t < 2.55:
		out.car_tires[wheel] = false
		# velho: da roda para a mão, para o chão; novo: do chão para a mão, para a roda
		if t < 1.45:
			old_item = {pos = _between(wheel_pos, h, t, 1.20, 1.45), visible = true}
		elif t < 1.82:
			old_item = {pos = h if t < 1.70 else _between(h, w.old_spot, t, 1.70, 1.82), visible = true}
		else:
			old_item = {pos = w.old_spot, visible = true}
		if t < 1.97:
			new_item = {pos = w.new_spot, visible = true}
		elif t < 2.35:
			new_item = {pos = _between(w.new_spot, h, t, 1.97, 2.10) if t < 2.10 else h, visible = true}
		else:
			new_item = {pos = _between(h, wheel_pos, t, 2.35, 2.55), visible = true}
	else:
		old_item = {pos = w.old_spot, visible = true}
	out.items[&"tire_new_" + wheel] = new_item
	out.items[&"tire_old_" + wheel] = old_item


static func _fuel_items(out: Dictionary, stop_s: float, leave_s: float) -> void:
	var a: Dictionary = out.actors[&"fueler"]
	var h := hands(a)
	var t := stop_s - float(LAG[&"fueler"])
	var nozzle := h
	if leave_s >= 0.0:
		nozzle = _between(FILLER, h, leave_s, 0.0, 0.15)
	elif t >= 0.40:
		nozzle = _between(h, FILLER, t, 0.40, 0.70)
		out.nozzle_in = t >= 0.70
		if out.nozzle_in:
			out.flow = fposmod(t - 0.70, 0.5) / 0.5
	out.items[&"nozzle"] = {pos = nozzle, visible = true}


static func _bottle_items(out: Dictionary, stop_s: float, leave_s: float) -> void:
	var a: Dictionary = out.actors[&"nitro"]
	var h := hands(a)
	var nk := Vector2(-50, 0)
	var new_spot := nk + UP * 14.0
	var old_spot := nk + DOWN * 14.0
	var new_item := {pos = h, visible = true}
	var old_item := {pos = HATCH, visible = false}
	var t := stop_s - float(LAG[&"nitro"])
	if leave_s >= 0.0:
		new_item = {pos = HATCH, visible = false}
		old_item = {pos = h if leave_s < 0.60 else _between(h, RACK_SLOT, leave_s, 0.60, 0.75), visible = true}
	elif t >= 0.50:
		new_item = {pos = _between(h, new_spot, t, 0.50, 0.65), visible = true}
		if t >= 0.65:
			old_item = {pos = _between(HATCH, h, t, 0.65, 1.05), visible = true}
		if t >= 1.05:
			old_item = {pos = _between(h, old_spot, t, 1.05, 1.20) if t < 1.20 else old_spot, visible = true}
		if t >= 1.20:
			new_item = {pos = _between(new_spot, h, t, 1.20, 1.35) if t < 1.35 else h, visible = true}
		if t >= 1.35:
			var p := _between(h, HATCH, t, 1.35, 1.75)
			new_item = {pos = p, visible = t < 1.75}
		if t >= 1.75:
			old_item = {pos = _between(old_spot, h, t, 1.75, 1.90) if t < 1.90 else h, visible = true}
	out.items[&"bottle_new"] = new_item
	out.items[&"bottle_old"] = old_item

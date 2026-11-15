class_name PitCrew
extends RefCounted
## Coreografia da equipe de boxes: função pura do tempo desde que o carro parou (`stop_s`,
## negativo = ainda chegando) e desde que ele começou a sair (`leave_s`, negativo = não
## saiu). Só visual: parada, combustível, saída e recarga do nitro são do simulador.
## Coordenadas em px relativas ao meio do carro parado na marca, vista de cima, frente para
## a direita; o lado esquerdo do carro fica para o alto. A calçada do box fica de y 38 para
## baixo; a mesa das garrafas de nitro fica na calçada, atrás do carro.
##
## Uma vez por parada, sem repetir:
## - pneus (4 mecânicos, um por roda, dos dois lados do carro): esperam ao lado do box com o
##   pneu novo já no chão; soltam a roda, tiram o velho (o carro fica sem aquele pneu) e o
##   largam, pegam o novo, montam e apertam; na saída levam o velho para onde estava o novo;
## - combustível: o frentista sai do galão com o bico, encaixa no bocal e o combustível corre
##   pela mangueira até o tanque encher; na saída tira o bico e volta;
## - nitro (só se o carro vai recarregar): pega uma garrafa cheia na mesa, deixa no chão,
##   puxa a vazia de baixo da traseira, encaixa a cheia e leva a vazia de volta para o lugar
##   dela na mesa. Se o carro sair antes da troca, devolve a cheia.
## Ninguém fica na faixa do carro chegando nem na frente dele saindo. Se o carro sair antes
## do fim do trabalho, a equipe parte do estado "pronto" (corte).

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
## Fila dos mecânicos de pneu: tanto além da lateral do carro.
const ROW_GAP := 9.0
## Saída do galão (na calçada) e onde ficam o frentista e o mecânico do nitro esperando.
const CAN_OUTLET := Vector2(-24, 46)
const FUELER_WAIT := Vector2(-10, 50)
const NITRO_WAIT := Vector2(-56, 50)
## Rodas, na ordem do CarSheet.top_wheels, e o bit de cada uma no quadro do carro.
const WHEELS: Array[StringName] = [&"rl", &"rr", &"fl", &"fr"]
const WHEEL_BITS := {&"rl": 1, &"rr": 2, &"fl": 4, &"fr": 8}
## Atraso de cada um em relação à parada (s): a equipe não se mexe toda junta.
const LAG := {&"rl": 0.0, &"rr": 0.05, &"fl": 0.1, &"fr": 0.15, &"fueler": 0.1, &"nitro": 0.1}
## Quando a garrafa cheia termina de entrar no carro (s depois da parada, com o atraso).
const NITRO_INSTALLED_S := 2.05

## Meia largura e meia altura do carro de cima e o centro de cada roda (relativos ao meio).
var half := Vector2(30, 20)
var wheels := PackedVector2Array([Vector2(-20, -13), Vector2(-20, 13), Vector2(15, -13), Vector2(15, 13)])
## O carro vai recarregar o nitro nesta parada, e de qual lugar da mesa sai a garrafa.
var swap_nitro := true
var slot := Vector2(-74, 47)
## Onde o frentista e o mecânico do nitro esperam (padrão: o pit atual; o pit HD do experimento
## os põe junto da bomba e da mesa pintadas no painel). Os tempos não mudam.
var fueler_wait := FUELER_WAIT
var nitro_wait := NITRO_WAIT


func _init(car_half: Vector2 = Vector2(30, 20), wheel_centers: PackedVector2Array = PackedVector2Array(),
		nitro_swap: bool = true, nitro_slot: Vector2 = Vector2(-74, 47)) -> void:
	half = car_half
	if wheel_centers.size() == 4:
		wheels = wheel_centers
	swap_nitro = nitro_swap
	slot = nitro_slot


## Bocal de combustível (lado de baixo do carro, entre as rodas) e a portinhola do nitro
## (sob a traseira).
func filler() -> Vector2:
	return Vector2(roundf((wheels[1].x + wheels[3].x) / 2.0), half.y - 1.0)


func hatch() -> Vector2:
	return Vector2(-half.x + 6.0, 0.0)


## Estado da equipe: `actors[nome] = {name, pos, pose (Pose), facing}`,
## `items[nome] = {pos, visible}`, `car_tires[roda]` (pneu montado), `nozzle_in` (bico no
## bocal), `flow` (fase 0..1 do combustível correndo na mangueira, ou -1) e `flow_s` (há quanto
## tempo ele corre, ou -1). `swapped`: o
## simulador já recarregou o nitro nesta parada (decide o que o mecânico leva de volta).
func state(stop_s: float, leave_s: float, swapped: bool = true) -> Dictionary:
	var out := {actors = {}, items = {}, car_tires = {}, nozzle_in = false, flow = -1.0, flow_s = -1.0}
	var tracks := _tracks(swapped)
	for actor: StringName in tracks:
		var work: Array = tracks[actor].work
		var t := stop_s - float(LAG[actor])
		var a: Dictionary
		if leave_s >= 0.0:
			a = _eval(tracks[actor].leave, leave_s, _last(work).pos)
		else:
			a = _eval(work, maxf(t, 0.0) if stop_s >= 0.0 else 0.0, work[0].pos)
		a.name = String(actor)
		out.actors[actor] = a
	for i in WHEELS.size():
		_tire_items(out, i, stop_s, leave_s)
	_fuel_items(out, stop_s, leave_s)
	_bottle_items(out, stop_s, leave_s, swapped)
	return out


## Onde ficam as mãos de um mecânico.
static func hands(a: Dictionary) -> Vector2:
	return a.pos + a.facing * REACH


## Mangueira deitada no chão, do galão ao bico: uma curva (bezier) que cede para baixo.
static func hose_points(from: Vector2, to: Vector2, count: int = 12) -> PackedVector2Array:
	var ctrl := (from + to) / 2.0 + Vector2(-8.0, 10.0)
	var pts := PackedVector2Array()
	for k in count + 1:
		var u := float(k) / count
		pts.append((from * (1.0 - u) * (1.0 - u) + ctrl * 2.0 * u * (1.0 - u) + to * u * u).round())
	return pts


# --- trilhas dos mecânicos ----------------------------------------------------------------
# Cada chave: até `t` (s) o mecânico vai do ponto anterior a `pos`, na pose `pose`, virado
# para `face` (zero = para onde anda). A primeira chave é o ponto de partida.

static func _key(t: float, pos: Vector2, pose: int, face: Vector2 = Vector2.ZERO) -> Dictionary:
	return {t = t, pos = pos, pose = pose, face = face}


## Pontos de um mecânico de pneu: onde trabalha, onde espera (ao lado do box), onde fica o
## pneu novo e onde larga o velho; `edge` = onde o pneu encaixa no carro.
func _tire_spots(i: int) -> Dictionary:
	var w := wheels[i]
	var sy := signf(w.y)
	var mx := -1.0 if i < 2 else 1.0
	var row := sy * (half.y + ROW_GAP)
	return {
		work = Vector2(roundf(w.x), row),
		stand = Vector2(roundf(w.x + 16.0 * mx), row),
		drop_stand = Vector2(roundf(w.x + 9.0 * mx), row),
		new_spot = Vector2(roundf(w.x + 27.0 * mx), row + sy * 3.0),
		old_spot = Vector2(roundf(w.x + 10.0 * mx), row + sy * 6.0),
		edge = Vector2(roundf(w.x), sy * (half.y - 2.0)),
		to_car = Vector2(0, -sy),
		out = Vector2(mx, 0),
	}


func _tracks(swapped: bool) -> Dictionary:
	var out := {}
	for i in WHEELS.size():
		var w := _tire_spots(i)
		out[WHEELS[i]] = {
			work = [
				_key(0.0, w.stand, Pose.IDLE, w.to_car),
				_key(0.20, w.work, WALK),
				_key(0.60, w.work, GUN, w.to_car),
				_key(0.85, w.work, Pose.CARRY, w.to_car),
				_key(1.00, w.work, Pose.CARRY, w.out),
				_key(1.20, w.stand, WALK),
				_key(1.33, w.stand, Pose.CARRY, w.out),
				_key(1.53, w.work, CARRY_WALK, w.to_car),
				_key(1.73, w.work, Pose.CARRY, w.to_car),
				_key(2.13, w.work, GUN, w.to_car),
				_key(2.25, w.work - w.to_car * 2.0, Pose.IDLE, w.to_car),
			],
			leave = [
				_key(0.0, w.work - w.to_car * 2.0, Pose.IDLE, w.to_car),
				_key(0.20, w.drop_stand, WALK),
				_key(0.32, w.drop_stand, Pose.CARRY, -w.to_car),
				_key(0.55, w.stand, CARRY_WALK),
				_key(0.67, w.stand, Pose.CARRY, w.out),
				_key(0.80, w.stand, Pose.IDLE, w.to_car),
			],
		}
	var fk := Vector2(filler().x, half.y + ROW_GAP)
	out[&"fueler"] = {
		work = [
			_key(0.0, fueler_wait, Pose.HOSE, UP),
			_key(0.40, fk, CARRY_WALK),
			_key(0.70, fk, Pose.HOSE, UP),
		],
		leave = [
			_key(0.0, fk, Pose.HOSE, UP),
			_key(0.15, fk, Pose.HOSE, UP),
			_key(0.50, fueler_wait, CARRY_WALK),
			_key(0.60, fueler_wait, Pose.HOSE, UP),
		],
	}
	var nk := Vector2(-half.x - 12.0, 0.0)
	var nv := Vector2(-half.x - 28.0, 20.0)
	if not swap_nitro:
		out[&"nitro"] = {work = [_key(0.0, nitro_wait, Pose.IDLE, UP)], leave = [_key(0.0, nitro_wait, Pose.IDLE, UP)]}
		return out
	out[&"nitro"] = {
		work = [
			_key(0.0, nitro_wait, Pose.IDLE, LEFT),
			_key(0.15, nitro_wait, Pose.CARRY, LEFT),
			_key(0.45, nv, CARRY_WALK),
			_key(0.70, nk, CARRY_WALK),
			_key(0.85, nk, Pose.CARRY, UP),
			_key(1.25, nk, Pose.CARRY, RIGHT),
			_key(1.40, nk, Pose.CARRY, DOWN),
			_key(1.55, nk, Pose.CARRY, UP),
			_key(1.95, nk, Pose.CARRY, RIGHT),
			_key(2.10, nk, Pose.CARRY, DOWN),
			_key(2.20, nk, Pose.CARRY, RIGHT),
		],
		leave = [
			_key(0.0, nk, Pose.CARRY, RIGHT),
			_key(0.25, nv, CARRY_WALK),
			_key(0.55, nitro_wait, CARRY_WALK),
			_key(0.70, nitro_wait, Pose.CARRY, LEFT),
			_key(0.80, nitro_wait, Pose.IDLE, UP),
		],
	}
	return out


static func _last(track: Array) -> Dictionary:
	return track[track.size() - 1]


## Posição, pose e direção na trilha `track` no instante `t` (antes da primeira chave fica
## em `start`).
static func _eval(track: Array, t: float, start: Vector2) -> Dictionary:
	var prev_t := 0.0
	var prev_pos := start
	for k: Dictionary in track:
		if t <= k.t:
			var u := clampf((t - prev_t) / maxf(k.t - prev_t, 1e-6), 0.0, 1.0)
			var move: Vector2 = k.pos - prev_pos
			var face: Vector2 = k.face
			if face == Vector2.ZERO:
				face = _axis(move) if move.length() > 0.5 else UP
			return {pos = prev_pos.lerp(k.pos, u).round(), pose = _frame(k.pose, t), facing = face}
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
# Um item vai de um lugar a outro dentro de um intervalo (lerp) e, fora dos intervalos, fica
# onde está ou na mão de quem o segura.

static func _between(a: Vector2, b: Vector2, t: float, t0: float, t1: float) -> Vector2:
	return a.lerp(b, clampf((t - t0) / maxf(t1 - t0, 1e-6), 0.0, 1.0)).round()


func _tire_items(out: Dictionary, i: int, stop_s: float, leave_s: float) -> void:
	var wheel := WHEELS[i]
	var w := _tire_spots(i)
	var h := hands(out.actors[wheel])
	var new_item := {pos = w.new_spot, visible = true}
	var old_item := {pos = w.edge, visible = false}
	var on_car := true
	var t := stop_s - float(LAG[wheel])
	if leave_s >= 0.0:
		new_item = {pos = w.edge, visible = false}
		if leave_s < 0.20:
			old_item = {pos = w.old_spot, visible = true}
		elif leave_s < 0.55:
			old_item = {pos = _between(w.old_spot, h, leave_s, 0.20, 0.32) if leave_s < 0.32 else h, visible = true}
		else:
			old_item = {pos = _between(h, w.new_spot, leave_s, 0.55, 0.67), visible = true}
	elif stop_s >= 0.0 and t >= 0.60:
		if t < 1.73:
			on_car = false
		# velho: da roda para a mão, para o chão
		if t < 0.85:
			old_item = {pos = _between(w.edge, h, t, 0.60, 0.85), visible = true}
		elif t < 1.00:
			old_item = {pos = _between(h, w.old_spot, t, 0.85, 1.00), visible = true}
		else:
			old_item = {pos = w.old_spot, visible = true}
		# novo: do chão para a mão, para a roda
		if t >= 1.20 and t < 1.53:
			new_item = {pos = _between(w.new_spot, h, t, 1.20, 1.33), visible = true}
		elif t >= 1.53:
			new_item = {pos = _between(h, w.edge, t, 1.53, 1.73), visible = t < 1.73}
	out.car_tires[wheel] = on_car
	out.items[&"tire_new_" + wheel] = new_item
	out.items[&"tire_old_" + wheel] = old_item


func _fuel_items(out: Dictionary, stop_s: float, leave_s: float) -> void:
	var h := hands(out.actors[&"fueler"])
	var t := stop_s - float(LAG[&"fueler"])
	var nozzle := h
	if leave_s >= 0.0:
		nozzle = _between(filler(), h, leave_s, 0.0, 0.15)
	elif stop_s >= 0.0 and t >= 0.40:
		nozzle = _between(h, filler(), t, 0.40, 0.70)
		out.nozzle_in = t >= 0.70
		if out.nozzle_in:
			out.flow = fposmod(t - 0.70, 0.5) / 0.5
			out.flow_s = t - 0.70
	out.items[&"nozzle"] = {pos = nozzle, visible = true}


func _bottle_items(out: Dictionary, stop_s: float, leave_s: float, swapped: bool) -> void:
	var h := hands(out.actors[&"nitro"])
	var nk := Vector2(-half.x - 12.0, 0.0)
	var new_spot := nk + UP * 13.0
	var old_spot := nk + DOWN * 13.0
	var hatch_pos := hatch()
	# a cheia começa na mesa; a vazia está dentro do carro
	var new_item := {pos = slot, visible = true}
	var old_item := {pos = hatch_pos, visible = false}
	if not swap_nitro:
		out.items[&"bottle_new"] = {pos = slot, visible = false}
		out.items[&"bottle_old"] = old_item
		return
	var t := stop_s - float(LAG[&"nitro"])
	if leave_s >= 0.0:
		var held := {pos = h if leave_s < 0.55 else _between(h, slot, leave_s, 0.55, 0.70), visible = true}
		if swapped:
			new_item = {pos = hatch_pos, visible = false}
			old_item = held
		else:
			new_item = held
	elif stop_s >= 0.0:
		if t < 0.15:
			new_item = {pos = _between(slot, h, t, 0.0, 0.15), visible = true}
		elif t < 0.70:
			new_item = {pos = h, visible = true}
		elif t < 1.40:
			new_item = {pos = _between(h, new_spot, t, 0.70, 0.85), visible = true}
		elif t < 1.55:
			new_item = {pos = _between(new_spot, h, t, 1.40, 1.55), visible = true}
		else:
			new_item = {pos = _between(h, hatch_pos, t, 1.55, 1.95), visible = t < 1.95}
		if t >= 0.85:
			if t < 1.25:
				old_item = {pos = _between(hatch_pos, h, t, 0.85, 1.25), visible = true}
			elif t < 1.95:
				old_item = {pos = _between(h, old_spot, t, 1.25, 1.40) if t < 1.40 else old_spot, visible = true}
			else:
				old_item = {pos = _between(old_spot, h, t, 1.95, 2.10) if t < 2.10 else h, visible = true}
	out.items[&"bottle_new"] = new_item
	out.items[&"bottle_old"] = old_item

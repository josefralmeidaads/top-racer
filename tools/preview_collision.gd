extends SceneTree
## Prévia das batidas entre carros (não entra no jogo): a corrida normal (o jogador no piloto
## que a linha de comando pedir) e, a cada batida entre carros, uma linha com o quadro, quem
## bateu em quem, a distância (eixo a eixo, em m), o lado (em meias-pistas e em px na metade
## de cima) e as velocidades antes/depois. Uso (com o clipe, para ver os quadros):
## bash tools/wsl/clipe.sh /tmp/batidas.mp4 1800 -s res://tools/preview_collision.gd -- --autopilot=0.2
## `--autopilot=<x>`: piloto simples numa linha fixa (não desvia: bate de verdade);
## `--autopilot`: o piloto da IA (desvia).

var race: Node
var frame := 0
var _speeds := PackedFloat32Array()
var _hits: Array[int] = []


func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	root.add_child(race)


func _process(_delta: float) -> bool:
	frame += 1
	var sim: RaceSimulator = race.simulator()
	if sim == null:
		return false
	if _speeds.is_empty():
		sim.collision.connect(func(i: int, kind: StringName) -> void:
			if kind == RaceSimulator.CAR_HIT:
				_hits.append(i))
	if not _hits.is_empty():
		_report(sim)
		_hits.clear()
	_speeds.resize(sim.car_count())
	for i in sim.car_count():
		_speeds[i] = sim.get_car_state(i).speed_kmh
	return false


func _report(sim: RaceSimulator) -> void:
	var view: RoadView = race.get_node("TopView/SubViewport/RoadView")
	var px := view.px_per_half_width(view.settings.car_distance_m)
	var done := {}
	for i in _hits:
		if done.has(i):
			continue
		var a := sim.get_car_state(i)
		var best := -1
		var best_d := INF
		for j in sim.car_count():
			if j == i:
				continue
			var b := sim.get_car_state(j)
			var d := absf(b.track_z_m - a.track_z_m) + absf(b.x - a.x)
			if d < best_d:
				best_d = d
				best = j
		var b := sim.get_car_state(best)
		done[i] = true
		done[best] = true
		var rear := a if a.track_z_m <= b.track_z_m else b
		var front := b if rear == a else a
		var ri := i if rear == a else best
		var fi := best if rear == a else i
		var tag := "JOGADOR" if ri == 0 or fi == 0 else "ia×ia"
		print("f=%d %s atrás=%d(%s) frente=%d(%s) dz=%.2f m dx=%.3f (%.0f px) atrás %.0f→%.0f frente %.0f→%.0f km/h" % [
			frame, tag, ri, rear.driver_name, fi, front.driver_name,
			front.track_z_m - rear.track_z_m, absf(front.x - rear.x), absf(front.x - rear.x) * px,
			_speeds[ri] if ri < _speeds.size() else 0.0, rear.speed_kmh,
			_speeds[fi] if fi < _speeds.size() else 0.0, front.speed_kmh])

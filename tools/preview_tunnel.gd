extends SceneTree
## Prévia do túnel (pistas/08; não entra no jogo): a corrida do Rio começa com os carros já
## andando um trecho antes da boca do túnel, para o clipe passar pela encosta, por dentro e pela
## saída sem gravar a volta inteira. O resto é a corrida normal (use `--autopilot`).
## Uso: godot --path . --fixed-fps 60 --quit-after 900 -s res://tools/preview_tunnel.gd --
##        --track=rio --autopilot [--weather=noite] [--before=250] [--kmh=170]
## `--before` = metros antes da boca (padrão 250); `--kmh` = velocidade da largada (170).

var race: Node
var placed := false


func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	root.add_child(race)


func _process(_delta: float) -> bool:
	if placed or race.simulator() == null:
		return false
	placed = true
	var before := _num("before", 250.0)
	var kmh := _num("kmh", 170.0)
	var entry := float(RioTrack.TUNNEL.x) * TrackData.SEGMENT_LENGTH_M
	var sim: RaceSimulator = race.simulator()
	# o jogador e o rival lado a lado, o resto do pelotão espalhado à frente e atrás
	for i in sim.car_count():
		var car := sim.get_car_state(i)
		var z := entry - before + (0.0 if i < 2 else (i - 1) * 18.0 - 120.0)
		car.track_z_m = z
		car.prev_track_z_m = z
		car.speed_kmh = kmh
		car.gear = 5
	return false


func _num(key: String, fallback: float) -> float:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1).to_float()
	return fallback

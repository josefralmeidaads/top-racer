extends SceneTree
## Prévia da chegada (ticket 09; não entra no jogo): depois de 6 s de corrida, leva o
## jogador e o rival ao fim da 2ª volta (o pelotão fica para trás): aviso de última volta,
## chegada, a câmera segue alguns segundos e "FIM DE CORRIDA". Uso:
## godot --path . -s res://tools/preview_finish.gd -- [--weather=<clima>]

const JUMP_FRAME := 360
## Distância antes de completar a 2ª volta.
const BEFORE_LINE_M := 120.0

var race: Node
var frame := 0

func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	race.autopilot = true
	root.add_child(race)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == JUMP_FRAME:
		var sim: RaceSimulator = race.simulator()
		var lap_m := LasVegasTrack.build().length_m()
		for i in [RaceSimulator.PLAYER_INDEX, RaceSimulator.RIVAL_INDEX]:
			var car := sim.get_car_state(i)
			car.laps_done = 1
			car.track_z_m = 2.0 * lap_m - BEFORE_LINE_M - (0.0 if i == 0 else 40.0)
			car.speed_kmh = 190.0
	return false

extends SceneTree
## Roteiro de prévia do ticket 08 (não entra no jogo): o rival chega à reta dos boxes com
## pouco combustível; a IA dele mira o pit lane, para, reabastece e volta. O jogador vai
## logo atrás com o piloto da IA. Uso:
## godot --path . -s res://tools/preview_rival_pit.gd -- --weather=<clima>

const START_SEGMENT := 220
const START_KMH := 190.0
const RIVAL_FUEL := 3000.0
## Espera o pelotão sair do grid (que fica na reta de chegada) antes de levar o rival.
const TRIGGER_FRAME := 480

var race: Node
var frame := 0

func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	race.autopilot = true
	root.add_child(race)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == TRIGGER_FRAME:
		var sim: RaceSimulator = race.simulator()
		var rival := sim.get_car_state(RaceSimulator.RIVAL_INDEX)
		var player := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		rival.track_z_m = START_SEGMENT * TrackData.SEGMENT_LENGTH_M
		rival.speed_kmh = START_KMH
		rival.fuel = RIVAL_FUEL
		rival.x = 0.3
		player.track_z_m = rival.track_z_m - 25.0
		player.speed_kmh = START_KMH
		player.x = 0.0
	if OS.get_cmdline_user_args().has("--trace") and frame % 30 == 0:
		var r: CarState = race.simulator().get_car_state(RaceSimulator.RIVAL_INDEX)
		print("f=%d z=%.0f x=%.2f v=%d pit=%d comb=%d" % [frame, r.track_z_m, r.x, r.speed_kmh, r.pit, r.fuel])
	return false

extends SceneTree
## Roteiro de prévia (não entra no jogo): dirige pelas ações do Input Map, freia e solta
## nitro em quadros marcados. Uso: godot --path . -s res://tools/preview_drive.gd -- --car=x --weather=y

var race: Node
var pilot: Autopilot
var frame := 0
const BRAKES := [[420, 470], [760, 800], [1050, 1110]]
const NITROS := [520, 900]

func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	# sozinho na pista (ticket 08): a prévia compara carros e climas, sem o pelotão
	race.field_size = 1
	root.add_child(race)

func _process(_delta: float) -> bool:
	frame += 1
	if pilot == null:
		pilot = Autopilot.new(LasVegasTrack.build(), race.tuning)
	var car: CarState = race.simulator().get_car_state(0)
	var cmd := pilot.drive(car)
	var braking := false
	for b in BRAKES:
		braking = braking or (frame >= b[0] and frame < b[1])
	_hold("brake", braking)
	_hold("accelerate", not braking)
	_hold("nitro", frame in NITROS or (frame - 1) in NITROS)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if cmd.steer > 0.0:
		Input.action_press("steer_right", cmd.steer)
	elif cmd.steer < 0.0:
		Input.action_press("steer_left", -cmd.steer)
	return false

func _hold(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

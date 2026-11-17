extends SceneTree
## Prévia da troca de carro (F5, pedido do usuário de 2026-11-17; não entra no jogo): abre a
## corrida como cena principal (como o jogo), acelera e aperta a ação `car_next` a cada
## `--every` quadros (150): a corrida recomeça com o próximo carro, mesma pista e clima.
## Uso: bash tools/wsl/clipe.sh /tmp/f5.mp4 700 -s res://tools/preview_car_switch.gd -- --track=rio --weather=noite

var frame := 0


func _initialize() -> void:
	change_scene_to_file.call_deferred("res://scenes/race.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	Input.action_press("accelerate")
	var every := 150
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--every="):
			every = a.get_slice("=", 1).to_int()
	if frame % every == 0 and InputMap.has_action(RaceScene.CAR_NEXT_ACTION):
		var ev := InputEventAction.new()
		ev.action = RaceScene.CAR_NEXT_ACTION
		ev.pressed = true
		Input.parse_input_event(ev)
		var up := InputEventAction.new()
		up.action = RaceScene.CAR_NEXT_ACTION
		up.pressed = false
		Input.parse_input_event(up)
	return false

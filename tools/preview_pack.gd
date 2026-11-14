extends SceneTree
## Prévia do pelotão (ticket 08; não entra no jogo): a corrida com o jogador no piloto da
## IA; anota os quadros em que algum carro do pelotão está recortado por um objeto de
## beira mais perto (ordem de desenho) e quantas luzes do pelotão aparecem. Uso:
## godot --path . -s res://tools/preview_pack.gd -- [--weather=noite] [--trace] [--no-occlusion]
## (`--no-occlusion` desliga o recorte, para comparar antes/depois; `--cutters` anota os
## objetos que recortaram cada carro; `--snap=1218,1259` salva esses quadros em user://)

var race: Node
var frame := 0

func _initialize() -> void:
	race = load("res://scenes/race.tscn").instantiate()
	race.autopilot = true
	root.add_child(race)
	if OS.get_cmdline_user_args().has("--cutters"):
		for half in ["TopView", "BottomView"]:
			(race.get_node("%s/SubViewport/RoadView/CarLayer/Opponents" % half) as RoadsideRenderer).record_cutters = true
	if OS.get_cmdline_user_args().has("--no-occlusion"):
		for half in ["TopView", "BottomView"]:
			race.get_node("%s/SubViewport/RoadView" % half).pack_occlusion = false

func _process(_delta: float) -> bool:
	frame += 1
	# --snap=1217,1258: salva a metade de cima desses quadros (o que já foi desenhado: o
	# quadro anterior) em user://snap_<quadro>.png, para comparar de perto
	var snap := _arg("snap")
	if not snap.is_empty() and (snap.split(",") as Array).has(str(frame)):
		var tag := "_sem_recorte" if OS.get_cmdline_user_args().has("--no-occlusion") else ""
		race.get_node("TopView/SubViewport").get_texture().get_image().save_png("user://snap_%d%s.png" % [frame, tag])
	if OS.get_cmdline_user_args().has("--trace"):
		for half in ["TopView", "BottomView"]:
			var view: RoadView = race.get_node("%s/SubViewport/RoadView" % half)
			var pack := view.get_node("CarLayer/Opponents") as RoadsideRenderer
			if pack.masked_count() > 0:
				var r := pack.last_masked_rect()
				print("f=%d %s recortados=%d em %d %d %d %d luzes=%s" % [frame, half, pack.masked_count(), r.position.x, r.position.y, r.size.x, r.size.y, view.pack_lights()])
				if OS.get_cmdline_user_args().has("--cutters"):
					print("   ", pack.last_cutters())

	return false


static func _arg(name: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.trim_prefix("--%s=" % name)
	return ""

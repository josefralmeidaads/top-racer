extends SceneTree
## Gera a arte da identidade HD (experimento) em assets/sprites/hd/: folhas dos carros
## (vista de trás, de longe, de cima e sombra) e os efeitos (halo, chama, reflexo).
## Depois: --import e tools/art/make_hd_sheets.gd (tools/art/generate_hd.sh faz tudo).
## A arte original (assets/sprites/cars, pit, particles) não é tocada.

const HD := preload("res://tools/art/car_hd.gd")
const Car := preload("res://tools/art/car_art.gd")
const PitHD := preload("res://tools/art/pit_art_hd.gd")
const OUT := "res://assets/sprites/hd/"


func _init() -> void:
	for d in ["cars", "pit", "particles"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + d))
	var ps := HD.HD_PX
	for id: StringName in HD.HD_IDS:
		var t := Time.get_ticks_msec()
		HD.rear_sheet(id, ps, HD.HD_FRAME, HD.HD_ANCHOR).save_png(OUT + "cars/%s_rear.png" % id)
		HD.far_sheet(id, ps, HD.HD_FRAME, HD.HD_ANCHOR, Car.FAR_SCALES).canvas.save_png(OUT + "cars/%s_far.png" % id)
		HD.top_sheet(id).save_png(OUT + "pit/car_top_%s.png" % id)
		HD.top_shadow(id).save_png(OUT + "pit/car_shadow_%s.png" % id)
		print("carro HD %s: %d ms" % [id, Time.get_ticks_msec() - t])
	HD.lamp_glow(ps).save_png(OUT + "particles/lamp_glow.png")
	var flames := PixelCanvas.new(roundi(20 * ps) * 4, roundi(18 * ps))
	for f in 4:
		flames.blit(HD.flame(f, ps), f * roundi(20 * ps), 0)
	flames.save_png(OUT + "particles/nitro_flame.png")
	HD.nitro_glow(ps).save_png(OUT + "particles/nitro_glow.png")
	print("efeitos HD ok")
	# pit: mesmos nomes da arte original (a cena troca o arquivo quando a identidade é HD)
	PitHD.ground().save_png(OUT + "pit/pit_ground.png")
	PitHD.crew().save_png(OUT + "pit/crew.png")
	PitHD.tire(false).save_png(OUT + "pit/loose_tire.png")
	PitHD.tire(true).save_png(OUT + "pit/loose_tire_studs.png")
	PitHD.lamp().save_png(OUT + "pit/pit_lamp.png")
	print("pit HD ok")
	quit()

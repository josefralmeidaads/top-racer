extends GutTest
## Pneu em movimento (pedido de 2026-11-14, comparado com o original no emulador, só o
## comportamento): a banda de rodagem tem linhas claras que descem pelo pneu em 3 fases, e
## a troca acelera com a velocidade (~0,28 troca/s por km/h no original: ~42/s a 150 km/h).

const P := preload("res://scripts/art/top_racer_palette.gd")
const CARS: Array[StringName] = [&"vermelho", &"branco", &"roxo", &"azul"]


func _frame(sheet: CarSheet, yaw: int, pitch: int, phase: int) -> Image:
	var img := sheet.texture.get_image()
	var c := sheet.coords(yaw, pitch, 0, phase)
	return img.get_region(Rect2i(c.x * sheet.frame_size.x, c.y * sheet.frame_size.y, sheet.frame_size.x, sheet.frame_size.y))


## Linhas (y) com a cor da linha da banda de rodagem dentro do pneu de trás esquerdo.
func _tread_rows(sheet: CarSheet, img: Image) -> Array[int]:
	var tire := sheet.origin + sheet.rear_tires_of(sheet.straight_yaw(), sheet.level_pitch())[0]
	var light := P.color(P.TREAD_LINE)
	var rows: Array[int] = []
	for y in range(int(tire.y) - 10, sheet.frame_size.y):
		for x in range(int(tire.x) - 2, int(tire.x) + 3):
			if img.get_pixel(x, y).is_equal_approx(light):
				rows.append(y)
				break
	return rows


func test_tres_fases_com_linhas_que_descem_pelo_pneu() -> void:
	for id in CARS:
		var sheet: CarSheet = load("res://resources/cars/%s.tres" % id)
		assert_eq(sheet.phase_count, 3, "%s: 3 fases do pneu" % id)
		var antes := _tread_rows(sheet, _frame(sheet, 2, 1, 0))
		assert_gt(antes.size(), 0, "%s: linha clara na banda de rodagem" % id)
		for phase in range(1, sheet.phase_count):
			var agora := _tread_rows(sheet, _frame(sheet, 2, 1, phase))
			assert_gt(agora.size(), 0, "%s fase %d: linha clara" % [id, phase])
			assert_ne(agora, antes, "%s fase %d: a linha mudou de lugar" % [id, phase])
			# descendo: cada linha da fase anterior aparece uma linha abaixo (ou some no chão)
			for y in antes:
				if y + 1 < sheet.origin.y:
					assert_has(agora, y + 1, "%s fase %d: a linha da fase anterior desceu 1 px" % [id, phase])
			antes = agora


func test_ritmo_do_pneu_como_o_original() -> void:
	var view: PlayerCarView = add_child_autofree(preload("res://scenes/player_car.tscn").instantiate())
	assert_eq(view.tread_rate(0.0), 0.0, "parado, não gira")
	assert_almost_eq(view.tread_rate(40.0), 0.28 * 40.0, 0.5, "~11 trocas/s a 40 km/h")
	assert_between(view.tread_rate(150.0), 35.0, 50.0, "~42 trocas/s a 150 km/h, como o original")
	assert_lt(view.tread_rate(300.0), 60.0, "abaixo de 1 troca por quadro: não parece girar para trás")


func test_pneu_gira_sempre_para_o_mesmo_lado() -> void:
	var view: PlayerCarView = add_child_autofree(preload("res://scenes/player_car.tscn").instantiate())
	var car := CarState.new()
	view.bind(car)
	var body: Sprite2D = view.get_node("Body")
	var n := view.sheet.phase_count
	for speed in [30.0, 200.0, 400.0]:
		car.speed_kmh = speed
		var antes := body.frame_coords.x % n
		var trocas := 0
		# olha cada quadro do jogo por meio segundo (o que o jogador vê)
		var fim := Time.get_ticks_msec() + 500
		while Time.get_ticks_msec() < fim:
			await wait_process_frames(1)
			var fase := body.frame_coords.x % n
			if fase != antes:
				trocas += 1
				assert_eq(fase, (antes + 1) % n, "%d km/h: fase seguinte, nunca para trás" % speed)
			antes = fase
		assert_gt(trocas, 0, "%d km/h: o pneu anda" % speed)

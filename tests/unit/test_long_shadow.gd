extends GutTest
## Pistas 02 (revisão do usuário): a sombra comprida da tarde não invade o asfalto, não
## treme e é mais realista — o sol baixo está à frente (o pôr do sol no horizonte), então a
## sombra deita no chão vindo na direção da câmera, seguindo a perspectiva da beira da pista,
## com o miolo escuro perto do pé e a ponta/borda no tom suave (penumbra).

const FULL := Rect2i(40, 30, 20, 40)
const FOOT_PX := Vector2i(46, 54)
const HORIZON := 20.0


func _rows(full: Rect2i = FULL, foot: Vector2i = FOOT_PX, stretch: float = 2.2, vanish: float = 128.0) -> PackedInt32Array:
	return RoadsideRenderer.long_shadow_rows(full, foot, stretch, vanish, HORIZON)


func test_deita_vindo_para_a_camera() -> void:
	var r := _rows()
	assert_gt(r.size(), 0)
	for i in range(0, r.size(), 4):
		assert_gte(r[i], FULL.end.y - 1, "começa no pé e desce na tela (vem para a câmera)")
	var last_y := r[r.size() - 4]
	assert_gt(last_y, FULL.end.y + 4, "comprida")


func test_mais_comprida_quanto_mais_baixo_o_sol_e_mais_alto_o_objeto() -> void:
	var curta := _rows(FULL, FOOT_PX, 1.6).size()
	var longa := _rows(FULL, FOOT_PX, 2.6).size()
	assert_gt(longa, curta, "sol mais baixo, sombra mais comprida")
	var baixo := _rows(Rect2i(40, 50, 20, 20), FOOT_PX, 2.2).size()
	assert_gt(_rows().size(), baixo, "objeto mais alto, sombra mais comprida")


func test_afina_na_ponta_e_tem_penumbra() -> void:
	var r := _rows()
	var first_w := r[2] - r[1]
	var last_w := r[r.size() - 2] - r[r.size() - 3]
	assert_lt(last_w, first_w, "afina na ponta")
	var soft := 0
	var core := 0
	for i in range(0, r.size(), 4):
		if r[i + 3] == 1:
			soft += 1
		else:
			core += 1
	assert_gt(core, 0, "miolo escuro perto do pé")
	assert_gt(soft, 0, "ponta e bordas no tom suave")
	assert_eq(r[3], 0, "a primeira linha (no pé) é miolo")


func test_segue_a_perspectiva_para_fora_da_pista() -> void:
	var r := _rows(FULL, FOOT_PX, 2.2, 128.0)
	var mid0 := (r[1] + r[2]) / 2.0
	var mid1 := (r[r.size() - 3] + r[r.size() - 2]) / 2.0
	assert_lt(mid1, mid0, "objeto à esquerda: a sombra abre para a esquerda ao descer")
	var right := _rows(Rect2i(200, 30, 20, 40), Vector2i(206, 214), 2.2, 128.0)
	assert_gt((right[right.size() - 3] + right[right.size() - 2]) / 2.0, (right[1] + right[2]) / 2.0, "à direita, abre para a direita")


func test_nao_treme_ao_andar_um_pixel() -> void:
	var a := _rows(FULL, FOOT_PX, 2.2, 128.0)
	var b := _rows(Rect2i(41, 30, 20, 40), FOOT_PX + Vector2i.ONE, 2.2, 129.0)
	assert_eq(a.size(), b.size(), "mesmo comprimento")
	for i in range(0, a.size(), 4):
		assert_eq(b[i + 1] - a[i + 1], 1, "a linha toda anda junto (sem tremer)")
		assert_eq(b[i + 2] - a[i + 2], 1)


func test_recorta_fora_da_pista() -> void:
	# objeto à esquerda: só fica a parte à esquerda da borda da pista
	assert_eq(RoadsideRenderer.clip_off_road(Vector2i(10, 50), Vector2(30, 90), true), Vector2i(10, 30))
	# objeto à direita: só a parte à direita da borda
	assert_eq(RoadsideRenderer.clip_off_road(Vector2i(80, 120), Vector2(30, 90), false), Vector2i(90, 120))
	# toda em cima da pista: some
	var gone := RoadsideRenderer.clip_off_road(Vector2i(40, 60), Vector2(30, 90), true)
	assert_true(gone.y <= gone.x, "nada sobre o asfalto")
	# sem pista nessa linha: inteira
	assert_eq(RoadsideRenderer.clip_off_road(Vector2i(40, 60), Vector2(INF, -INF), true), Vector2i(40, 60))


func test_acompanha_a_beira_da_pista_nas_curvas() -> void:
	var drift := PackedFloat32Array()
	var n := RoadsideRenderer.long_shadow_length(FULL, 2.2)
	for row in n:
		drift.append(row * 0.5)
	var r := RoadsideRenderer.long_shadow_rows(FULL, FOOT_PX, 2.2, 128.0, HORIZON, drift)
	var mid0 := (r[1] + r[2]) / 2.0
	var mid1 := (r[r.size() - 3] + r[r.size() - 2]) / 2.0
	assert_gt(mid1, mid0, "segue o deslocamento medido na pista (curva para a direita)")


func _renderer() -> RoadsideRenderer:
	var r := RoadsideRenderer.new()
	r.shadow_stretch = 2.2
	add_child_autofree(r)
	return r


func _tex(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


func test_sem_o_pe_a_vista_nao_ha_sombra_solta() -> void:
	var r := _renderer()
	# objeto com o pé escondido atrás do morro (só o topo aparece)
	assert_true(r.add(_tex(10, 40), 1.0, 100.0, 80.0, 60.0))
	assert_eq(r._items[0].shadow_rows.size(), 0, "nada de sombra flutuando acima da crista")


func test_contato_so_nas_linhas_da_base_e_sombra_comprida_so_de_perto() -> void:
	var r := _renderer()
	assert_true(r.add(_tex(10, 40), 1.0, 100.0, 80.0, 200.0))
	var rows: PackedInt32Array = r._items[0].shadow_rows
	for i in range(0, rows.size(), 4):
		assert_gte(rows[i], 80 - RoadsideRenderer.CONTACT_ROWS_LOW_SUN, "nada acima do pé")
	assert_gt(rows[rows.size() - 4], 85, "e a sombra comprida vem para a câmera")
	assert_true(r.add(_tex(4, 5), 1.0, 100.0, 30.0, 200.0))
	var far: PackedInt32Array = r._items[1].shadow_rows
	for i in range(0, far.size(), 4):
		assert_lte(far[i], 30, "objeto pequeno, longe: sem sombra comprida")

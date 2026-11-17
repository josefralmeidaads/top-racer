extends GutTest
## pistas/08 (pedido de 2026-11-16): dentro do túnel o céu e o Cristo não podem aparecer. O túnel
## tem paredes, teto, luminárias e a boca na encosta; lá dentro só a saída mostra o lado de fora.

const ROAD_VIEW := preload("res://scenes/road_view.tscn")
const RIO_THEME := preload("res://resources/themes/rio.tres")
const ENTRY := 100
const EXIT := 139
const SEG := TrackData.SEGMENT_LENGTH_M


func _view(objects: Array = []) -> RoadView:
	var b := TrackBuilder.new().add_straight(400)
	for o: Array in objects:
		b.add_object(o[0], o[1], o[2])
	var track := b.build()
	track.mark_tunnel(ENTRY, EXIT)
	var view: RoadView = ROAD_VIEW.instantiate()
	view.road_theme = RIO_THEME
	add_child_autofree(view)
	view.setup(track, Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/arido.tres"))
	return view


func _tunnel(view: RoadView) -> TunnelRenderer:
	return view.get_node("Tunnel")


func test_de_fora_aparece_a_boca_e_um_vao() -> void:
	var view := _view()
	view.camera.z_m = ENTRY * SEG - 60.0
	await wait_process_frames(2)
	var t := _tunnel(view)
	assert_true(t.face_drawn(), "a encosta com a boca aparece à frente")
	var windows := t.windows()
	assert_eq(windows.size(), 2, "o vão da entrada e, lá no fundo, o da saída")
	assert_almost_eq(windows[0][0], 60.0, 0.5, "o primeiro vão é a boca, a 60 m")
	var hole: Rect2i = windows[0][1]
	assert_true(hole.has_area())
	assert_true(t.covers(Vector2(hole.get_center().x, hole.position.y - 3)), "logo acima da boca é encosta, não céu")
	assert_false(t.covers(hole.get_center()), "pelo vão se vê o túnel")


func test_dentro_o_fundo_some_e_so_a_saida_mostra_o_lado_de_fora() -> void:
	var view := _view()
	view.camera.z_m = (ENTRY + 10) * SEG
	await wait_process_frames(2)
	var t := _tunnel(view)
	assert_false(t.face_drawn(), "a boca da entrada ficou para trás")
	var windows := t.windows()
	assert_eq(windows.size(), 1, "só o vão da saída")
	var exit: Rect2i = windows[0][1]
	for p: Vector2 in [Vector2(2, 2), Vector2(128, 6), Vector2(253, 20), Vector2(5, 60), Vector2(250, 60)]:
		assert_true(t.covers(p), "%s: parede ou teto (nada de céu)" % p)
	assert_false(t.covers(exit.get_center()), "a saída mostra o lado de fora")
	assert_lt(exit.size.x, 128, "a saída é pequena lá no fundo")


func test_objeto_depois_da_saida_so_aparece_pelo_vao() -> void:
	# um coqueiro colado na pista (visto pela saída) e um bem afastado (atrás da parede)
	var view := _view([[EXIT + 5, RoadsideObject.PALM_TALL, 1.2], [EXIT + 5, RoadsideObject.PALM_TALL, -6.0]])
	view.camera.z_m = (EXIT - 8) * SEG
	await wait_process_frames(2)
	var exit: Rect2i = _tunnel(view).windows()[0][1]
	var roadside: RoadsideRenderer = view.get_node("Roadside")
	var rects := roadside.item_rects()
	assert_eq(rects.size(), 1, "só o coqueiro perto da pista aparece; o afastado fica atrás da parede")
	for r: Rect2i in rects:
		assert_true(exit.encloses(r), "coqueiro %s dentro da saída %s" % [r, exit])


func test_objeto_antes_da_boca_fica_por_cima_da_encosta() -> void:
	var view := _view([[ENTRY - 4, RoadsideObject.PALM_TALL, 2.5]])
	view.camera.z_m = ENTRY * SEG - 50.0
	await wait_process_frames(2)
	var roadside: RoadsideRenderer = view.get_node("Roadside")
	assert_eq(roadside.item_count(), 1, "o coqueiro na frente do morro continua inteiro")
	var r: Rect2i = roadside.item_rects()[0]
	var hole: Rect2i = _tunnel(view).windows()[0][1]
	assert_false(hole.encloses(r), "não é recortado pelo vão: está na frente da boca")


func test_luminarias_do_teto_acendem_o_chao() -> void:
	var view := _view()
	view.set_weather(load("res://resources/weather/tunel.tres"))
	view.camera.z_m = (ENTRY + 4) * SEG
	await wait_process_frames(2)
	var mat := view.get_node("Weather").material as ShaderMaterial
	assert_gte(int(mat.get_shader_parameter("pool_count")), 3, "círculos de luz das luminárias no chão")
	assert_gte(_tunnel(view).lamps_drawn(), 3)


func test_chao_do_tunel_e_calcada_nao_grama() -> void:
	var view := _view()
	view.camera.z_m = (ENTRY + 10) * SEG
	await wait_process_frames(2)
	var road: RoadRenderer = view.get_node("Road")
	assert_true(road.tunnel_row(111), "a linha de baixo da tela é chão de túnel")
	assert_false(_view_far_row_is_tunnel(road), "acima da saída não é chão de túnel")


func _view_far_row_is_tunnel(road: RoadRenderer) -> bool:
	# linha logo abaixo do horizonte: pista depois da saída (fora do túnel)
	return road.tunnel_row(int(road.horizon_y()) + 1)


func test_boca_atras_da_crista_aparece_por_cima_do_morro() -> void:
	# Rio: a subida termina num platô e a boca fica nele; da subida, o platô some atrás da
	# crista, mas a encosta (16 m acima) tem de aparecer, e o vão não mostra céu
	var view: RoadView = ROAD_VIEW.instantiate()
	view.road_theme = RIO_THEME
	add_child_autofree(view)
	view.setup(RioTrack.build(), Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/arido.tres"))
	view.camera.z_m = RioTrack.TUNNEL.x * SEG - 150.0
	await wait_process_frames(2)
	var t := _tunnel(view)
	assert_true(t.face_drawn(), "a encosta aparece acima da crista")
	assert_eq(t.windows().size(), 1, "o vão da boca recorta o que está atrás")
	var hole: Rect2i = t.windows()[0][1]
	assert_true(hole.has_area(), "a 150 m o alto do vão passa da crista")
	assert_true(t.covers(hole.get_center()), "atrás da crista o vão é o fundo escuro do túnel, não céu")


func _shader(view: RoadView) -> ShaderMaterial:
	return view.get_node("Weather").material as ShaderMaterial


func test_por_dentro_a_saida_mostra_o_lado_de_fora_com_a_luz_de_fora() -> void:
	# pedido de 2026-11-17: dentro do túnel, o lado de fora visto pela saída fica com a mesma luz
	# de fora (o clima da pista), não escurece nem estoura
	var view := _view()
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/arido.tres"))
	view.camera.z_m = (ENTRY + 10) * SEG
	await wait_process_frames(2)
	var exit: Rect2i = _tunnel(view).windows()[0][1]
	var rect: Vector4 = _shader(view).get_shader_parameter("window_rect")
	assert_eq(rect, Vector4(exit.position.x, exit.position.y, exit.end.x, exit.end.y), "a saída usa as cores de fora")
	assert_not_null(_shader(view).get_shader_parameter("window_maps"))


func test_fora_do_tunel_nao_ha_janela_de_luz() -> void:
	var view := _view()
	view.camera.z_m = ENTRY * SEG - 60.0
	await wait_process_frames(2)
	var rect: Vector4 = _shader(view).get_shader_parameter("window_rect")
	assert_lte(rect.z, rect.x, "fora do túnel a tela inteira já tem a luz de fora")


func test_feixe_da_luminaria_nasce_na_lente_e_toca_o_chao() -> void:
	# pedido de 2026-11-17: o feixe sai inteiro da lente amarela do teto e toca o chão, onde
	# acende uma área como a dos postes (sem arcos subindo nas paredes)
	var view := _view()
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/arido.tres"))
	view.camera.z_m = (ENTRY + 4) * SEG
	await wait_process_frames(2)
	var mat := _shader(view)
	var n: int = mat.get_shader_parameter("pool_count")
	var heads: PackedVector4Array = mat.get_shader_parameter("lamp_heads")
	var pools: PackedVector4Array = mat.get_shader_parameter("pools")
	var road: RoadRenderer = view.get_node("Road")
	var with_beam := 0
	for k in n:
		var h := heads[k]
		var p := pools[k]
		if h.w <= 0.0:
			continue
		with_beam += 1
		assert_lt(h.y, p.y, "o feixe desce da lente até o chão")
		# só os círculos com o centro na tela (o de perto pode estar abaixo da borda)
		var hw := road.half_width_at(roundi(p.y)) if p.y < 112.0 else NAN
		if not is_nan(hw):
			assert_lte(p.z, hw * 1.3, "a luz no chão fica no piso, não sobe nas paredes")
	assert_gte(with_beam, 1, "as luminárias perto têm feixe inteiro")
	for k in n:
		if heads[k].w > 0.0 and heads[k].y >= 0.0:
			assert_gte(heads[k].z, TunnelRenderer.LAMP_GLOW_MIN_PX, "lente na tela: halo forte, como os postes")


func test_pela_saida_os_postes_de_dia_ficam_apagados() -> void:
	# a janela segue o clima de fora também na luz dos postes: de dia, nada de halo aceso lá fora
	var view := _view()
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/arido.tres"))
	view.camera.z_m = (ENTRY + 10) * SEG
	await wait_process_frames(2)
	assert_false(_shader(view).get_shader_parameter("window_lamps"), "de dia, lá fora os postes não acendem")
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/noite.tres"))
	await wait_process_frames(2)
	assert_true(_shader(view).get_shader_parameter("window_lamps"), "à noite, lá fora os postes acendem")


func test_luminarias_do_tunel_nao_saem_quando_a_lista_de_luzes_enche() -> void:
	# postes depois da saída enchendo a lista não tiram as luminárias de perto do túnel
	var objs: Array = []
	for i in range(EXIT + 1, EXIT + 60):
		objs.append([i, RoadsideObject.STREET_LAMP, 1.6])
		objs.append([i, RoadsideObject.STREET_LAMP, -1.6])
	var view := _view(objs)
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/noite.tres"))
	view.camera.z_m = (EXIT - 12) * SEG
	await wait_process_frames(2)
	var mat := _shader(view)
	var n: int = mat.get_shader_parameter("pool_count")
	var pools: PackedVector4Array = mat.get_shader_parameter("pools")
	var nearest := _tunnel(view).lamp_lights()[0][1] as Vector4
	assert_lte(n, RoadView.MAX_POOLS)
	assert_true(pools.slice(0, n).has(nearest), "a luminária mais perto continua acesa")



func test_luminarias_do_tunel_marcadas_para_ficar_por_cima_do_farol() -> void:
	# toda luz de luminária vai marcada (w != 0): o shader a desenha antes do farol; os postes (w = 0)
	# continuam como sempre
	var view := _view([[ENTRY - 30, RoadsideObject.STREET_LAMP, 1.6]])
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/noite.tres"))
	view.camera.z_m = (ENTRY + 4) * SEG
	await wait_process_frames(2)
	var mat := _shader(view)
	var n: int = mat.get_shader_parameter("pool_count")
	var heads: PackedVector4Array = mat.get_shader_parameter("lamp_heads")
	var tunnel := _tunnel(view).lamp_lights().size()
	var marked := 0
	for k in n:
		if heads[k].w != 0.0:
			marked += 1
	assert_eq(marked, mini(tunnel, n), "todas as luminárias do túnel marcadas")



func test_luz_das_luminarias_nao_pisca_andando_pelo_tunel() -> void:
	# pedido de 2026-11-17: o túnel piscava (o feixe da luminária de perto sumia de uma vez). Andando
	# de metro em metro, uma luz só sai quando a área dela no chão já saiu inteira pela borda de
	# baixo, e o feixe não some enquanto a luz continua
	var view := _view()
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/arido.tres"))
	var antes: Dictionary = {}
	for step in 30:
		view.camera.z_m = (ENTRY + 6) * SEG + step * 1.0
		await wait_process_frames(1)
		var agora: Dictionary = {}
		for l: Array in _tunnel(view).lamp_lights():
			var pool: Vector4 = l[1]
			var head: Vector4 = l[0]
			assert_lte(pool.y - pool.w, 112.0, "nenhuma luz com a área do chão toda fora da tela")
			agora[roundi(pool.x * 0 + head.w)] = true
		var feixes := 0
		for l: Array in _tunnel(view).lamp_lights():
			if (l[0] as Vector4).w > 0.0:
				feixes += 1
		if step > 0:
			assert_gte(feixes, antes.get("feixes", 0) - 1, "o feixe de uma luminária não some de uma vez (passo %d)" % step)
		antes["feixes"] = feixes


# --- pedido do usuário (2026-11-17): de dentro do túnel, o lado de fora visto pela saída tem a
# luz do clima de fora: com iluminação (noite, escuro, tempestade, gelo à noite) os postes e o
# Cristo já aparecem acesos pelo vão; sem iluminação (dia, tarde, chuva, gelo), apagados.

func _pool_count(view: RoadView) -> int:
	return _shader(view).get_shader_parameter("pool_count")


func _pools_pela_saida(outside: String, with_lamp: bool) -> int:
	var objs: Array = [[EXIT + 3, RoadsideObject.STREET_LAMP, 1.45]] if with_lamp else []
	var view := _view(objs)
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/%s.tres" % outside))
	view.camera.z_m = (EXIT - 6) * SEG
	await wait_process_frames(2)
	return _pool_count(view)


func test_pela_saida_o_poste_la_fora_acende_a_noite() -> void:
	var sem: int = await _pools_pela_saida("noite", false)
	var com: int = await _pools_pela_saida("noite", true)
	assert_gt(com, sem, "o poste depois da saída acende pelo vão (mesmo com a luminária cortada pelo vão)")


func test_pela_saida_o_poste_la_fora_fica_apagado_de_dia() -> void:
	var sem: int = await _pools_pela_saida("arido", false)
	var com: int = await _pools_pela_saida("arido", true)
	assert_eq(com, sem, "de dia o poste lá fora não acende o chão")


func test_halo_do_poste_cortado_pelo_vao_nao_aparece_no_teto() -> void:
	# chegando à saída, o vão corta a luminária do poste lá fora: a luz no chão continua, mas
	# o halo da lente (atrás do teto) não pode ser desenhado por cima do túnel
	var view := _view([[EXIT + 3, RoadsideObject.STREET_LAMP, 1.45]])
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/noite.tres"))
	var outside_pools := 0
	for seg in range(EXIT - 10, EXIT):
		view.camera.z_m = seg * SEG
		await wait_process_frames(2)
		var exit: Rect2i = _tunnel(view).windows()[0][1]
		var heads: PackedVector4Array = _shader(view).get_shader_parameter("lamp_heads")
		var n := _pool_count(view) - _tunnel(view).lamp_lights().size()
		outside_pools += n
		for k in n:
			var h := heads[k]
			if h.z > 0.0:
				assert_true(Rect2(exit).has_point(Vector2(h.x, h.y)), "halo lá fora só dentro do vão: %s fora de %s" % [h, exit])
	assert_gt(outside_pools, 0, "o poste lá fora acendeu o chão pelo vão")


## Rio de verdade (o Cristo fica num trecho do panorama): câmera nos últimos segmentos do túnel.
func _rio_dentro_perto_da_saida(outside: String) -> Array:
	var def := TrackCatalog.def(&"rio")
	var view: RoadView = ROAD_VIEW.instantiate()
	view.road_theme = def.theme
	add_child_autofree(view)
	view.setup(def.build(), Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/%s.tres" % outside))
	view.set_month(10)
	var seen := []
	for seg in range(RioTrack.TUNNEL.y - 12, RioTrack.TUNNEL.y - 1):
		view.camera.z_m = seg * SEG
		await wait_process_frames(2)
		var exit: Rect2i = _tunnel(view).nearest_window()
		seen.append([view.landmark_light_visible(), view.landmark_light_rect(), exit])
	return seen


func test_pela_saida_o_cristo_aparece_aceso_a_noite_so_dentro_do_vao() -> void:
	var seen: Array = await _rio_dentro_perto_da_saida("noite")
	var lit := 0
	for s: Array in seen:
		if s[0]:
			lit += 1
			var r: Rect2 = s[1]
			assert_true(Rect2(s[2]).grow(0.5).encloses(r), "o Cristo aceso fica dentro do vão: %s em %s" % [r, s[2]])
	assert_gt(lit, 0, "de dentro do túnel, à noite, o Cristo aparece aceso pela saída")


func test_pela_saida_o_cristo_fica_apagado_de_dia() -> void:
	var seen: Array = await _rio_dentro_perto_da_saida("arido")
	for s: Array in seen:
		assert_false(s[0], "de dia o Cristo não acende")


## Luminária desenhada pela skill pixel-art-studio (aprovada pelo usuário em 2026-11-17, nota 79
## × 68 do script): lente em faixas, luz de cima à esquerda (difusor, miolo branco e creme, amarelo,
## base dourada) numa caixa INK; o halo contorna a caixa em vez de cobrir a lente.
func _near_lens(view: RoadView) -> Array:
	view.set_weather(load("res://resources/weather/tunel.tres"), load("res://resources/weather/arido.tres"))
	var best: Array = []
	for z in range(0, 60):
		view.camera.z_m = (ENTRY + 3) * SEG + z * 0.5
		await wait_process_frames(1)
		for l: Array in _tunnel(view).lamp_lights():
			var r: Vector4 = l[2]
			if r.w - r.y >= 5.0 and (best.is_empty() or r.z - r.x > best[0].z - best[0].x):
				best = [r, _tunnel(view).lens_parts()]
		if not best.is_empty():
			return best
	return best


func test_luminaria_perto_tem_lente_em_faixas_da_skill() -> void:
	var view := _view()
	var found: Array = await _near_lens(view)
	if found.is_empty():
		fail_test("sem luminária perto com a caixa de 5 px ou mais de altura")
		return
	var box: Vector4 = found[0]
	var tones := {}
	var hot := Vector2.INF
	var deep := Vector2.INF
	for p: Array in found[1]:
		var r: Rect2 = p[0]
		if not Rect2(box.x, box.y, box.z - box.x, box.w - box.y).encloses(r):
			continue
		var i := TopRacerPalette.index_of(p[1])
		tones[i] = true
		if i == TopRacerPalette.WHITE:
			hot = r.get_center()
		if i == TopRacerPalette.YELLOW_DARK:
			deep = r.get_center()
	assert_gte(tones.size(), 5, "ao menos branco, creme, lâmpada, amarelo e dourado")
	assert_eq(TopRacerPalette.index_of(RIO_THEME.tunnel_lamp_housing), TopRacerPalette.INK, "caixa INK, mais escura que a lente")
	assert_false(tones.has(TopRacerPalette.SUN), "SUN vira INK no túnel: a lente usa o creme")
	assert_true(hot.x < deep.x and hot.y < deep.y, "luz de cima à esquerda: branco em cima à esquerda, dourado embaixo à direita")


func test_halo_e_feixe_da_luminaria_contornam_a_caixa() -> void:
	var view := _view()
	var found: Array = await _near_lens(view)
	if found.is_empty():
		fail_test("sem luminária perto")
		return
	var mat := _shader(view)
	var n: int = mat.get_shader_parameter("pool_count")
	var heads: PackedVector4Array = mat.get_shader_parameter("lamp_heads")
	var lens: PackedVector4Array = mat.get_shader_parameter("lamp_lens")
	assert_eq(lens.size(), heads.size(), "uma caixa por luz (0 = poste ou luminária sem caixa)")
	var hit := false
	for k in n:
		if lens[k] == found[0]:
			hit = true
			assert_true(heads[k].x > lens[k].x and heads[k].x < lens[k].z, "o halo fica em volta da caixa")
	assert_true(hit, "a caixa da luminária perto vai para o shader")


func test_postes_vao_ao_shader_sem_caixa_halo_e_feixe_como_sempre() -> void:
	# a iluminação dos postes não muda (pedido do usuário): eles não têm caixa de luminária
	var objs: Array = []
	for i in range(20, 60, 4):
		objs.append([i, RoadsideObject.STREET_LAMP, 1.6])
	var view := _view(objs)
	view.set_weather(load("res://resources/weather/noite.tres"))
	view.camera.z_m = 10 * SEG
	await wait_process_frames(2)
	var mat := _shader(view)
	var n: int = mat.get_shader_parameter("pool_count")
	var heads: PackedVector4Array = mat.get_shader_parameter("lamp_heads")
	var lens: PackedVector4Array = mat.get_shader_parameter("lamp_lens")
	var posts := 0
	for k in n:
		if heads[k].w == 0.0:
			posts += 1
			assert_eq(lens[k], Vector4.ZERO, "poste sem caixa: halo redondo e feixe de sempre")
	assert_gte(posts, 1, "postes acesos à noite")

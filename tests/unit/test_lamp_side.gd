extends GutTest
## Pistas/07 (pedido do usuário): o poste de luz à esquerda da pista é o espelho do da direita
## — o braço e a luminária apontam sempre para a pista, e a luz no chão sai da luminária.


## Coluna média dos pixels da lente (LAMP) do maior tamanho de um sprite.
func _lens_x(sizes: SpriteSizes) -> float:
	var img := sizes.textures[0].get_image()
	var lamp := TopRacerPalette.color(TopRacerPalette.LAMP)
	var sum := 0.0
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.is_equal_approx(Color(lamp.r, lamp.g, lamp.b, 1.0)):
				sum += x
				n += 1
	return sum / n if n > 0 else -1.0


func test_poste_da_esquerda_aponta_para_a_pista_nas_duas_pistas() -> void:
	for id: StringName in TrackCatalog.ids():
		var theme := TrackCatalog.def(id).theme
		assert_eq(theme.left_variants.get(&"street_lamp"), &"street_lamp_left", "%s: variante da esquerda" % id)
		var right: SpriteSizes = theme.object_sizes[&"street_lamp"]
		var left: SpriteSizes = theme.object_sizes[&"street_lamp_left"]
		var w := right.textures[0].get_width()
		assert_lt(_lens_x(right), w / 2.0, "%s: à direita da pista a luminária fica do lado esquerdo do sprite" % id)
		assert_gt(_lens_x(left), w / 2.0, "%s: à esquerda da pista a luminária fica do lado direito do sprite" % id)
		assert_eq(left.textures.size(), right.textures.size(), "os mesmos tamanhos prontos")
		assert_eq(theme.object_heights_m[&"street_lamp_left"], theme.object_heights_m[&"street_lamp"])


func test_a_luz_sai_da_luminaria_do_poste_espelhado() -> void:
	var dest := Rect2i(100, 16, 24, 64)
	var direita := RoadView.lamp_light(dest, Vector2i(24, 64), Vector2(9.0, 3.0), 4.0)
	var esquerda := RoadView.lamp_light(dest, Vector2i(24, 64), Vector2(9.0, 3.0), 4.0, 256, true)
	assert_lt(direita[0].x, dest.position.x + dest.size.x / 2.0, "luminária à esquerda do poste")
	assert_gt(esquerda[0].x, dest.position.x + dest.size.x / 2.0, "luminária à direita do poste")
	assert_almost_eq(esquerda[0].x - dest.position.x, dest.size.x - (direita[0].x - dest.position.x), 0.01, "espelho exato")
	assert_eq(esquerda[1].x, esquerda[0].x, "a luz no chão bem embaixo da luminária")


## Pedido do usuário: nada de poste "em cima do outro". Objetos altos e finos do mesmo lado
## (postes, placas) não ficam quase na mesma linha lateral a menos de 30 m um do outro: em
## perspectiva eles se empilham num bloco só ao longe.
const TALL: Array[StringName] = [&"street_lamp", &"curve_sign_left", &"curve_sign_right", &"pit_sign",
	&"street_sign", &"pole"]
const WINDOW := 6
const LATERAL := 0.5


func test_postes_e_placas_nao_se_empilham() -> void:
	for id: StringName in TrackCatalog.ids():
		var t := TrackCatalog.def(id).build()
		var n := t.segments.size()
		var bad := 0
		for i in n:
			for a in t.segments[i].objects:
				if not TALL.has(a.kind):
					continue
				for k in range(1, WINDOW + 1):
					for b in t.segments[(i + k) % n].objects:
						if TALL.has(b.kind) and signf(a.offset) == signf(b.offset) and absf(a.offset - b.offset) < LATERAL \
								and not (a.kind == b.kind and a.kind != &"street_lamp"):
							bad += 1
							if bad <= 5:
								gut.p("%s: %s@%d e %s@%d" % [id, a.kind, i, b.kind, (i + k) % n])
		assert_eq(bad, 0, "%s: postes e placas sem se empilhar" % id)


## Coqueiros inclinados pendem sempre na direção da pista: à direita da pista, a copa vai para a
## esquerda do pé; à esquerda da pista (variante), para a direita. A luz continua da esquerda.
func _crown_shift(tex: Texture2D) -> float:
	var img := tex.get_image()
	var w := img.get_width()
	var h := img.get_height()
	var top_sum := 0.0
	var top_n := 0
	for y in int(h * 0.3):
		for x in w:
			if img.get_pixel(x, y).a > 0.5:
				top_sum += x
				top_n += 1
	var foot_sum := 0.0
	var foot_n := 0
	for x in w:
		if img.get_pixel(x, h - 1).a > 0.5:
			foot_sum += x
			foot_n += 1
	return top_sum / top_n - foot_sum / foot_n


func test_coqueiros_pendem_para_a_pista() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	for kind: StringName in [&"palm_tall", &"palm_short"]:
		var left_kind: StringName = theme.left_variants.get(kind, &"")
		assert_ne(left_kind, &"", "%s tem variante para a esquerda da pista" % kind)
		if left_kind == &"":
			continue
		var right_sizes: SpriteSizes = theme.object_sizes[kind]
		var left_sizes: SpriteSizes = theme.object_sizes[left_kind]
		assert_lt(_crown_shift(right_sizes.textures[0]), -1.0, "%s à direita pende para a esquerda (pista)" % kind)
		assert_gt(_crown_shift(left_sizes.textures[0]), 1.0, "%s à esquerda pende para a direita (pista)" % kind)
		assert_eq(theme.object_heights_m[left_kind], theme.object_heights_m[kind])


## Pedido do usuário: à noite, no escuro e na tempestade o poste tem de parecer aceso. Além da
## luz no chão, a lâmpada ganha um halo (raio no lamp_heads[k].z), maior de perto, com limite.
func test_lampada_tem_halo_que_cresce_de_perto() -> void:
	var dest := Rect2i(100, 16, 24, 64)
	var longe := RoadView.lamp_light(Rect2i(100, 40, 6, 16), Vector2i(24, 64), Vector2(9.0, 3.0), 0.5)
	var perto := RoadView.lamp_light(dest, Vector2i(24, 64), Vector2(9.0, 3.0), 8.0)
	assert_gte(longe[0].z, RoadView.LAMP_GLOW_MIN_PX, "halo mínimo ao longe")
	assert_gt(perto[0].z, longe[0].z, "maior de perto")
	assert_lte(perto[0].z, RoadView.LAMP_GLOW_MAX_PX, "com limite")


func test_cor_do_halo_e_a_da_lampada() -> void:
	var view: RoadView = add_child_autofree(preload("res://scenes/road_view.tscn").instantiate())
	view.setup(TrackBuilder.new().add_straight(50).build(), Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/noite.tres"))
	var mat := view.get_node("Weather").material as ShaderMaterial
	var lamp := TopRacerPalette.color(TopRacerPalette.LAMP)
	var c: Color = Color(mat.get_shader_parameter("lamp_glow_color"))
	assert_true(c.is_equal_approx(Color(lamp.r, lamp.g, lamp.b, 1.0)), "halo na cor LAMP")

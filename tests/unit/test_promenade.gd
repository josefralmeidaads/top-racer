extends GutTest
## Pistas/06: o calçadão de ondas da orla do Rio (preto e branco, as ondas correm ao longo da
## pista) e a areia até o mar, desenhados linha a linha em perspectiva. Puro: Promenade.

const NEAR_PX_PER_M := 30.0
const NEAR_Z_PER_ROW := 0.05


func test_faixas_alternam_atravessando_o_calcadao() -> void:
	var tons: Array[int] = []
	var d := Promenade.STRIPE_M / 2.0 # meio de cada faixa
	while d < Promenade.WIDTH_M:
		tons.append(Promenade.tone(d, 0.0, NEAR_PX_PER_M, NEAR_Z_PER_ROW))
		d += Promenade.STRIPE_M
	assert_true(tons.has(Promenade.Tone.DARK) and tons.has(Promenade.Tone.LIGHT))
	for k in range(1, tons.size()):
		assert_ne(tons[k], tons[k - 1], "faixa %d troca de cor" % k)


func test_a_onda_desloca_a_faixa_ao_longo_da_pista() -> void:
	# no mesmo ponto lateral, a cor muda andando ao longo da pista (a faixa ondula)
	var d := Promenade.STRIPE_M * 2.5
	var vistos := {}
	var z := 0.0
	while z < Promenade.WAVE_M:
		vistos[Promenade.tone(d, z, NEAR_PX_PER_M, NEAR_Z_PER_ROW)] = true
		z += Promenade.WAVE_M / 16.0
	assert_eq(vistos.size(), 2, "preto e branco no mesmo ponto lateral")
	assert_eq(Promenade.tone(d, 0.3, NEAR_PX_PER_M, NEAR_Z_PER_ROW),
		Promenade.tone(d, 0.3 + Promenade.WAVE_M, NEAR_PX_PER_M, NEAR_Z_PER_ROW), "repete a cada onda")


## Pedido do usuário: o calçadão tem de aparecer até onde o asfalto aparece (nada de "ir
## carregando"). Longe, as faixas engrossam (dobram de largura) em vez de virar cinza liso.
func test_longe_as_faixas_engrossam_e_continuam_pretas_e_brancas() -> void:
	for px_per_m: float in [8.0, 3.0, 1.5, 0.8, 0.4]:
		var tons := {}
		var d := 0.0
		while d < Promenade.WIDTH_M:
			tons[Promenade.tone(d, 0.0, px_per_m, NEAR_Z_PER_ROW)] = true
			d += 0.05
		assert_true(tons.has(Promenade.Tone.DARK) and tons.has(Promenade.Tone.LIGHT),
			"preto e branco com %.1f px/m" % px_per_m)
		if px_per_m * Promenade.WIDTH_M >= Promenade.MIN_STRIPE_PX * 2.0:
			var faixa := Promenade.stripe_m(px_per_m) * px_per_m
			assert_gte(faixa, Promenade.MIN_STRIPE_PX - 0.001, "faixa com pelo menos 2 px a %.1f px/m" % px_per_m)


func test_so_vira_tom_medio_quando_o_calcadao_inteiro_nao_cabe() -> void:
	assert_eq(Promenade.tone(1.0, 0.0, 0.3, NEAR_Z_PER_ROW), Promenade.Tone.MID, "calçadão com 1,5 px")
	assert_ne(Promenade.tone(1.0, 0.0, 0.4, NEAR_Z_PER_ROW), Promenade.Tone.MID, "calçadão com 2 px")


func test_linha_que_pula_a_onda_fica_com_faixas_retas() -> void:
	# ao longe a onda some (faixas retas), mas o preto e branco continua
	var a := Promenade.tone(1.0, 0.0, NEAR_PX_PER_M, Promenade.WAVE_M)
	var b := Promenade.tone(1.0, Promenade.WAVE_M / 4.0, NEAR_PX_PER_M, Promenade.WAVE_M)
	assert_eq(a, b, "sem onda: o tom só depende da distância lateral")
	assert_ne(a, Promenade.Tone.MID)


func test_orla_do_rio_tem_calcadao_a_esquerda() -> void:
	var rio := RioTrack.build()
	for i in range(RioTrack.SEAFRONT.x, RioTrack.SEAFRONT.y + 1):
		assert_true(rio.segments[i].seafront, "orla no segmento %d" % i)
	assert_false(rio.segments[0].seafront, "a reta dos boxes não é orla")
	assert_false(rio.segments[RioTrack.HILLTOP.x].seafront)
	for s in LasVegasTrack.build().segments:
		assert_false(s.seafront, "Las Vegas não tem orla")


func test_tema_do_rio_tem_as_cores_do_calcadao_e_da_areia() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	for c: Color in [theme.promenade_dark, theme.promenade_light, theme.promenade_mid, theme.beach_light, theme.beach_dark]:
		assert_gt(c.a, 0.0, "cor definida")
		assert_true(TopRacerPalette.colors().has(Color(c.r, c.g, c.b, 1.0)), "%s é da paleta" % c)
	assert_ne(theme.promenade_dark, theme.promenade_light)

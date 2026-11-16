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


func test_longe_vira_tom_medio_sem_serrilhado() -> void:
	assert_eq(Promenade.tone(1.0, 0.0, 2.0, NEAR_Z_PER_ROW), Promenade.Tone.MID, "faixa com menos de 2 px")
	assert_eq(Promenade.tone(1.0, 0.0, NEAR_PX_PER_M, Promenade.WAVE_M), Promenade.Tone.MID, "uma linha da tela pula a onda")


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

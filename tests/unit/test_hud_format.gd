extends GutTest
## Textos, cores e regras do HUD (ticket 10), puros.


func test_velocidade_em_kmh_e_mph() -> void:
	assert_eq(HudFormat.speed_text(187.4, false), "187")
	assert_eq(HudFormat.speed_text(0.0, false), "0")
	assert_eq(HudFormat.speed_text(200.0, true), "124", "200 km/h ≈ 124 mph")
	assert_eq(HudFormat.unit_text(false), "KM/H")
	assert_eq(HudFormat.unit_text(true), "MPH")


func test_marcha_mostra_o_cambio() -> void:
	assert_eq(HudFormat.gear_text(CarState.Gearbox.AUTO, 4), "AUTO:4")
	assert_eq(HudFormat.gear_text(CarState.Gearbox.MANUAL, 2), "MANUAL:2")


func test_posicao() -> void:
	assert_eq(HudFormat.place_text(20), "20º")
	assert_eq(HudFormat.place_text(1), "1º")


func test_barra_de_rotacao_acende_pela_rotacao() -> void:
	assert_eq(HudFormat.rpm_lit(0.0, 12), 0)
	assert_eq(HudFormat.rpm_lit(1.0, 12), 12)
	assert_eq(HudFormat.rpm_lit(0.5, 12), 6)
	assert_eq(HudFormat.rpm_lit(0.01, 12), 1, "qualquer rotação acende o primeiro")
	assert_eq(HudFormat.rpm_lit(1.7, 12), 12, "não passa do total")


func test_rotacao_vai_do_verde_ao_vermelho() -> void:
	assert_eq(HudFormat.rpm_color(0, 12), TopRacerPalette.GREEN)
	assert_eq(HudFormat.rpm_color(11, 12), TopRacerPalette.RED)
	var seen := {}
	for i in 12:
		seen[HudFormat.rpm_color(i, 12)] = true
	assert_true(seen.has(TopRacerPalette.YELLOW), "amarelo no meio")


func test_combustivel_muda_de_cor_e_pisca_abaixo_de_25() -> void:
	assert_eq(HudFormat.fuel_color(1.0), TopRacerPalette.GREEN)
	assert_eq(HudFormat.fuel_color(0.4), TopRacerPalette.YELLOW)
	assert_eq(HudFormat.fuel_color(0.2), TopRacerPalette.RED)
	for t in [0.0, 0.1, 0.2, 0.3, 0.7]:
		assert_true(HudFormat.fuel_visible(0.5, t), "acima de 25%% não pisca (t=%s)" % t)
	var states := {}
	for k in 16:
		states[HudFormat.fuel_visible(0.2, k * 0.05)] = true
	assert_eq(states.size(), 2, "abaixo de 25% acende e apaga")
	assert_true(HudFormat.fuel_visible(0.2, 0.0), "começa aceso")


func test_tanque_vazio_fica_aceso_em_vermelho_sem_piscar() -> void:
	# pane seca: o aviso já é o carro parando; a barra vazia não some
	for k in 8:
		assert_true(HudFormat.fuel_visible(0.0, k * 0.07))


func test_glifos_novos_do_hud() -> void:
	for ch in ["'", "\"", "º", "×", "Ú", "%"]:
		assert_true(PixelFont.HUD.has(ch), "falta o glifo %s" % ch)
	for ch: String in PixelFont.HUD:
		var rows: Array = PixelFont.HUD[ch]
		assert_true(rows.size() == 7 or rows.size() == 9, "%s tem 7 linhas (ou 9 com acento)" % ch)
		for row: String in rows:
			assert_eq(row.length(), 5, "%s tem 5 de largura" % ch)


func test_conta_giros_com_inercia() -> void:
	assert_almost_eq(HudFormat.ease_rpm(0.0, 1.0, 0.1), 0.7, 0.001, "sobe 7/s")
	assert_almost_eq(HudFormat.ease_rpm(1.0, 0.0, 0.1), 0.6, 0.001, "desce 4/s")
	assert_eq(HudFormat.ease_rpm(0.5, 0.5, 1.0), 0.5)
	assert_eq(HudFormat.ease_rpm(0.9, 1.4, 1.0), 1.0, "não passa de 1")


func test_digitos_do_mostrador() -> void:
	assert_eq(HudFormat.speed_digits("0"), [-1, -1, 0])
	assert_eq(HudFormat.speed_digits("87"), [-1, 8, 7])
	assert_eq(HudFormat.speed_digits("288"), [2, 8, 8])
	assert_eq(HudFormat.speed_digits("1234"), [9, 9, 9], "satura em 999")


func test_texto_das_voltas() -> void:
	assert_eq(HudFormat.lap_text(0, 3), "1/3")
	assert_eq(HudFormat.lap_text(2, 3), "3/3")
	assert_eq(HudFormat.lap_text(3, 3), "3/3", "depois da chegada fica na última")


func test_corte_e_seta_de_troca() -> void:
	assert_false(HudFormat.rpm_flash(0.9, 0.0))
	assert_true(HudFormat.rpm_flash(1.0, 0.0))
	assert_false(HudFormat.rpm_flash(1.0, 0.07), "pisca")
	assert_false(HudFormat.shift_hint(CarState.Gearbox.AUTO, 1.0, 1, 6, 0.0), "no automático não")
	assert_true(HudFormat.shift_hint(CarState.Gearbox.MANUAL, 0.95, 1, 6, 0.0))
	assert_false(HudFormat.shift_hint(CarState.Gearbox.MANUAL, 0.95, 6, 6, 0.0), "na última marcha não")
	assert_false(HudFormat.shift_hint(CarState.Gearbox.MANUAL, 0.8, 1, 6, 0.0))

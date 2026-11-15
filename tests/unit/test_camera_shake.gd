extends GutTest
## Game feel (skill game-feel): tremida da câmera por trauma, só visual (o simulador não
## sabe dela). Tremor = trauma², em senos somados (nada de ruído quadro a quadro), em
## pixels inteiros, e volta a zero.


func test_parado_sem_trauma() -> void:
	var s := CameraShake.new()
	assert_eq(s.step(1.0 / 60.0), Vector2.ZERO)


func test_batida_tremula_e_volta_ao_centro() -> void:
	var s := CameraShake.new()
	s.add_trauma(0.8)
	var moved := false
	for i in 6:
		if s.step(1.0 / 60.0) != Vector2.ZERO:
			moved = true
	assert_true(moved, "a batida mexe a câmera")
	for i in roundi(60.0 / s.decay) + 2:
		s.step(1.0 / 60.0)
	assert_eq(s.trauma, 0.0, "o trauma some em 1/decay segundos")
	assert_eq(s.step(1.0 / 60.0), Vector2.ZERO, "e a câmera volta ao centro")


func test_pixels_inteiros_e_limitados() -> void:
	var s := CameraShake.new()
	s.add_trauma(1.0)
	for i in 30:
		var o := s.step(1.0 / 60.0)
		assert_eq(o, o.round(), "pixel inteiro (arte em pixel)")
		assert_lte(absf(o.x), s.max_offset.x)
		assert_lte(absf(o.y), s.max_offset.y)


func test_batidas_somam_ate_o_teto() -> void:
	var s := CameraShake.new()
	s.add_trauma(0.6)
	s.add_trauma(0.6)
	assert_eq(s.trauma, 1.0)


func test_toque_leve_quase_nao_mexe() -> void:
	# trauma²: 0,2 vira 0,04 do máximo
	var light := CameraShake.new()
	light.add_trauma(0.2)
	var biggest := 0.0
	for i in 20:
		biggest = maxf(biggest, light.step(1.0 / 60.0).length())
	assert_lte(biggest, 1.0)


func test_forca_zero_desliga_acessibilidade() -> void:
	var s := CameraShake.new()
	s.strength = 0.0
	s.add_trauma(1.0)
	for i in 10:
		assert_eq(s.step(1.0 / 60.0), Vector2.ZERO)

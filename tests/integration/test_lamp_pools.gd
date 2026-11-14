extends GutTest
## Pedido de 2026-11-14: o poste não pode perder a luz. Antes, um poste que a pista da
## frente cobria por 1 px (arredondamento) apagava, e a luz piscava com o carro andando.

const ROAD_VIEW := preload("res://scenes/road_view.tscn")


func _view(every: int) -> RoadView:
	var b := TrackBuilder.new().add_straight(400)
	for i in range(0, 400, every):
		b.add_object(i, RoadsideObject.STREET_LAMP, 1.6)
	var view: RoadView = add_child_autofree(ROAD_VIEW.instantiate())
	view.setup(b.build(), Vector2i(256, 112))
	view.set_weather(load("res://resources/weather/noite.tres"))
	return view


func _pools(view: RoadView) -> PackedVector4Array:
	var mat := view.get_node("Weather").material as ShaderMaterial
	var pools: PackedVector4Array = mat.get_shader_parameter("pools")
	return pools.slice(0, mat.get_shader_parameter("pool_count"))


func test_poste_nao_apaga_com_o_carro_andando() -> void:
	var view := _view(6)
	var minimo := 99
	for z in range(0, 60, 2):
		view.camera.z_m = z
		await wait_process_frames(2)
		minimo = mini(minimo, _pools(view).size())
	assert_gte(minimo, 3, "postes a cada 30 m: sempre ao menos 3 acesos na tela")


func test_os_postes_mais_perto_ficam_acesos_quando_ha_muitos_na_tela() -> void:
	var view := _view(1)
	view.camera.z_m = 3.0
	await wait_process_frames(3)
	var pools := _pools(view)
	assert_lte(pools.size(), RoadView.MAX_POOLS)
	var mais_perto := 0.0
	for p in pools:
		mais_perto = maxf(mais_perto, p.y)
	assert_gt(mais_perto, view.ground_y_at(12.0), "o poste a menos de 12 m da câmera está aceso")

class_name SpriteSizes
extends Resource
## Os tamanhos pré-desenhados de um sprite (como nos cartuchos de 16 bits), do maior
## (o original) ao menor. O jogo escolhe um e desenha em 1:1, sem reamostrar; perto da
## câmera, amplia o original só por múltiplos inteiros. Assim o traço nunca distorce.

@export var textures: Array[Texture2D] = []


## Tamanho para um sprite que deveria ter `target_h` px de altura na tela:
## (índice em `textures`, escala inteira). O maior tamanho que não passa da altura pedida;
## acima do original, o original × floor(target_h / altura). Índice -1 = pequeno demais.
func pick(target_h: float) -> Vector2i:
	if textures.is_empty():
		return Vector2i(-1, 0)
	var base_h := textures[0].get_height()
	if target_h >= base_h:
		return Vector2i(0, maxi(1, floori(target_h / base_h)))
	for i in textures.size():
		if textures[i].get_height() <= target_h:
			return Vector2i(i, 1)
	return Vector2i(-1, 0)

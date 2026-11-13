class_name RoadTheme
extends Resource
## Cores e arte de um tema de pista (deserto, verde, noite...). As cores do chão são
## desenhadas pelo RoadRenderer; os objetos de beira usam as texturas daqui.

@export_group("Chão")
@export var ground_light: Color = Color8(227, 187, 120)
@export var ground_dark: Color = Color8(214, 170, 102)
@export var road_light: Color = Color8(93, 98, 102)
@export var road_dark: Color = Color8(87, 92, 96)
@export var rumble_light: Color = Color8(242, 242, 242)
@export var rumble_dark: Color = Color8(200, 48, 44)
@export var lane_line: Color = Color8(242, 242, 242)

@export_group("Grão")
## Texturas que repetem, aplicadas em perspectiva linha a linha: tom claro na metade de
## cima, tom escuro na de baixo (as mesmas cores da paleta das cores lisas acima).
## Sem textura, o chão fica liso.
@export var ground_texture: Texture2D
@export var road_texture: Texture2D
## Texels da textura por metro no mundo.
@export var grain_texels_per_m: float = 8.0

@export_group("Fundo")
## Camadas de trás para a frente (céu primeiro).
@export var backdrops: Array[BackdropLayer] = []

@export_group("Objetos de beira")
## Textura por tipo (RoadsideObject.kind), com a base no pé da imagem.
@export var object_textures: Dictionary[StringName, Texture2D] = {}
## Altura no mundo, em metros, por tipo: define a escala do sprite.
@export var object_heights_m: Dictionary[StringName, float] = {}

@export_group("Ambiente")
## Quadros da palha seca que rola pela pista (vazio = sem palha).
@export var tumbleweed_frames: Array[Texture2D] = []
@export var tumbleweed_height_m: float = 0.9
## Cor da poeira levada pelo vento (alpha 0 = sem poeira).
@export var dust_color: Color = Color(0, 0, 0, 0)
## O tema tem tremor de calor no horizonte.
@export var heat_haze: bool = false

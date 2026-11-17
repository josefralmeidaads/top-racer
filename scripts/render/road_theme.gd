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
## Sombra dos objetos no chão.
@export var shadow_color: Color = Color8(170, 115, 57)
## Penumbra (ponta e bordas da sombra comprida da tarde), um tom mais claro que a sombra.
@export var shadow_soft_color: Color = Color8(190, 135, 70)

## Orla (pistas/06, segmentos `seafront`): pedras do calçadão (escura, clara e o tom médio
## ao longe) e as listras da areia. Sem orla, ficam sem uso.
@export var promenade_dark: Color = Color(0, 0, 0, 0)
@export var promenade_light: Color = Color(0, 0, 0, 0)
@export var promenade_mid: Color = Color(0, 0, 0, 0)
@export var promenade_kerb: Color = Color(0, 0, 0, 0)
@export var beach_light: Color = Color(0, 0, 0, 0)
@export var beach_dark: Color = Color(0, 0, 0, 0)

@export_group("Fundo")
## Camadas de trás para a frente (céu primeiro).
@export var backdrops: Array[BackdropLayer] = []

@export_group("Objetos de beira")
## Tamanhos prontos por tipo (RoadsideObject.kind), com a base no pé da imagem.
@export var object_sizes: Dictionary[StringName, SpriteSizes] = {}
## Altura no mundo, em metros, por tipo: define a escala do sprite.
@export var object_heights_m: Dictionary[StringName, float] = {}

## Desenho usado quando o objeto está à esquerda da pista (offset < 0), por tipo: o poste de
## luz espelhado, com a luminária virada para a pista (pistas/07). O tipo no traçado e a
## colisão não mudam; só o sprite.
@export var left_variants: Dictionary[StringName, StringName] = {}

## Marco que acende à noite (pistas/07g): o Cristo com o refletor na cor do mês. Um desenho por
## cor (MonthLights.color_name), desenhado por cima da troca de paleta, com o pé do marco em
## `landmark_light_anchor`. Vazio = a pista não tem.
@export var landmark_light_key: StringName = &""
@export var landmark_lights: Dictionary[StringName, Texture2D] = {}
@export var landmark_light_anchor: Vector2i = Vector2i.ZERO

@export_group("Fora da pista")
## O que fica fora do asfalto: decide o que o pneu levanta (areia, grama ou neve).
enum Ground { SAND, GRASS, SNOW }
@export var ground: Ground = Ground.SAND
## Cores do que o pneu levanta fora da pista (claro e escuro).
@export var ground_debris: PackedColorArray = PackedColorArray()

@export_group("Ambiente")
## Quadros da palha seca que rola pela pista, cada um com seus tamanhos (vazio = sem palha).
@export var tumbleweed_frames: Array[SpriteSizes] = []
@export var tumbleweed_height_m: float = 0.9
## Quadros do tufo de neve que rola no gelo, cada um com seus tamanhos.
@export var snow_roller_frames: Array[SpriteSizes] = []
## Cor da poeira levada pelo vento (alpha 0 = sem poeira).
@export var dust_color: Color = Color(0, 0, 0, 0)
## O tema tem tremor de calor no horizonte.
@export var heat_haze: bool = false

@export_group("Túnel")
## Túnel desenhado (pistas/08, TunnelRenderer): rampas de TunnelShape.TONES cores, da mais clara
## (perto da câmera) à mais escura (lá no fundo), todas da paleta. Vazio = túnel sem desenho.
## Parede: rodapé, azulejo, friso no tom da pista e concreto; teto; calçada (claro e escuro,
## em listras como o chão); luminária e a caixa dela.
@export var tunnel_kerb: PackedColorArray = PackedColorArray()
@export var tunnel_tile: PackedColorArray = PackedColorArray()
@export var tunnel_stripe: PackedColorArray = PackedColorArray()
@export var tunnel_concrete: PackedColorArray = PackedColorArray()
@export var tunnel_ceiling: PackedColorArray = PackedColorArray()
@export var tunnel_floor: PackedColorArray = PackedColorArray()
@export var tunnel_lamp: Color = Color(0, 0, 0, 0)
@export var tunnel_lamp_housing: Color = Color(0, 0, 0, 0)
## Lente da luminária desenhada pela skill pixel-art-studio (aprovada em 2026-11-17): 4 faixas ×
## 3 colunas, linha a linha, da borda de perto (em cima na tela) à de longe, da esquerda à direita;
## luz de cima à esquerda. Sem as 12 cores, a luminária deitada no teto com a lente de uma cor
## (tunnel_lamp).
@export var tunnel_lens: PackedColorArray = PackedColorArray()
## Boca na encosta: rocha, mata e concreto (5 tons cada, luz do alto à esquerda: 0 = luz).
@export var portal_rock: PackedColorArray = PackedColorArray()
@export var portal_green: PackedColorArray = PackedColorArray()
@export var portal_concrete: PackedColorArray = PackedColorArray()


## O tema tem o túnel desenhado (rampas completas).
func has_tunnel() -> bool:
	return tunnel_concrete.size() == TunnelShape.TONES and tunnel_floor.size() >= 2

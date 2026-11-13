# Sprites

Gerados por `tools/art/gen_placeholders.gd` (ADR-0006): determinísticos, sem anti-aliasing e sem gradiente suave. São **placeholders**; a arte final (ticket 14, pipeline portado do `scanline-racer`) substitui estes arquivos **com o mesmo nome e tamanho**, sem mexer em código.

```
godot --headless --path . -s res://tools/art/gen_placeholders.gd
```

| Arquivo | Tamanho | Âncora | Uso |
|---|---|---|---|
| `sky_desert.png` | 256×96 | pé da imagem no horizonte | céu do deserto (`RoadTheme.sky`), repete na horizontal |
| `dunes_desert.png` | 512×20 | pé da imagem no horizonte | dunas em parallax (`RoadTheme.horizon`), emenda sem costura a cada 512 px |
| `cactus.png` | 16×32 | base no centro do pé | objeto `cactus` (4 m de altura no mundo) |
| `sign_curve_left.png` / `sign_curve_right.png` | 16×24 | base no centro do pé | placas de curva (2,5 m) |
| `sign_pits.png` | 24×24 | base no centro do pé | placa da entrada do pit (3 m) |

A altura no mundo de cada objeto fica em `resources/themes/desert.tres` (`object_heights_m`).

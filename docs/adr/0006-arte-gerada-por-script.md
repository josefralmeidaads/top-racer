# ADR-0006: Pixel art gerada por script GDScript, com retoque no Pixelorama

**Status:** aceita (Q16, 2026-11-13)

## Decisão
- Toda a arte (carros, objetos de beira, céus/parallax, cena de pit, fonte do HUD) é **gerada por scripts GDScript** rodando headless (`--script`), **determinísticos** (seed fixa). Eles escrevem PNGs em `assets/sprites/`.
- O modelo é o pipeline do projeto do usuário `josefralmeidaads/scanline-racer` (branch `wip/car-classes`, pasta `tools/art/`):
  - `PixelCanvas` e painters por tipo (carro, objetos, fundo, fonte);
  - **uma paleta** do projeto (`assets/palette/`);
  - verificadores de paleta, encaixe de fundos e âncora dos carros;
  - um `generate.ps1 -Verify` que gera duas vezes e falha se algo mudar.
- Retoques manuais, quando necessários, no **Pixelorama** (gratuito, MIT, feito em Godot). O resultado editado entra no projeto como arquivo versionado.
- `layer-pixel-art` vale **só pelas regras**: grade explícita, número de cores explícito, sem anti-aliasing, blur, gradiente ou sombra suave, fundo transparente. O serviço pago do Layer não é usado.
- Nomes e tamanhos de sprite estáveis, documentados em `assets/sprites/README.md`, para a arte final poder substituir a placeholder sem mexer em código.

## Consequências
O ticket 14 porta e adapta esse pipeline: 4 carros vistos de trás em vários tamanhos, deserto, placas de curva e cena de pit.

## Nota (2026-11-13)
Pipeline portado e em uso: paleta `TopRacerPalette` (44 cores em 5 bits por canal, o limite do SNES), `PixelCanvas` e `PixelFont` em `scripts/art/`, painters e verificadores em `tools/art/`. Fidelidade ao clima do original vem da **composição** (horizonte, largura da pista, densidade da beira, medidos nos quadros gravados) e da restrição de hardware; desenhos e cores continuam nossos.

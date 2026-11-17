# Fontes geradas por IA externa (teste do Pixel Engine, ticket carro-f40/01)

Exceção em teste ao ADR-0006 (arte gerada por script): estes PNGs foram gerados pelo Pixel Engine
(pixelengine.ai) em 2026-11-17, a pedido do usuário. O jogo não os usa direto: `tools/art/f40_art.gd`
(determinístico, rodado pelo `gen_sprites.gd` e pelo `make_car_sheet.gd`) leva o desenho à paleta e
a todos os estados de um carro. A F40 saiu do jogo em 2026-11-17 (decisão do usuário; arquivos mantidos), então não há exceção ao ADR-0006 registrada.

| Arquivo | Origem | Uso |
|---|---|---|
| `f40_traseira_pixel_engine.png` | `nb_pro`, edição da grade 3×3 do vermelho (36 créditos) | folha de trás e de longe |
| `f40_cima_60x40_pixel_engine_usuario.png` | gerada pelo usuário no site, já em 60×40 (escolhida por ele) | vista de cima (pit), sem redução |
| `f40_cima_pixel_engine.png` | `nb_flash_2_1`, edição da vista de cima do vermelho (12) | referência (a primeira tentativa; reduzida perdia detalhe) |
| `f40_cima_pixel_engine_usuario_219.png` | gerada pelo usuário no site (Nano Banana 2.1), 219×219 | referência |

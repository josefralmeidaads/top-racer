Status: done (vídeo aguardando aprovação do usuário)
Type: feature
Blocked by: 01
Spec: ../spec.md

# 03 — Chuva com respingos e spray

## O que construir
Na chuva e na tempestade: respingos em anel no asfalto e no chão (partículas só com cores da paleta, perto da câmera, mais densos na tempestade) e spray atrás dos pneus de quem anda rápido (carro do jogador e pelotão). Nada na "lente".

## Critérios de aceite
- Teste: respingos só com chuva/tempestade; densidade da tempestade maior; spray proporcional à velocidade.
- Vídeo: chuva e tempestade antes/depois; aprovação.

## Comments

### 2026-11-16 — done
Já havia respingos simples (4 quadros ampliados 2×, em blocos) e spray só no carro do jogador. Agora:
- **Respingos em coroa** (`DesertProps.rain_splash_sheet`): 6 quadros no tamanho deles, sem ampliar — gota caindo → batida → coroa subindo dos dois lados → coroa aberta com gotas no alto → anel no chão → anel se desfazendo; folha de perto 11×8 (`splash_near_sheet.png`) e de longe 7×5 (`splash_far_sheet.png`). Material de partícula próprio (6 quadros); a neve continua com a folha de 4 quadros.
- **Tempestade mais densa**: `WeatherPreset.rain_density` (chuva 1, tempestade 1,7) multiplica gotas e respingos.
- **Spray do pelotão**: novo quadro `spray` na folha de efeitos de longe (`CarArt.spray`, `FarCarEffects.spray`, 4 quadros por tamanho: 2 fracos, 2 fortes) — leque de névoa saindo de cada pneu de trás para fora e para a câmera, miolo cinza-claro, sombra fria embaixo, gotas brancas espaçadas na borda; de longe vira um tufo. `RoadView.spray_frame`: só com pista molhada, acima de 30 km/h; forte acima de 120 km/h. O spray do jogador (partículas) continua como estava.
- Revisor de pixel art (HOLD, 63) → corrigido: coroa sem o jato central (não lê mais como "carinha"), miolo do chão vazio, pontas presas à base, gota caindo com a cabeça embaixo, anel com o arco de perto aceso; spray refeito como névoa (miolo `CLOUD`, borda em xadrez que rareia, afunila para cima, fronteira fria serrilhada, gotas 1×2 em leque saindo do pneu, nada nas bordas do quadro) e mais claro que a faixa clara do asfalto.
- Testes: `tests/unit/test_rain_fx.gd` (5). 313 verdes, smell_check 0, determinismo/paleta/emenda ok.
- Vídeos: `previas\pistas\pistas03_chuva_antes_depois.mp4`, `pistas03_chuva_ampliada.mp4` (3×), `pistas03_tempestade.mp4`.

### 2026-11-16 — pedido do usuário: o spray do pelotão no seu carro e no rival
"Esse efeito ficou top": o carro do jogador (metade de cima) e o rival (metade de baixo) agora usam o mesmo leque de névoa do pelotão no tamanho grande (`PlayerCarView` → nó `WaterSpray`, quadros `FarCarEffects.spray(0, f)`, `RoadView.spray_frame`), na frente da carroceria, centrado entre os pneus de trás, com a linha do chão do quadro na do carro; some fora da pista. As partículas `Spray` ficam só para o pó de gelo. Teste `test_asfalto_molhado_joga_agua_dos_pneus` atualizado. Vídeos `pistas03_spray_jogador_rival.mp4`, `pistas03_spray_jogador_ampliado.mp4`, `pistas03_tempestade.mp4`.

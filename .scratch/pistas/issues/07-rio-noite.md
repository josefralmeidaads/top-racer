Status: in-progress
Type: feature
Blocked by: 05, 06
Spec: ../spec.md

# 07 — Rio: noite e iluminação

## O que construir
Noite/escuro do Rio: janelas acesas nos prédios, Cristo iluminado, luzes nos morros, reflexo das luzes no mar; postes acesos e faróis como em Las Vegas.

### Pedidos do usuário (2026-11-16, depois do 05)
- Postes **acesos** (lâmpada + luz no chão, como em Las Vegas) em noite, escuro e tempestade (e túnel); prédios do fundo com janelas acesas.
- **Cristo com refletor**, mais detalhado e polido. A **cor do refletor segue a campanha do mês** (só no refletor do Cristo; o resto da iluminação não muda):
  Jan Branco, Fev Roxo, Mar Azul-marinho, Abr Azul, Mai Amarelo, Jun Vermelho, Jul Amarelo, Ago Dourado, **Set Amarelo**, **Out Rosa**, **Nov Azul**, Dez Vermelho (calendário completo, escolha do usuário).
- **De onde vem o mês:** as duas formas — automático pelo mês real (data do computador) **ou** escolhido (`--month=N` e uma tecla de prévia agora; opção nos menus na fase 2). Lógica pura e testável (mês → cor), fora da cena.
- **Quando acende:** igual aos postes — noite, escuro e tempestade; apagado de dia, na tarde e na chuva.
- Capricho máximo no pixel (pedido do usuário: "detalhes absurdos", especialista em pixel art).

## Critérios de aceite
- Teste: `lit_map` diferente do `palette_map` nas cores novas.
- Testes: cor do refletor para os 12 meses; mês automático × escolhido; refletor apagado de dia/tarde/chuva e aceso em noite/escuro/tempestade; postes do Rio acesos nesses climas.
- Vídeo noite/escuro/tempestade; aprovação.

## Comments

### 2026-11-16 — etapa 07a feita (pedido do usuário, TDD + revisão)
- **Poste à esquerda da pista espelhado**: `RoadTheme.left_variants` (tipo → desenho quando `offset < 0`; o tipo no traçado e a colisão não mudam). `street_lamp_left` (`desert_props.street_lamp(1)`): braço e luminária para a direita (para a pista), coluna/base/luminária repintadas com a luz de cima à esquerda; o de Las Vegas idêntico byte a byte. A luz do poste sai da luminária espelhada (`RoadView.lamp_light(..., mirrored)`).
- **Coqueiros pendem para a pista** dos dois lados (`palm_tall_left`, `palm_short_left`, mesma luz).
- **Nada de poste "em cima do outro"**: postes e placas do mesmo lado e quase na mesma linha lateral se empilhavam ao longe. `TrackBuilder.clear_of_tall(side, offset)` (6 segmentos / 0,5 largura) filtra os postes de Las Vegas e do Rio; placas de rua do Rio mais para fora (2,0). Teste nas duas pistas.
- **Postes acesos até longe**: `MAX_POOLS` 16 → 32 (Rio tem postes dos dois lados; os de longe ficavam sem luz no chão). Lente LAMP presente em todos os tamanhos prontos (conferido).
- Revisão de direção de todos os sprites: placas de curva já têm um tipo por lado (chevron aponta a curva); placa PITS só à direita; outdoors, quiosque, banca, posto, guarda-sóis, mureta e vegetação não têm "frente" que precise apontar para a pista; sombras já tratam os dois lados (`RoadsideRenderer.clip_off_road`, sombra comprida da tarde a partir do ponto de fuga).
- Testes: `tests/unit/test_lamp_side.gd` (4). Total 350 GUT; `smell_check` 0; `generate.sh --verify` ok.
- Imagem `previas\pistas\pistas07a_postes_coqueiros_climas.png` (dia, tarde e noite; largada, começo e meio da orla).
- **Falta no 07**: janelas acesas nos prédios do fundo, Cristo com refletor na cor da campanha do mês (decisões acima), luzes nos morros e reflexo no mar.

### 2026-11-16 — etapa 07b (pedido do usuário: "os postes continuam sem iluminação")
- A luz no chão existia, mas a lâmpada era só 1–2 px amarelos: o poste parecia apagado. Agora a lâmpada acesa tem **halo** (`lamp_heads[k].z` = raio, `RoadView.LAMP_GLOW_*`; shader `lamp_glow`: miolo LAMP e borda pontilhada SUN), em todo clima com `lamp_pools` (noite, escuro, tempestade, gelo à noite em Las Vegas; túnel do Rio terá luzes no teto, sem postes — ticket 08). Las Vegas conferido: luz igual a antes + halo.
- Testes: 2 novos em `test_lamp_side.gd`. Total 352 GUT.
- Vídeos: `previas\pistas\pistas07b_postes_noite_antes_depois.mp4`, `pistas07a_postes_escuro_e_tempestade.mp4`, `pistas07a_dia_x_tarde.mp4`; imagens `pistas07a_postes_acesos_noite_escuro_tempestade.png`, `pistas07b_las_vegas_noite_antes_depois.png`.

### 2026-11-16 — etapa 07c (pedido do usuário: luz dos postes "estranha" e halo subindo do horizonte)
- **Luz no chão em perspectiva**: antes o círculo tinha raio lateral de 9 m (quase a pista toda) e raio vertical sem perspectiva: de perto virava uma faixa enorme e achatada, cortada nas bordas (calçadão/asfalto). Agora `lamp_pool_m` = (4,5 m lateral, 4 m de profundidade) e o raio vertical vem das linhas da tela do chão a ±4 m (`RoadView.lamp_light(..., pool_rows)` com `ground_y_at`): círculo embaixo da luminária, achatado longe e alto perto; o facho sai da lâmpada até ele. Com o farol do carro, a luz se mistura (o farol tem prioridade onde se cruzam).
- **Halo só com o poste visível**: sem halo em poste com menos de 24 px de altura na tela (`LAMP_GLOW_MIN_SPRITE_PX`); raio 1,5–4 px. Acabaram as "luzes no horizonte" subindo com o poste.
- Conferido nas duas pistas em todos os climas com luz: Rio (noite, escuro, tempestade) e Las Vegas (noite, escuro, tempestade, gelo à noite). Rio não tem gelo/neve; túnel do Rio terá luzes no teto (ticket 08).
- Testes: 3 novos em `test_lamp_side.gd` (perspectiva, halo só de perto, raio ≤ meia pista). Total 354 GUT; `smell_check` 0.
- Vídeos: `previas\pistas\pistas07c_rio_noite_luz_antes_depois.mp4`, `pistas07c_rio_escuro_e_tempestade.mp4`, `pistas07c_las_vegas_noite_antes_depois.mp4`, `pistas07c_las_vegas_tempestade_e_gelo_noite.mp4`; imagem `pistas07c_luz_antes_depois.png`.

### 2026-11-16 — etapa 07d (pedido do usuário: halo fora da lente e "subindo")
- Causa: a lente estava numa posição fixa do tamanho original (24×64) e era aplicada a qualquer tamanho pronto (12×32, 8×20…): nos tamanhos reduzidos o halo caía ao lado/abaixo da lente. Agora `RoadView.lens_center(texture)` acha o centro dos pixels LAMP **na própria textura** (cache por textura) e o halo (e a luz) saem dali, nos dois lados da pista. Halo só com o poste ≥ 28 px na tela. Iluminação (facho e círculo no chão) sem mudança de regra.
- Testes: 2 novos em `test_lamp_side.gd` (halo na lente em todos os tamanhos e nos dois lados; lente do poste grande). Total 356 GUT.
- Vídeos: `previas\pistas\pistas07d_rio_noite_halo_antes_depois.mp4`, `pistas07d_rio_tempestade_halo_antes_depois.mp4`, `pistas07d_las_vegas_noite_halo_antes_depois.mp4`, `pistas07d_las_vegas_escuro_halo_antes_depois.mp4`; imagem `pistas07d_halo_na_lente_antes_depois.png` (ampliada).

### 2026-11-16 — etapa 07e (bugs achados pelo usuário: F3 e zebra tremendo)
- **F3 não trocava a pista no jogo**: o jogo abre por `main.tscn` (com a corrida dentro) e o F3 só agia com a corrida como cena principal (como nas prévias gravadas). `RaceScene.switches_track_in(caminho)` libera em `main.tscn` e `race.tscn`, nunca nos testes. `race.gd` ganhou `class_name RaceScene`. Teste `tests/unit/test_track_switch.gd`.
- **Zebra tremendo nas curvas** (as duas pistas, todos os climas): cada borda era arredondada sozinha; na curva o centro anda frações de pixel a cada quadro e a largura da zebra pulava 1 px. Agora `RoadRenderer.row_edges` arredonda a borda esquerda do asfalto uma vez e soma larguras inteiras que só dependem da largura da pista (asfalto, zebra ≥ 1 px, pit lane); faixas centrais com `lane_span` (largura fixa); calçadão e `edge_span` usam as mesmas bordas. Medido nos quadros (linhas 40–104, largura que muda 1 px de um quadro para o outro): Rio, curva 28,2% → 3,4% (= reta); Las Vegas, curva 45,8% → 7,3% e 14,7% → 4,2%. Visual idêntico fora disso. Teste `tests/unit/test_row_edges.gd` (4).
- 363 GUT; `smell_check` 0. Vídeos: `previas\pistas\pistas07e_zebra_curva_camera_lenta.mp4` (ampliado, câmera lenta), `pistas07e_zebra_las_vegas_antes_depois.mp4`, `pistas07e_zebra_rio_antes_depois.mp4`.

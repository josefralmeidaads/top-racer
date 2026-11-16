Status: done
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

### 2026-11-16 — etapa 07f (usuário: "a pista ainda treme nas curvas jogando; nos vídeos não")
Comparado com o original no emulador (stable-retro compilado do GitHub só com o núcleo do SNES; a REA e o Ghidra não leem o 65816 do SNES, então a verificação foi de comportamento, quadro a quadro, com a ROM do usuário):
- **Original**: redesenha a pista todo quadro (60 Hz travado no vídeo do SNES; 71 de 1997 quadros repetidos) e a borda da zebra numa curva inverte o sentido em **1,6%** dos quadros.
- **Causa 1 (jogando)**: o simulador anda em passos fixos de 1/60 s e a tela desenhava no ritmo do monitor **sem interpolar**: num monitor de 144 Hz (ou com quadros irregulares), 16,8% dos quadros repetiam e a câmera andava aos solavancos; nos vídeos (60 quadros exatos) não aparecia. Agora `CarState.prev_track_z_m/prev_x` + `z_at/x_at` e `RaceSimulator.render_alpha()`: câmera e pelotão desenhados entre o passo anterior e o atual (`race.gd _follow`, `RoadView.render_alpha`). A 144 Hz: 0% de quadros repetidos.
- **Causa 2 (curva)**: o desvio da curva era medido do começo do segmento da câmera (com só o dx parcial), não da câmera: a cada 5 m as linhas de longe pulavam de lado. `RoadProjection.build_strips` começa com x = curva·k·frac² (câmera em x = 0; pista contínua na divisa). Zebra numa curva do Rio (linha fixa): **1,9% → 1,3%** (original 1,6%); Las Vegas, volta: 15,1% → 7,6%.
- O piloto automático da IA (usado nos vídeos) costura de propósito: isso move o carro, não é tremor da pista.
- Testes: `test_render_interpolation.gd` (4), `test_curve_continuity.gd` (2); 2 testes de cena passaram a esperar a posição desenhada. Total 369 GUT. Medidor: `tools/analise-original/tremor_zebra.py`.
- Vídeos: `previas\pistas\pistas07f_144hz_camera_lenta_antes_depois.mp4`, `pistas07f_rio_curva_60hz_antes_depois.mp4`, `pistas07f_las_vegas_curva_60hz_antes_depois.mp4`; original (fora do git): `referencia\original\videos\top_gear_original_curvas.mp4`.

### 2026-11-16 — etapa 07g: Cristo com refletor na cor do mês
- `MonthLights` (puro): 12 meses → cor da campanha (calendário completo), `resolve` (mês escolhido vale mais que o do computador), `next_month` (F4), `label` ("OUTUBRO ROSA").
- Arte: `rio_background.CRISTO` (desenho único do Cristo em tons; o de dia não mudou) e `cristo_lit(rampa)`: estátua na rampa da cor (luz de baixo: manto e pedestal claros), halo pontilhado colado e auréola rala (a cruz continua legível), topo da pedra lambido pela luz. 8 cores (`background/cristo_lit_<cor>.png`, 1:1): branco, roxo, azul-marinho, azul, amarelo, vermelho, dourado, rosa — só cores da paleta.
- Render: `RoadTheme.landmark_light_key/landmark_lights/landmark_light_anchor` e `BackdropLayer.landmark_rows` (linha do pé, achada na textura). `RoadView` desenha o Cristo aceso **depois da troca de paleta** (cores finais, como o carro), alinhado com o panorama; aceso onde a luz dos postes acende (noite, escuro, tempestade), apagado de dia/tarde/chuva e no túnel; só no Rio. `set_month(m)`.
- Mês: `--month=N` na linha de comando; **F4** (prévia) troca o mês na corrida, com o aviso "MES: OUTUBRO ROSA [F4]". A ação `month_next` é criada pelo jogo ao iniciar (`RaceScene.ensure_month_action`), sem mexer no project.godot. Escolha automático/manual no menu da pista: **ticket 10** (novo).
- Testes: `test_month_lights.gd` (8) e 1 em `test_track_switch.gd`. Total 377 GUT.
- Vídeo `previas\pistas\pistas07g_cristo_refletor_noite_escuro_tempestade.mp4`; imagens `pistas07g_cristo_cores_dos_meses.png`, `pistas07g_cristo_refletor_ampliado.png`.
- (07h feita abaixo.)

### 2026-11-16 — etapa 07h: Cristo, Corcovado, Pão de Açúcar, prédios e luzes da noite (referências de pixel art do usuário)
- **Composição escolhida pelo usuário** (o céu tem ~30 px): Cristo de **14 px** (cabeça com cabelo e barba, braços de 13 px com a manga caída, manto, túnica, pedestal de 5 px com porta, plataforma com escadaria) sobre o **Corcovado de ~18 px**. O cume é uma **agulha de granito de 3 px** que alarga ~2 px por linha (o pedestal sobra 1 px de cada lado): o Cristo é um monumento no cume, não uma base em cima do morro (pedido do usuário). `rio_background.CRISTO_ROWS` (texto), `cristo_pixels()`, `CORCOVADO_TOP`, `CRISTO_HEAD = 13`.
- **Granito rosado** (5 cores novas na paleta, agora 111: `GRANITE_HI/LIGHT/–/DARK/SHADOW`, realce quente e sombra violeta): Corcovado com lajes em diagonal (quina ao sol, rachaduras curtas, pé da laje na sombra da mata), paredão da direita mais escuro, **mata em bolotas** (`_forest_px`: células 4×3 desencontradas, topo lima, vão de sombra sorteado) nas bordas, no pé e nas faixas; Pão de Açúcar no mesmo granito, com escorridos quebrados e mata em bolotas no pé e no Morro da Urca; bondinho com os dois carrinhos e as estações com luz.
- **Cristo aceso** (`cristo_lit`, 31×26, 8 cores do mês): **mesma silhueta do apagado**; a luz vem **do pé, como um refletor** (túnica clara, cabeça e braços esmaecendo para cima); base sem brilho (sem fachos nem pedra acesa: o usuário achou que parecia uma base sobre a montanha); halo = auréola em volta da cabeça.
- **Noite**: janelas dos prédios da orla (~55% acesas, quentes e laranja), letreiros dos hotéis, postes da avenida, casinhas nos morros com janela, reflexo das luzes no mar perto da areia, luz no bondinho e nas estações; janelas acesas também na **tempestade** (`LAMP_ON`). Granito vira silhueta à noite (mapas `NIGHT`, `DUSK`, `RAIN`). Postes da pista **não foram mexidos** (pedido do usuário).
- Morros da frente mais baixos perto do Corcovado (raio 56) para a montanha aparecer quando a pista passa por ela.
- Revisor de pixel art (pixel-art-studio): HOLD 64 na primeira versão; as 6 correções aplicadas (cume em ponta, estátua em tons limpos, fachos/halo, rachaduras em vez de listras, bolotas na Urca e no Pão).
- Testes: `tests/unit/test_rio_fundo.gd` (5: rampa do granito com giro de matiz, Cristo de 14 px com o pé no cume, granito e mata no Corcovado e no Pão, noite apaga o granito, Cristo aceso com a mesma silhueta e base sem brilho). Total 382 GUT; arte: determinismo, paleta 111, emenda 0; `smell_check` 0.
- Vídeos: `previas\pistas\pistas07h_rio_cristo_climas_e_cores.mp4` (Cristo em dia, tarde, chuva, noite, escuro, tempestade; orla de dia/noite/escuro/tempestade; as 8 cores do mês), `pistas07h_rio_fundo_dia_antes_depois.mp4`, `pistas07h_rio_fundo_noite_antes_depois.mp4`; imagens `pistas07h_cristo_corcovado_pao.png`, `pistas07h_cristo_aceso_8_cores.png`.

### 2026-11-16 — etapa 07i: bondinhos do Pão de Açúcar andando (pedido do usuário)
- Os bondinhos saíram da textura e viraram uma camada animada: `CablewayView` (Node2D com um `Sprite2D` por bondinho), filha da camada distante (rola com o panorama e passa pela troca de paleta do clima: de dia a faixa de vidro, à noite a janela LAMP acesa).
- Dois trechos de cabo como no Rio: **Praia Vermelha → Morro da Urca** (cabo rente à encosta) e **Urca → ombro do Pão** (`rio_background.cableways(pao)`, a mesma linha pinta o cabo na textura e guia os bondinhos; `BackdropLayer.cableways`). Dois bondinhos por trecho em sentidos opostos (um sobe enquanto o outro desce, cruzando no meio), viagem de 10 s com partida e chegada suaves e 2,5 s de parada nas estações (`CablewayView.car_t`); os trechos têm horários desencontrados para não chegarem juntos na Urca. Estações (Praia Vermelha, Urca, Pão) com janela LAMP.
- Bondinho 3×2 com a haste na roldana: teto vermelho com brilho à esquerda e a quina na sombra, faixa de vidro LAMP e a coluna escura.
- Testes: `tests/unit/test_cableway.gd` (7). Total 389 GUT; `smell_check` 0; arte: determinismo, paleta 111, emenda 0.
- Vídeos: `previas\pistas\pistas07i_rio_volta_completa_6_climas.mp4` (volta inteira do Rio em dia, tarde, chuva, noite, pista escura e tempestade: Cristo, orla com os prédios, Pão com os bondinhos, casinhas nos morros, túnel), `pistas07i_bondinhos_pao_ampliado.mp4` (Pão de Açúcar ampliado em todos os climas, bondinhos subindo e descendo).

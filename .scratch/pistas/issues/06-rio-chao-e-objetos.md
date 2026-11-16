Status: done
Type: feature
Blocked by: 04
Spec: ../spec.md

# 06 — Rio: chão e objetos da beira

## O que construir
Chão: calçadão de ondas pretas e brancas + areia na orla; grama e encosta verde no resto. Objetos novos: coqueiros (alto e baixo), quiosque, guarda-sol, posto de salva-vidas, banca de jornal, mureta da orla, placa de rua azul; reaproveitados: placas de curva, postes, passarela, outdoor (arte nova). Tamanhos prontos (`SpriteSizes`).

## Critérios de aceite
- Testes: só os objetos da ficha aparecem no Rio; sólidos/não sólidos certos.
- Imagem das peças ampliadas + vídeo; quality_check e revisor; aprovação.

## Comments

### 2026-11-16 — feito (TDD, pixel-art-studio + revisor, code-review)
- **Chão da orla**: `SegmentData.seafront` (`TrackBuilder.mark_seafront`; Rio 80–179). `RoadRenderer` pinta à esquerda, linha a linha e em perspectiva, o **calçadão de ondas** pretas e brancas (`Promenade`, puro: faixas de 0,7 m que ondulam a cada 3,6 m, mais fortes no meio; ao longe tom médio, sem moiré), o meio-fio e a **areia** em listras até a borda da tela. Cores no tema (`promenade_*`, `beach_*`: GREY_DARK/BONE/GREY/GREY_LIGHT, SAND_LIGHT/SAND).
- **Objetos novos** (`tools/art/rio_props.gd`): coqueiro alto e baixo (tronco curvo com anéis, copa de folhas caídas com folíolos, cocos), capim, arbusto tropical com hibiscos, quiosque (cobertura, letreiro COCO, vidro com reflexos, cocos com canudo, lâmpadas LAMP), guarda-sóis vermelho/branco e amarelo/azul (domo em gomos), posto de salva-vidas 5 (cabine elevada, janelão, escada, mastro, luz de dentro), banca de jornal (toldo, revistas), mureta da baía, placa de rua azul "AV. PRAIA", outdoors COCO GELADO e RADIO PRAIA FM. O tema do Rio só tem esses + poste de luz e placas (`make_rio_theme.gd`); nada de cacto, pedra, poste de madeira ou outdoor de cassino.
- **Distribuição** (`RioTrack`): orla com coqueiros na beira do calçadão, quiosques e postos na areia, guarda-sóis espalhados, bancas e placas do lado da cidade; mureta 182–219; capim denso, arbustos, coqueiros perto e bosques ao fundo no resto. `scatter_mix`/`row` aceitam um filtro `only` (só na orla / fora dela); `TrackBuilder.has_room`.
- Sólidos (`TuningData.solid_objects`): coqueiros, quiosque, posto, banca, mureta, placa, outdoors; capim, arbusto e guarda-sóis não.
- Revisor de pixel art: quiosque, posto, placas e outdoors PASS; 8 correções aplicadas (toldo com contorno, capas com cabeçalho de 2 px, guarda-sol em domo com sombra por gomo, cocos fora dos anéis, capim sem furos, arbusto em 3 domos, hibisco em cruz, travas 1:1 e pé da mureta).
- Testes: `test_promenade.gd` (5) e 3 novos em `test_rio.gd` (só objetos do Rio, sólidos certos, praia só na orla e na areia). Total 344 GUT; `smell_check` 0; `generate.sh --verify` ok (paleta 106).
- Vídeo: `previas\pistas\pistas06_rio_chao_objetos_antes_depois.mp4`; imagens `pistas06_pecas_do_rio.png` e `pistas06_orla_x4.png`.

### 2026-11-16 — ajuste pedido pelo usuário (06b)
- **Calçadão até o fim da vista, como o asfalto**: antes, ao longe as faixas viravam cinza médio (parecia que o calçadão "ia carregando"). Agora as faixas dobram de largura com a distância (nível de detalhe, `Promenade.stripe_m`, mínimo 2 px) e a onda some só quando a linha da tela pula 1/4 de onda; o tom médio só aparece se o calçadão inteiro tiver menos de 2 px. Testes novos em `test_promenade.gd`.
- **Polimento das peças** (pixel-art-studio + revisor, 2 rodadas): coqueiros com pé inchado e raízes, anéis em sorriso, escamas e fenda no tronco, folhas penteadas com folíolos dos dois lados, folhas secas penduradas, bainhas e cacho de 5 cocos; capim com leque aberto, lâminas que tombam, folhas secas e pendões; grama rasteira nova (`grass_patch`, trevos e flores, não sólida) espalhada perto da pista; outdoors do Rio com ilustração (coco aberto com canudo e gotas geladas; pôr do sol no mar com torre e ondas de rádio), luminárias pescoço-de-ganso (LAMP), parafusos com ferrugem e mastro em I.
- 346 GUT; `generate.sh --verify` ok. Vídeo `previas\pistas\pistas06b_calcadao_e_polimento_antes_depois.mp4`; imagens `pistas06b_calcadao_antes_depois.png` e `pistas06b_pecas_polidas.png`.

Status: ready-for-agent
Label: spec

# Spec — Fatia vertical do TOP_RACER: uma corrida completa no deserto

> Gerada pela skill `to-spec` a partir da sessão `docs/grill-me/sessao-01-respondida-com-rea.md` e da análise `docs/referencia/analise-top-gear.md`. Decisões Q5, Q15, Q16 e Q19 respondidas em 2026-11-13 (ADRs 0005–0007); recorte de 14 tickets aprovado.

## Problem Statement

Quero um jogo de corrida 2D pseudo-3D, em pixel art, que tenha a sensação e as regras do clássico de 16 bits que eu analisei: velocidade, combustível, pit stop, nitro, rival e campeonato. Tudo com conteúdo nosso. Hoje o projeto só tem uma cena vazia. Antes de produzir 32 pistas, preciso provar que **uma corrida inteira** funciona e é divertida.

## Solution

Uma pista de deserto (Las Vegas, EUA) com 3 voltas, totalmente jogável do menu aos resultados. O jogador escolhe câmbio AUTO ou MANUAL e corre contra 19 pilotos IA e 1 rival. Ele gasta combustível, pode entrar no pit lane para reabastecer numa cena vista de cima, usa até 3 nitros, bate e sai da pista com as mesmas consequências medidas no original, vê um HUD completo e termina numa tela de resultados com pontos e aviso de classificação. A arte é placeholder e os efeitos sonoros são nossos.

## User Stories

1. Como jogador, quero ver uma tela de local antes da corrida (cidade, mapa, distância por volta, recorde e voltas), para saber o que me espera.
2. Como jogador, quero um sobrevoo da pista antes da largada, para conhecer o traçado.
3. Como jogador, quero uma contagem 3-2-1-GO!, para largar no momento certo.
4. Como jogador, quero largar no fundo do grid de 20 carros, para ter o desafio de escalar posições.
5. Como jogador, quero acelerar, frear e esterçar com teclado ou controle, para dirigir com conforto.
6. Como jogador, quero escolher câmbio AUTO ou MANUAL com 5 marchas, para escolher entre simplicidade e controle.
7. Como jogador no câmbio MANUAL, quero subir e descer marcha com botões próprios e ver a rotação no HUD, para trocar no ponto certo.
8. Como jogador, quero sentir a pista me empurrar para fora nas curvas se eu não esterçar, para que dirigir exija atenção.
9. Como jogador, quero ver placas de curva com chevrons antes das curvas, para me antecipar.
10. Como jogador, quero ficar limitado a ~66 km/h fora da pista, para que errar custe caro, mas não acabe a corrida.
11. Como jogador, quero perder velocidade e ser empurrado de lado ao bater num carro ou objeto, para que colisões tenham peso.
12. Como jogador, quero 3 nitros por corrida que me levem a ~200 km/h em pouco mais de 2 s, para ter uma arma tática de ultrapassagem.
13. Como jogador, quero que o combustível caia mais rápido quanto mais rápido eu vou, para ter que administrar o ritmo.
14. Como jogador, quero que o carro pare se o combustível acabar, para que ignorar o tanque tenha consequência.
15. Como jogador, quero ver a entrada do pit lane (placa e faixa lateral), para decidir quando reabastecer.
16. Como jogador, quero uma cena de pit vista de cima, em que o carro para e reabastece, com tanque cheio em ~11 s, podendo sair antes, para trocar tempo por combustível.
17. Como jogador, quero adversários IA que seguem a pista, ultrapassam, me atrapalham e às vezes vão ao pit, para que a corrida pareça viva.
18. Como jogador, quero um rival principal mais forte e destacado no HUD, para ter um alvo pessoal.
19. Como jogador, quero ver no HUD: mini-mapa com os carros, rotação, velocidade (km/h ou mph), cronômetro, combustível, nitros, marcha e posição, para ter todas as informações sem pausar.
20. Como jogador, quero avisos na tela ("2 VOLTAS RESTANTES", posição ao ultrapassar, "GO!"), para acompanhar a corrida.
21. Como jogador, quero pausar a corrida, para poder sair ou retomar.
22. Como jogador, quero que a corrida termine quando eu completar as voltas, para ver meu resultado.
23. Como jogador, quero uma tela de resultados com os 10 primeiros, tempos e pontos (20-15-12-10-8-6-4-3-2-1), para ver como fui.
24. Como jogador, quero ver se me classifiquei (até o 5º lugar), para saber se sigo na campanha.
25. Como jogador, quero alternar km/h e mph nas opções, para usar a unidade que prefiro.
26. Como jogador, quero ouvir o motor subindo e descendo com a rotação e as trocas, para sentir o carro.
27. Como jogador, quero efeitos de batida, nitro, pit, largada e menus feitos para o jogo, para ter um áudio próprio.
28. Como desenvolvedor, quero que a lógica da corrida rode sem cena (headless), para testá-la com GUT.
29. Como desenvolvedor, quero os números de tuning num único `Resource`, calibrados pela telemetria de referência, para ajustar o jogo sem caçar constantes.
30. Como desenvolvedor, quero a pista descrita como dados (segmentos), para criar as próximas 31 pistas sem tocar no código do render.

## Implementation Decisions

- **Render**: pista pseudo-3D por segmentos num nó 2D próprio, dentro do viewport 256×224, com sprites escalados e parallax (ADR-0001, skill `pseudo3d-road`).
- **Simulador de corrida puro** (ADR-0004): módulo sem nós que guarda o estado dos 20 carros (Z na pista, X lateral, velocidade, marcha, rotação, combustível, nitros restantes, voltas, tempo, posição, estado do pit) e avança por passo fixo de 60 Hz. Interface:
  - `step(dt, inputs_do_jogador)`
  - `get_car_state(i)` e `get_standings()`
  - sinais/eventos: `lap_completed`, `collision`, `fuel_empty`, `pit_entered`, `pit_exited`, `race_finished`.
- **Tuning** (ADR-0003): `TuningData` (`Resource`) com as fichas dos carros, curva de marchas, teto fora da pista, força centrífuga, perdas de colisão, consumo por velocidade, vazão de reabastecimento e boost do nitro. Valores iniciais vêm de `analise-top-gear.md` §5–§6.
- **Pista**: `TrackData` / `SegmentData` (`Resource`), com uma pista "Deserto 1" construída por trechos.
- **Câmbio**: AUTO troca em ≈40/77/96/130 km/h; MANUAL limita a velocidade pela marcha e mostra a rotação.
- **IA**: pilotos seguem uma linha lateral alvo com ruído, desviam de quem está à frente no mesmo segmento, usam nitro em retas e vão ao pit abaixo de um limiar de combustível. O rival tem parâmetros melhores e rubber-band leve.
- **Pit**: o trecho de pit na `TrackData` dispara a troca para a cena de pit vista de cima; o simulador congela o carro do jogador durante o reabastecimento e o libera na saída.
- **Pontos e classificação**: a tabela 20…1 e o corte em ≤5º ficam no `TuningData` (ajustáveis).
- **Entrada**: ações já existentes no `project.godot`, mais `gear_up`/`gear_down`.
- **Tela** (ADR-0005): **sempre dividida**, como no original — jogador em cima, rival embaixo, cada metade um `SubViewport` 256×112 com câmera, pista e HUD próprios.
- **Arte** (ADR-0006): gerada por script GDScript headless e determinístico (modelo `scanline-racer/tools/art`), paleta única, retoque no Pixelorama.
- **Música** (ADR-0007): Furnace → OGG em loop; placeholders por script até a trilha final.
- **Lugares** (Q19): a fatia usa **Las Vegas (EUA)**, 1,20 km por volta, 3 voltas, tema deserto.

## Testing Decisions

- Bom teste = verifica **comportamento externo** do simulador e da projeção (números que o jogador sente), não detalhes internos.
- **Seam 1 (principal): simulador de corrida**, com GUT headless. Testes de tuning com alvos e tolerâncias (ADR-0003):
  - 0–100 km/h;
  - pontos de troca do AUTO;
  - teto fora da pista;
  - centrífuga tira o carro da pista;
  - perda de velocidade na colisão;
  - consumo proporcional à velocidade;
  - pane seca para o carro em ~4 s;
  - reabastecimento de 11 s;
  - nitro 68 → ≥200 km/h em ≤2,5 s;
  - voltas e fim de corrida;
  - pontos e corte de classificação.
- **Seam 2: matemática de projeção e curva acumulada** (funções puras).
- **Seam 3: smoke de cena**: a cena de corrida abre headless, roda 600 quadros sem erro e termina uma corrida com o carro em piloto automático.
- Ainda não há testes no projeto. A skill `godot-testing` define a estrutura com GUT.

## Out of Scope

- As outras 31 pistas e 7 regiões, a campanha completa, o ranking acumulado e o save.
- Modo 2 jogadores (a tela dividida com o rival entra na fatia; o 2º jogador humano fica para a fase 4).
- Trilha final composta no Furnace e arte final retocada. A fatia usa a arte e a música geradas por script.
- Níveis de dificuldade, clima, noite, obstáculos na pista e senhas.

## Further Notes

Toda medição do original está em `docs/referencia/analise-top-gear.md`. Os vídeos, imagens e telemetria locais estão em `referencia/original/` (fora do git, ADR-0002).

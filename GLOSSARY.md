# Glossário do TOP_RACER

Termos do domínio. Use estes nomes no código, nos tickets e nos testes.

| Termo | Significado | Evitar |
|---|---|---|
| **Corrida** | Uma prova numa pista, do grid à bandeirada, com N voltas. | partida, fase |
| **Pista** | Traçado fechado de uma corrida, descrito como lista de **segmentos**. | mapa, nível |
| **Segmento** | Trecho da pista com comprimento, curva, elevação e objetos de beira. | tile |
| **Região** | Conjunto de 4 pistas com o mesmo tema visual e musical. | país, mundo |
| **Campanha** | Sequência de regiões disputada por pontos. | modo história |
| **Grid** | Posições de largada dos 20 carros. | — |
| **Volta** | Passagem completa pela linha de chegada. | — |
| **Rival** | O adversário principal, com IA melhor e destaque no HUD. | COMPUTER, chefe |
| **Piloto IA** | Cada um dos outros 18 adversários (`AiDriver`): linha própria com ruído, desvia de quem está à frente, nitro em reta, pit com pouco combustível. | bot |
| **Pelotão** | Os outros carros vistos na pista de cada metade da tela, nos tamanhos prontos de longe (`CarSheet.far_sizes`). | tráfego |
| **Ritmo** | `CarState.pace`: multiplica a velocidade máxima e a aceleração da ficha (IA abaixo de 1, rival acima). | skill |
| **Rubber-band** | Ajuste leve do ritmo do rival pela distância ao jogador (atrás acelera, muito à frente alivia). | catch-up |
| **Dificuldade** | `TuningData.difficulty` (fácil, normal, difícil); por enquanto escolhe o câmbio do rival (`rival_gearbox`: fácil AUTO, normal e difícil MANUAL, como o original). | nível |
| **Ordem de desenho** | Quem está mais perto da câmera cobre quem está mais longe, entre carros e objetos de beira (como no original); o pelotão é recortado pelos objetos mais perto (`RoadsideRenderer.cut_last`). | z-order |
| **Batida entre carros** | Quem vem atrás, mais rápido, na mesma linha, perde velocidade (×0,42) e os dois se empurram para os lados. | — |
| **Nitro** | Impulso de velocidade limitado (3 por corrida). | turbo, boost |
| **Combustível** | Recurso gasto ao acelerar; acabou, o carro para. | gasolina (em código) |
| **Pit lane** | Faixa lateral que leva ao pit stop. | box |
| **Pit stop** | Parada para reabastecer, mostrada numa cena vista de cima. | — |
| **Garrafa de nitro** | Recarga dos nitros no pit; cada corrida tem poucas (`TuningData.nitro_refills`), mostradas na mesa do box (cheias e vazias). | recarga |
| **Equipe de boxes** | Mecânicos do pit: 4 nos pneus, o frentista e o do nitro (coreografia `PitCrew`). | crew |
| **Fora da pista** | Superfície fora do asfalto; impõe teto de velocidade. | off-road |
| **Empurrão** | Deslocamento lateral temporário após batida. | knockback |
| **Centrífuga** | Deslocamento para fora da curva, crescente com a velocidade; esterçar compensa. | derrapagem |
| **Aderência** | Quanto o pneu segura, pela condição do asfalto (seco, molhado, gelo). | grip (em texto) |
| **Pneu cantando** | Arrancada, curva com G forte ou freada forte: solta fumaça branca. | burnout |
| **Piloto automático** | `Autopilot`: dirige pela linha lateral alvo; base da IA. | bot |
| **Câmbio** | AUTO ou MANUAL, 5 marchas. | transmissão |
| **Ficha do carro** | Velocidade máxima, 0–100, aderência, consumo. | atributos |
| **Classificar** | Terminar na zona de corte (≤5º por padrão) e seguir na campanha. | passar de fase |
| **Ranking** | Classificação geral por pontos dos 20 pilotos. | placar |
| **Tela de local** | Tela pré-corrida com cidade, mapa, distância, recorde e voltas. | loading |
| **Sobrevoo** | Câmera que percorre a pista antes da largada: vem de trás e para atrás do carro, no grid. | intro |
| **Roteiro da corrida** | `RaceFlow`: tela de local → sobrevoo → grid → 3-2-1 → GO! → corrida → chegada → fim. | state machine |
| **Cronômetro** | Tempo de corrida desde o GO (`RaceSimulator.race_time_s`, formato 1'03"45). | timer |
| **Telemetria de referência** | Medições do jogo original usadas como alvo de tuning. | dados do jogo |

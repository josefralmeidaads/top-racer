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
| **Piloto IA** | Cada um dos outros 19 adversários. | bot |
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
| **Sobrevoo** | Câmera que percorre a pista antes da largada. | intro |
| **Telemetria de referência** | Medições do jogo original usadas como alvo de tuning. | dados do jogo |

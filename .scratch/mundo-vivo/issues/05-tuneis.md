Status: needs-triage
Type: grilling
Blocked by: 01, 02

# 05 — Túneis

Trecho coberto: teto e paredes desenhados linha a linha, escuro com luzes no teto passando, boca do túnel na entrada e na saída (transição de luz), eco no som do motor.

Perguntas: túnel é dado da pista (`SegmentData.surface = TUNNEL`)? Faróis acendem sozinhos dentro?

## Comments

### 2026-11-14 — decisão do usuário
- Dentro do túnel o carro **liga farol e lanterna** sozinho (ambiente sem luz) e o
  **nitro ilumina o asfalto** como no escuro. Ver `08-luzes-do-carro-por-ambiente-e-nitro.md`.

### 2026-11-14 — luzes do túnel feitas (ticket 08)
- Dado da pista: `SegmentData.tunnel` (flag, não `Surface`, para poder haver túnel com pit). A luz dentro do túnel (farol, lanternas, nitro no asfalto) já funciona (`resources/weather/tunel.tres`); falta o que este ticket pede: teto e paredes linha a linha, boca com transição de luz, luzes do teto e eco do motor. Hoje a troca de luz é na hora em que o carro passa a boca.

# ADR-0007: Música composta no Furnace; placeholders por script até lá

**Status:** aceita (Q15, 2026-11-13)

## Decisão
- A trilha é composta no **Furnace** (tracker chiptune gratuito, GPL, com suporte ao chip de áudio do SNES), uma música por região. Exporta para WAV e converte para **OGG em loop** em `assets/audio/music/`.
- Alternativa leve, no navegador: BeepBox/JummBox.
- Enquanto não há trilha composta, um **gerador de placeholder por script** (sequência simples de notas, determinística) cria um loop curto por região, com o mesmo nome de arquivo da trilha final.
- Os efeitos sonoros seguem o ticket 12: motor procedural pela rotação + `rfxgen`.
- O áudio fica em dois buses: `Music` e `SFX`, com volumes separados nas opções.

# ADR-0004: Lógica de corrida em classes puras, separadas das cenas

**Status:** aceita (provisória até a confirmação da Q20)

## Decisão
- Um **simulador de corrida** em GDScript puro (`RefCounted`, sem depender de nós) contém o estado dos 20 carros (posição na pista, posição lateral, velocidade, marcha, combustível, nitro, voltas) e avança por passo fixo com as entradas.
- As cenas só **leem** o estado e desenham; a entrada do jogador vira um comando para o simulador.
- Esse é o **seam principal de testes**: os testes GUT rodam headless contra o simulador e a matemática de projeção, sem abrir janela.

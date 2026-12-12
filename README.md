# Terminal Invasion (Godot 4.8)

Roguelike deckbuilder / puzzle, estilo Lo-Fi Cyberpunk, feito a partir do GDD.

## Rodar
- Abra o Godot 4.8 -> Importar -> selecione `project.godot` -> F5.
- Ou pelo terminal: `godot --path .`

## Controles
Clique nos scripts da mão para enfileirar; clique na fila para devolver; arraste na fila para reordenar.
ESC = menu de pausa (Continuar / Reiniciar / Menu), ESPAÇO = Upload, D = Descartar, S = Ordenar mão, F11 = tela cheia, F2 = filtro CRT, M = mudo.

## Estrutura
- `scripts/balance.gd`  - todos os números de design (cartas, hardware, fases, economia, bosses)
- `scripts/scorer.gd`   - execução esquerda->direita, Dados x Clock Rate
- `scripts/game.gd`     - estado da run (autoload `Game`)
- `scripts/sfx.gd`      - sons procedurais (autoload `Sfx`)
- `scripts/ui/*`        - telas (Título, Nó, Dark Web, Fim de run: vitória/derrota) e arte geométrica desenhada em código
- `shaders/crt.gdshader`- filtro CRT (scanlines, vinheta, aberração)
- `tests/` - testes: `godot --headless --path . -s tests/test_scorer.gd`, `godot --headless --path . res://tests/test_help_overlay.tscn`, `godot --headless --path . res://tests/test_pause_menu.tscn`, `godot --headless --path . res://tests/test_victory.tscn` (vitória e derrota)

## Balanceamento (v0.2) e diferenças do GDD
Medido com o bot de teste em 96 runs: **51% de vitórias**, mortes espalhadas (Boss Final 28%, Boss 2 7%),
melhor upload típico 200-600 mil. Com os números originais do GDD o bot vencia 0 de 16.

| Item | GDD | Jogo | Motivo |
|---|---|---|---|
| Dados dos Injetores | Ping 50 / Spam 200 / DDOS 300 | 100 / 400 / 600 | Fase 2 era impossível com 5 de RAM |
| Vitória base | +5 TK | +9 TK | renda não acompanhava a escala 2x |
| Hardware | 25-30 TK | 15-20 TK | progressão travava no Boss 1 e 2 |
| +1 RAM máxima | 45 TK | 40 TK | ajuste fino da RAM tardia |
| Trava de Clock (Boss 2) | x3 | x9 | x3 anulava todas as builds |
| Reativação | reativa o anterior | não reativa outro Operador | cadeias davam 2^n (quatrilhões) |
| Boss Final | a definir | -1 RAM e 1 Descarte | "desafio extremo" (36% perdem nele) |
| Não definidos no GDD | — | 10 TK iniciais, mão 7, 3 descartes, 3 Hardwares na loja, deck inicial de 12 | |

Repetidor: "mesmo tipo" = mesma classe (Injetor/Otimizador/Operador). Todos os valores ficam em `scripts/balance.gd`.

## Depuração
`godot --path . -- --screen=node --phase=5 --tokens=60 --hw=exp_inj,mem_ram`
Telas de fim com run fictícia: `godot --path . -- --screen=victory --fakerun` ou `godot --path . -- --screen=defeat --phase=5 --fakerun`

## Teste visual automático (bot)
O bot joga uma run inteira pela interface (clica nas cartas, faz Upload/Descarte, compra na Dark Web):
`godot --path . -- --autoplay --seed=1 --boost=40 --speed=1.5 --shots=capturas`
- `--seed=N` run reproduzível, `--speed=X` velocidade, `--shots=pasta` salva capturas de cada nó/loja/fim, `--quit` fecha ao terminar.
- `--boost=N` MODO TESTE: +N Tokens a cada Dark Web (marcado na tela). Não é mais necessário para vencer.

## Idiomas e opções
- Português e inglês. Os textos ficam no código em português e passam por `L.t()` (`scripts/l.gd`);
  as traduções estão em `scripts/i18n.gd` (chave = texto em português). Na primeira execução o idioma
  segue o do Windows.
- Menu de opções: engrenagem no canto da tela de título ou OPÇÕES no menu de pausa (ESC).
  Idioma, modo de tela (janela/tela cheia), resolução da janela (1280x720 até 3840x2160, só as que cabem
  no monitor), filtro CRT e som. Tudo salvo em `%APPDATA%\Godot\app_userdata\Terminal Invasion\settings.cfg`.
- Trocar o idioma no meio de uma run reconstrói a tela sem perder a fila, a mão nem o log.
- Teste: `godot --headless --path . res://tests/test_i18n.tscn` percorre todas as telas em inglês e falha
  se algum texto ficar sem tradução. Capturas em inglês: `-- --lang=en --shot=...`.

## Exportar para Windows
`powershell -ExecutionPolicy Bypass -File tools\export_windows.ps1`
Instala os templates do Godot 4.8 (só Windows, na pasta padrão do Godot em %APPDATA%) se faltarem e gera
`Área de Trabalho\Terminal Invasion\Terminal Invasion.exe` (arquivo único, ~100 MB, dados embutidos). Preset em `export_presets.cfg`.
Ícone: `icon.ico`/`icon.png`, gerados por `python tools/make_icon.py` (Pillow); o Godot grava o .ico no .exe ao exportar.

## Instalador
`powershell -ExecutionPolicy Bypass -File tools\build_installer.ps1` → `Área de Trabalho\Instalar Terminal Invasion 0.3.0.exe`.
Usa Inno Setup 6 (`winget install JRSoftware.InnoSetup`); script em `installer/terminal_invasion.iss`, imagens do assistente
geradas por `python tools/make_installer_art.py`. Instala por usuário sem pedir administrador (ou para todos, se escolhido),
cria atalho no Menu Iniciar (e na área de trabalho, opcional) e aparece em "Aplicativos instalados" com desinstalador.

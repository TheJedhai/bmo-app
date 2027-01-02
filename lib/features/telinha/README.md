# Home Pixel (rework visual)

Primeira tela do rework visual em Flutter, a partir do quadro de design
"App na telinha" (versão Pixel, escolhida em 27/12/2026). Tudo acontece na
telinha que é o rosto do BMO: olhos no alto, o chão do jardim é o sorriso e
cada missão de hoje é uma planta que abre quando é concluída. Nada murcha.

## Como ver

- `flutter run -d chrome` e abrir `/telinha` na barra de endereço.
- A versão Pixel é o padrão do app desde 28/12/2026: a Home é a Pixel, e
  todas as outras telas entram no corpo #59B29B
  (`widgets/pixel_chassis.dart`) com as cores Pixel em `BmoColors`.
  Com `--dart-define=HOME_PIXEL=false` o app volta ao visual antigo.
- `flutter test test/telinha` compara a cena com a saída do próprio código
  do desenho (JSON gerado a partir do quadro).

## Onde fica cada coisa

- `pixel/sprites.dart`: sprites e ícones copiados do desenho.
- `pixel/face_scene.dart`: monta um quadro da cena (iPhone 90×74 e
  computador 230×76), igual ao `cena()` do desenho.
- `pixel/pixel_grid.dart`: grade de pixels e o `CustomPainter`.
- `telinha_data.dart`: `jardimProvider` = hábitos de hoje (desde 28/12/2026
  as flores respondem aos hábitos, não às missões): os 4 primeiros da lista
  viram flor (broto, meio aberta `M`, aberta) e o sorriso do chão cresce com a
  parte do dia feita. `missoesDaHomeProvider` dá as missões da coluna Missões
  (computador): atrasadas, depois as de hoje e, se sobrar lugar, as sem data;
  as feitas somem.
- `telas/pixel_habitos_screen.dart`: tela `/habitos` (grupos por período,
  semana, sequência, criar/editar) e as peças que a Home usa (`FlorMini`,
  `BolinhasHabito`, `abrirMenuHabito`). Dados em `features/habits/data/`.
- `telas/pixel_caderno_screen.dart`: tela `/caderno` do caderno de pesquisa
  (31/12/2026): últimas noites, ideias prontas com o parecer e os botões
  Aceitar, Investigar mais e Descartar (pede o motivo), em investigação com
  as bolinhas da ficha, novas e decididas. Tocar na ideia abre a ficha com as
  fontes. Dados em `features/cadernos/data/` (`GET /cadernos`, `/ideias`,
  `/noites` e `POST .../decisao`). Entra pelo botão Mais (01/01/2027).
- `widgets/pixel_mais.dart`: botão Mais, último da barra de teclas do
  computador e da fileira de lugares do iPhone. Abre uma janela (folha de
  baixo no iPhone) com as telas que não cabem na barra: Galeria e Caderno,
  listadas em `kItensDoMais`. O número de ideias prontas do caderno aparece
  no botão e no quadradinho do Caderno. A bandeira da caixa de correio é só
  das notícias.
- `telinha_home_screen.dart`: telas de iPhone e computador.
- `telinha_colors.dart`: paleta e letras da Home Pixel.
- `widgets/pixel_chassis.dart`: corpo, tela e teclas das telas internas
  (no lugar de `BmoFrame` + barras) quando `HOME_PIXEL=true`.
- `widgets/pixel_teclas.dart`: teclas, sino e ajustes usados nos dois.
- `core/theme/bmo_theme.dart`: com a flag, `BmoColors` passa para os tons
  Pixel e o corpo de texto usa Figtree.

## O que ainda falta

- Telas refeitas igual ao quadro (com a flag): Missões, Calendário, Chat
  (e a conversa de projeto), Notícias, Casa, Galeria (agora é a tela
  `/galeria`), Coding e Cofre. Ficam em `telas/` ou, no Chat e no Cofre,
  dentro das telas antigas com `const _pixel`.
- Ainda no layout antigo, só com cores Pixel: detalhe de tarefa e de run do
  Coding, configurações do projeto, Calendários e as janelas de editar
  (missão, evento, alarme, fonte, notícia completa).
- "Falar" abre o Chat; ainda não liga a voz direto da Home.
- O desenho mostra "41 vezes" por hábito; o servidor ainda não liga as
  ocorrências da mesma recorrente, então a linha mostra o prazo.
- Contadores dos lugares (Notícias não lidas, Coding) ainda não aparecem.

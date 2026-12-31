# Widgets do iPhone

Três widgets no estilo Pixel do app:

| Widget | Arquivo | Tamanho | Toque |
|---|---|---|---|
| Casa | `CasaWidget.swift` | pequeno | cômodo acende ou apaga a luz |
| Calendário | `CalendarioWidget.swift` | médio | caixinha conclui a missão |
| Jardim | `JardimWidget.swift` | médio | flor marca o hábito uma vez |

Tocar fora desses pontos abre a tela correspondente do app (`bmo://go/...`).

## Onde está cada coisa

- `../WidgetNucleo/`: tudo que não depende do iPhone (cenas em pixel, céu,
  agenda, hábitos, respostas do servidor). É um pacote Swift só para poder ser
  testado sem Xcode; o projeto compila os mesmos arquivos direto na extensão.
- Esta pasta: telas, toques, rede (`Servidor.swift`) e a última resposta
  guardada (`Memoria.swift`).

Arquivo novo precisa entrar no target `WidgetExtension` pelo Xcode: o projeto
lista os arquivos um a um.

## Testes

```bash
cd ios/WidgetNucleo && swift test
```

## Desenhos

`Desenhos.swift` é gerado a partir dos desenhos do app em Dart. Mudou flor,
bicho ou cômodo no app, rode e faça commit do resultado:

```bash
python3 tools/widgets/desenhos.py
```

## Cuidados

- **Não mudar `NomeDoWidget`**: é por esses nomes que o iPhone reconhece os
  widgets que já estão na tela de início.
- Widget não anima sozinho. O movimento vem de versões preparadas de uma vez
  (`LinhaDoTempo.swift`) e da transição ao tocar.
- Botão é `Toggle` com `SetValueIntent` e estilo próprio. `AppIntent` simples
  vira o símbolo de proibido.
- Os widgets se atualizam quando o app vai para segundo plano, depois de um
  toque neles e, fora isso, em cerca de 15 min (Casa) ou 30 min (os outros). O
  iPhone pode atrasar.

## Fontes

`Jersey15-Regular.ttf` é a mesma do app. `Figtree-SemiBold.ttf` é o peso 600
fixo da `Figtree-Variable.ttf`, porque a extensão carrega a fonte pelo nome:

```bash
fonttools varLib.instancer assets/fonts/telinha/Figtree-Variable.ttf wght=600 \
  --update-name-table -o ios/WidgetExtension/Figtree-SemiBold.ttf
```

Licenças em `assets/fonts/telinha/OFL-*.txt`.

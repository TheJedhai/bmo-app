import 'pixel_grid.dart';

/// Rosto simples do BMO (pedido de 28/12/2026): olhos são só um retângulo
/// preto; piscando (ou feliz) viram um arquinho "^"; e uma boquinha sorrindo
/// embaixo. Tudo desenhado em "pixels grandes" de [u] células, para o rosto
/// ficar com o mesmo jeitão da imagem de referência.

/// Olho aberto: 2 de largura por 3 de altura.
const kOlhoAberto = ['##', '##', '##'];

/// Olho fechado (piscando ou feliz): o arquinho da imagem.
const kOlhoFechado = ['.##.', '#..#'];

/// Boca sorrindo.
const kBocaSorriso = ['#....#', '.####.'];

/// Boca aberta, para quando o BMO está falando.
const kBocaFalando = ['.####.', '.####.'];

/// Carimba [desenho] com cada pixel virando um bloco [u]×[u] da cor [cor],
/// com o centro horizontal em [cx] e o topo em [topo].
void carimbarGrande(PixelGrid g, List<String> desenho, int cx, int topo, int u, String cor) {
  final larg = desenho.first.length * u;
  final x0 = cx - larg ~/ 2;
  for (var j = 0; j < desenho.length; j++) {
    for (var i = 0; i < desenho[j].length; i++) {
      if (desenho[j][i] == '.') continue;
      for (var dy = 0; dy < u; dy++) {
        for (var dx = 0; dx < u; dx++) {
          g.set(x0 + i * u + dx, topo + j * u + dy, cor);
        }
      }
    }
  }
}

/// Desenha os dois olhos e a boca.
///
/// [olhoY] é o centro dos olhos; a boca fica centralizada entre eles, um
/// pouco abaixo. [olha] e [desce] mexem só os olhos abertos (olhar para os
/// lados, para baixo).
void desenharRosto(
  PixelGrid g, {
  required List<int> olhosX,
  required int olhoY,
  required int u,
  required String cor,
  bool fechado = false,
  bool falando = false,
  int olha = 0,
  int desce = 0,
}) {
  for (final ox in olhosX) {
    if (fechado) {
      carimbarGrande(g, kOlhoFechado, ox, olhoY - u, u, cor);
    } else {
      carimbarGrande(g, kOlhoAberto, ox + olha, olhoY - (3 * u) ~/ 2 + desce, u, cor);
    }
  }
  final meio = (olhosX.first + olhosX.last) ~/ 2;
  final bocaTopo = olhoY + (3 * u) ~/ 2 + (u * 3) ~/ 2;
  carimbarGrande(g, falando ? kBocaFalando : kBocaSorriso, meio, bocaTopo, u, cor);
}

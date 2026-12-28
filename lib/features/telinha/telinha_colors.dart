import 'package:flutter/material.dart';

import '../../core/theme/bmo_theme.dart' show kTelaMenta, CoresTela;

export '../../core/theme/bmo_theme.dart' show kTelaMenta, CoresTela;

/// Paleta da Home Pixel (rework visual, 27/12/2026).
///
/// Fica separada de [BmoColors] de propósito: é a proposta nova, em teste
/// na rota `/telinha`. Quando ela virar o padrão, estas cores passam para
/// `bmo_theme.dart` e as antigas saem.
class TelinhaColors {
  // Corpo do aparelho: #59B29B, escolhido pelo Jedhai em 28/12/2026.
  static const corpo = Color(0xFF59B29B);
  static const corpoClaro = Color(0xFF8ED0BE); // faixa clara sob a tela
  static const corpoSombra = Color(0xFF3A8C76); // sombra das teclas
  static const tecla = Color(0xFFA9DECF);
  static const teclaAtiva = Color(0xFFFFF1D6);
  static const teclaTinta = Color(0xFF143A31); // ícones e rótulos das teclas
  static const amarelo = Color(0xFFFFD25E);
  // Parte de baixo da tela: a cor fica em CoresTela (bmo_theme.dart).
  static const tela = kTelaMenta ? Color(0xFFC0FFCC) : CoresTela.fundo;
  static const caixa = kTelaMenta ? Color(0xFFA6EBB5) : CoresTela.caixa; // campos e cartões na tela
  static const rosto = Color(0xFF1B1745);
  static const contorno = Color(0xFF14112F);
  // Texto na parte de baixo da tela.
  static const texto = kTelaMenta ? Color(0xFF143A31) : Color(0xFFFFF1D6);
  static const textoSuave = kTelaMenta ? Color(0xFF3E7A66) : CoresTela.suave;
  // Texto em cima do céu (relógio, data): sempre claro.
  static const textoCeu = Color(0xFFFFF1D6);
  static const textoCeuSuave = Color(0xFFC9C2F2);
  static const amareloTexto = kTelaMenta ? Color(0xFF9A6A00) : Color(0xFFFFD25E);
  static const azulTexto = kTelaMenta ? Color(0xFF1F6FB0) : Color(0xFF7CCBFF);
  static const roxo = kTelaMenta ? Color(0xFF59B29B) : CoresTela.borda;
  static const verde = Color(0xFF6BE39A);
  static const azul = Color(0xFF7CCBFF);
  static const coral = Color(0xFFFF7A59);
}

/// Letra → cor dos sprites da cena (mesmas letras do desenho).
const kScenePalette = <String, Color>{
  'n': kTelaMenta ? Color(0xFFC0FFCC) : CoresTela.fundo, // chão (embaixo do sorriso)
  'L': kTelaMenta ? Color(0xFF59B29B) : Color(0xFFFFF1D6), // linha do sorriso-chão
  'm': Color(0xFF5B50B8),
  'd': Color(0xFF2FA377),
  'g': Color(0xFF6BE39A),
  'k': Color(0xFF8F5A4B),
  't': Color(0xFFF0B98D),
  'c': Color(0xFFC9C2F2),
  'o': Color(0xFFFF7A59),
  'p': Color(0xFFFF8FB1),
  'v': Color(0xFFA896FF),
  'b': Color(0xFF7CCBFF),
  'y': Color(0xFFFFD25E),
  'w': Color(0xFFFFF1D6),
  'x': Color(0xFF14112F),
  'r': Color(0xFF443A8F),
  // Bichos do Jedhai (28/12/2026): Balder cinza, Bartolomeu preto.
  'a': Color(0xFFA3A1B5),
  'A': Color(0xFF6F6D84),
  'B': Color(0xFF26222F),
};

/// Estilos de texto da Home Pixel.
///
/// Jersey 15 é a letra de pixel das falas e títulos; Figtree é a do resto.
/// Press Start 2P (já no app) fica só no relógio.
class TelinhaText {
  static const fala = TextStyle(
    fontFamily: 'Jersey15',
    fontSize: 28,
    height: 32 / 28,
    color: TelinhaColors.texto,
  );

  static const relogio = TextStyle(
    fontFamily: 'PressStart2P',
    fontSize: 16,
    height: 1.5,
    color: TelinhaColors.textoCeu,
  );

  static TextStyle corpo({
    double size = 17,
    FontWeight weight = FontWeight.w600,
    Color color = TelinhaColors.texto,
  }) {
    return TextStyle(
      fontFamily: 'Figtree',
      fontSize: size,
      fontWeight: weight,
      // Figtree vem como fonte variável: o peso precisa ir no eixo wght.
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
      color: color,
    );
  }
}

// ------------------------------------------------------------------
// Céu que muda com o horário (pedido do Jedhai em 28/12/2026)
// ------------------------------------------------------------------

/// Cor do céu em cada hora do dia; entre duas marcas a cor vai mudando
/// minuto a minuto. Noite fica no roxo escuro de sempre.
const _marcasDoCeu = <(double, Color)>[
  (0, Color(0xFF1B1745)),
  (4.5, Color(0xFF1B1745)),
  (6, Color(0xFF6B4FA0)), // amanhecer
  (7.5, Color(0xFF3F86D9)), // dia
  (16.5, Color(0xFF3F86D9)),
  (18, Color(0xFF9C4F8A)), // entardecer
  (19.5, Color(0xFF1B1745)),
  (24, Color(0xFF1B1745)),
];

double _horaDecimal(DateTime t) => t.hour + t.minute / 60;

Color corDoCeu(DateTime agora) {
  final h = _horaDecimal(agora);
  for (var i = 1; i < _marcasDoCeu.length; i++) {
    final (h1, c1) = _marcasDoCeu[i];
    if (h <= h1) {
      final (h0, c0) = _marcasDoCeu[i - 1];
      final t = h1 == h0 ? 0.0 : (h - h0) / (h1 - h0);
      return Color.lerp(c0, c1, t)!;
    }
  }
  return _marcasDoCeu.last.$2;
}

/// Momento do dia para os enfeites do céu: estrelas e lua de noite, sol e
/// nuvens de dia.
enum MomentoDoCeu { noite, amanhecer, dia, entardecer }

MomentoDoCeu momentoDoCeu(DateTime agora) {
  final h = _horaDecimal(agora);
  if (h < 5 || h >= 19.5) return MomentoDoCeu.noite;
  if (h < 7) return MomentoDoCeu.amanhecer;
  if (h < 17) return MomentoDoCeu.dia;
  return MomentoDoCeu.entardecer;
}

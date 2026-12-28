import 'package:flutter/material.dart';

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
  static const tela = Color(0xFF2C2568);
  static const rosto = Color(0xFF1B1745);
  static const contorno = Color(0xFF14112F);
  static const texto = Color(0xFFFFF1D6);
  static const textoSuave = Color(0xFFC9C2F2);
  static const roxo = Color(0xFF5B50B8);
  static const verde = Color(0xFF6BE39A);
  static const azul = Color(0xFF7CCBFF);
  static const coral = Color(0xFFFF7A59);
}

/// Letra → cor dos sprites da cena (mesmas letras do desenho).
const kScenePalette = <String, Color>{
  'n': Color(0xFF2C2568),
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
    color: TelinhaColors.texto,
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

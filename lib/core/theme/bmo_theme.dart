import 'package:flutter/material.dart';

/// Com `--dart-define=HOME_PIXEL=true` o app inteiro usa as cores da versão
/// Pixel (corpo #59B29B, tela roxa escura). Sem a flag, tudo fica como antes.
const bool _pixel = bool.fromEnvironment('HOME_PIXEL');

/// Fonte do corpo de texto: Figtree na versão Pixel, Inter na antiga.
const String _corpo = _pixel ? 'Figtree' : 'Inter';

/// Paleta inspirada no BMO de Adventure Time.
class BmoColors {
  static const bodyGreen = _pixel ? Color(0xFF59B29B) : Color(0xFF8BC9A3);         // borda BMO (cabeça)
  static const screenBg = _pixel ? Color(0xFF2C2568) : Color(0xFF1E1F23);          // tela interna
  static const screenBgElevated = _pixel ? Color(0xFF1B1745) : Color(0xFF26272C);  // cards/painéis
  static const textPrimary = _pixel ? Color(0xFFFFF1D6) : Color(0xFFE8E8E8);       // texto principal
  static const textSecondary = _pixel ? Color(0xFFC9C2F2) : Color(0xFF9A9A9A);     // texto secundário
  static const textMuted = _pixel ? Color(0xFFA39BD6) : Color(0xFF6A6A6A);         // labels/timestamps
  static const accentGreen = _pixel ? Color(0xFF6BE39A) : Color(0xFFB8E0C2);       // ativo (cursor, online)
  static const accentYellow = _pixel ? Color(0xFFFFD25E) : Color(0xFFE8D8A0);      // detalhes
  static const accentBlue = _pixel ? Color(0xFF7CCBFF) : Color(0xFF8FB8E8);        // accents dos cards da
  static const accentRed = _pixel ? Color(0xFFFF7A59) : Color(0xFFE8938A);         // dashboard (botões coloridos do BMO)
  static const taskChipColor = _pixel ? Color(0xFFF0B98D) : Color(0xFFD4A574);     // missões no calendário (tom âmbar)

  /// 8-color palette for calendars. Chosen for contrast on dark [screenBg].
  static const calendarPalette = [
    accentGreen,                          // #B8E0C2
    accentBlue,                           // #8FB8E8
    accentYellow,                         // #E8D8A0
    accentRed,                            // #E8938A
    Color(0xFFC4B5FD),                    // violet
    Color(0xFFF0A87C),                    // orange
    Color(0xFF67E8CD),                    // teal
    Color(0xFFF472B6),                    // pink
  ];
}

class BmoTheme {
  static ThemeData get themeData {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      // O frame cobre a viewport, mas o scaffold por baixo segue verde:
      // se em algum momento o frame não cobrir 100% (scrollbar, notch),
      // o que vaza por trás é a continuidade do BMO, não preto.
      scaffoldBackgroundColor: BmoColors.bodyGreen,
      colorScheme: const ColorScheme.dark(
        primary: BmoColors.accentGreen,
        secondary: BmoColors.accentYellow,
        surface: BmoColors.screenBg,
        onSurface: BmoColors.textPrimary,
      ),
      textTheme: const TextTheme(
        // Press Start 2P só em headers — pesa demais em corpo de texto
        displayLarge: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary),
        displayMedium: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary),
        displaySmall: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary),
        headlineLarge: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary),
        headlineMedium: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary),
        headlineSmall: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary, fontSize: 14),
        titleLarge: TextStyle(fontFamily: 'PressStart2P', color: BmoColors.textPrimary, fontSize: 12),

        // Inter pro corpo de texto e UI normal
        bodyLarge: TextStyle(fontFamily: _corpo, color: BmoColors.textPrimary, fontSize: 16, height: 1.5),
        bodyMedium: TextStyle(fontFamily: _corpo, color: BmoColors.textPrimary, fontSize: 14, height: 1.5),
        bodySmall: TextStyle(fontFamily: _corpo, color: BmoColors.textSecondary, fontSize: 12),
        labelLarge: TextStyle(fontFamily: _corpo, color: BmoColors.textPrimary, fontSize: 14),
        labelMedium: TextStyle(fontFamily: _corpo, color: BmoColors.textPrimary, fontSize: 12),
      ),
    );
  }
}

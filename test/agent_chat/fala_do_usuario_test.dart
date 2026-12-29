import 'package:bmo_app/core/theme/bmo_theme.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_message_bubble.dart';
import 'package:bmo_app/features/agent_chat/widgets/agent_part_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('suas falas usam a mesma letra das falas do BMO, só muda a cor', () {
    final theme = BmoTheme.themeData;
    final bmo = buildAgentMarkdownStyle(theme).p!;
    final voce = estiloFalaDoUsuario(theme)!;
    expect(voce.fontFamily, bmo.fontFamily);
    expect(voce.fontSize, bmo.fontSize);
    expect(voce.fontWeight, bmo.fontWeight);
    expect(voce.height, bmo.height);
    expect(voce.fontVariations, bmo.fontVariations);
    expect(voce.color, isNot(bmo.color));
  });
}

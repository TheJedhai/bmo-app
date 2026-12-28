import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home_devices/data/device.dart';
import '../../home_devices/data/device_alarm.dart';
import '../../home_devices/presentation/alarm_form_modal.dart';
import '../../home_devices/providers/alarms_providers.dart';
import '../../home_devices/providers/devices_providers.dart';
import '../../missions/data/models/task.dart' show RecurrenceType;
import '../widgets/pixel_kit.dart';

/// Casa no estilo Pixel (quadro "Casa"): a casa em corte, com um cômodo
/// por luz (acende e apaga com um toque), e os alarmes logo abaixo.
class PixelCasaScreen extends ConsumerWidget {
  const PixelCasaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final luzesAsync = ref.watch(devicesProvider);
    final pendentes = ref.watch(pendingTogglesProvider);
    final alarmesAsync = ref.watch(alarmsProvider);
    final largo = pixelLargo(context);

    final luzes = (luzesAsync.valueOrNull ?? const <String, LightDevice>{}).entries.toList()
      ..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase()));
    final acesas = luzes.where((e) => e.value.state == LightState.on).length;
    final sub = luzesAsync.isLoading && luzes.isEmpty
        ? 'procurando as luzes...'
        : acesas == 0
            ? 'Tudo apagado'
            : '$acesas ${acesas == 1 ? 'luz acesa' : 'luzes acesas'}';

    Future<void> alternar(String nome) async {
      try {
        await ref.read(devicesProvider.notifier).toggle(nome);
      } catch (_) {
        if (context.mounted) pixelAvisoRapido(context, 'Não consegui mexer em $nome agora.');
      }
    }

    Future<void> tudo() async {
      // Com alguma acesa, apaga as acesas; com tudo apagado, acende todas.
      final alvo = acesas > 0 ? luzes.where((e) => e.value.state == LightState.on) : luzes;
      for (final e in alvo.toList()) {
        await alternar(e.key);
      }
    }

    final casa = luzesAsync.hasError && luzes.isEmpty
        ? PixelAviso('Não consegui falar com as luzes.', acao: () => ref.invalidate(devicesProvider))
        : luzes.isEmpty
            ? const PixelAviso('Nenhuma luz encontrada ainda.')
            : _Casa(
                luzes: [for (final e in luzes) e.value],
                pendentes: pendentes,
                largo: largo,
                aoTocar: alternar,
              );

    final botaoTudo = PixelBotao(
      rotulo: acesas > 0 ? 'Apagar tudo' : 'Acender tudo',
      icone: PixelIcones.lampada,
      aoTocar: luzes.isEmpty ? null : tudo,
    );
    final novoAlarme = PixelBotao(
      rotulo: 'Novo alarme',
      icone: PixelIcones.mais,
      tipo: PixelBotaoTipo.principal,
      aoTocar: () => showDialog<void>(context: context, builder: (_) => const AlarmFormModal()),
    );
    final alarmes = alarmesAsync.when<Widget>(
      loading: () => const PixelAviso('Carregando os alarmes...'),
      error: (_, __) => PixelAviso('Não consegui carregar os alarmes.', acao: () => ref.read(alarmsProvider.notifier).refresh()),
      data: (lista) => lista.isEmpty
          ? const PixelAviso('Nenhum alarme ainda.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final a in lista)
                  _LinhaAlarme(
                    alarme: a,
                    aoAlternar: () => ref.read(alarmsProvider.notifier).toggleEnabled(a.id),
                    aoEditar: () => showDialog<void>(context: context, builder: (_) => AlarmFormModal(alarm: a)),
                  ),
              ],
            ),
    );

    final cabecalho = PixelCabecalho(titulo: 'Casa', sub: sub, desenho: PixelDesenhos.casa);

    if (largo) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cabecalho,
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(40, 14, 40, 30),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 700), child: casa)),
                    const SizedBox(width: 48),
                    SizedBox(
                      width: 330,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Alarmes', style: PixelTexto.titulo(30)),
                            const SizedBox(height: 10),
                            alarmes,
                            const SizedBox(height: 8),
                            novoAlarme,
                            const SizedBox(height: 24),
                            botaoTudo,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        cabecalho,
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              casa,
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerLeft, child: botaoTudo),
              const SizedBox(height: 12),
              Row(children: [Expanded(child: Text('Alarmes', style: PixelTexto.titulo())), novoAlarme]),
              const SizedBox(height: 4),
              alarmes,
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- A casa ----------------

const _telhado = ['................................ccccdccccccccdccccccccdc......mmmmm.....................', '.............................cccccdccccccccdccccccccdcccccc...mmmmm.....................', '..........................ccccccdccccccccdccccccccdccccccccdccmmmmm.....................', '.......................cccccccdccccccccdccccccccdccccccccdcccccccmm.....................', '....................ccccccccdccccccccdccccccccdccccccccdccccccccdccc....................', '.................dccccccccdccccccccdccccccccdccccccccdccccccccdcccccccc.................', '..............cdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdcccc..............', '...........ccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccd...........', '........cccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccc........', '.....ccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdc.....', '..cccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdcccccc..', 'cccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdc', 'cccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccccccccdccc'];

/// Móveis de cada tipo de cômodo (letras a, b, c, d = as quatro cores).
const _moveis = <String, List<String>>{
  'sala': ['....................................', '....................................', '....................................', '....................................', '................................cc..', '...............................ccc..', '.............................ccc....', '.............................ccc....', '...............................ccc..', '....aaaaaaaaaaaaaaaaaa.......ccccc..', '..aaaaaaaaaaaaaaaaaaaaaa.......c....', '..aaabbbbbbbbbbbbbbbbaaa.......c....', '..aaabbbbbbbbbbbbbbbbaaa.....ddddd..', '..aaabbbbbbbbbbbbbbbbaaa.....ddddd..', '..aaa................aaa.....ddddd..', '..aaa................aaa.....ddddd..'],
  'cozinha': ['....................................', '....................................', '...bbbbbbbbbb.......................', '...bbbbbbbbbb........ccccc..........', '...bbbbbbbbdb.......cccccc..........', '...bbbbbbbbdb........ccccc..........', '...bbbbbbbbbb........ccccc..........', '...dddddddddd...bbbbbbbbbbbbbbbbbbb.', '...bbbbbbbbbb....aaaaaaaaaaaaaaaaa..', '...bbbbbbbbdb....aaaaaaaaaaaaaaaaa..', '...bbbbbbbbdb....aaaddddddaaabbbaa..', '...bbbbbbbbdb....aaaddddddaaaaaaaa..', '...bbbbbbbbbb....aaaddddddaaaaaaaa..', '...bbbbbbbbbb....aaaddddddaaaaaaaa..', '...bbbbbbbbbb....aaaaaaaaaaaaaaaaa..', '...bbbbbbbbbb....aaaaaaaaaaaaaaaaa..'],
  'quarto': ['...........................c.a.b....', '...........................c.a.b....', '..........................dddddd....', '....................................', '....................................', '..dd................................', '..dd................................', '..dd................................', '..dd.bbbbbbb........................', '..dd.bbbbbbb.cccccccccccccccccccdd..', '..ddaaaaaaaaaaaaaaaaaaaaaaaaaaaadd..', '..ddaaaaaaaaaaaaaaaaaaaaaaaaaaaadd..', '..ddaaaaaaaaaaaaaaaaaaaaaaaaaaaadd..', '..ddaaaaaaaaaaaaaaaaaaaaaaaaaaaadd..', '..dddddddddddddddddddddddddddddddd..', '..dd............................dd..'],
  'escritorio': ['....................................', '....................................', '........aaaaaaaaaaaa................', '........acccccccccca................', '........acccccccccca................', '........acccccccccca................', '........acccccccccca................', '........aaaaaaaaaaaa................', '.............aa...............bb....', '...dddddddddddddddddddddddd...bb....', '...dddddddddddddddddddddddd...bb....', '....dd..................dd...bbbbbbb', '....dd..................dd...bbbbbbb', '....dd..................dd....db..d.', '....dd..................dd....d...d.', '....dd..................dd....d...d.'],
};

/// Cores acesas dos móveis de cada tipo (a, b, c, d), como no quadro.
const _coresAcesas = <String, List<Color>>{
  'sala': [Color(0xFFFF7A59), Color(0xFFFF9B7B), Color(0xFF2FA377), Color(0xFF8F5A4B)],
  'cozinha': [Color(0xFF2FA377), Color(0xFFFFF1D6), Color(0xFF7CCBFF), Color(0xFF5B50B8)],
  'quarto': [Color(0xFFA896FF), Color(0xFFFFF1D6), Color(0xFFFF8FB1), Color(0xFF8F5A4B)],
  'escritorio': [Color(0xFF5B50B8), Color(0xFFFF7A59), Color(0xFF6BE39A), Color(0xFF8F5A4B)],
};
const _coresApagadas = [Color(0xFF5B50B8), Color(0xFF4A3F9C), Color(0xFF6A5FC4), Color(0xFF3A3180)];
const _tipos = ['sala', 'cozinha', 'quarto', 'escritorio'];

/// Escolhe os móveis pelo nome da luz; sem pista, vai alternando.
String _tipoDe(String nome, int i) {
  final n = nome.toLowerCase();
  if (n.contains('cozinha') || n.contains('kitchen')) return 'cozinha';
  if (n.contains('quarto') || n.contains('bed') || n.contains('cama')) return 'quarto';
  if (n.contains('escrit') || n.contains('office') || n.contains('mesa')) return 'escritorio';
  if (n.contains('sala') || n.contains('living')) return 'sala';
  return _tipos[i % _tipos.length];
}

class _Casa extends StatelessWidget {
  const _Casa({required this.luzes, required this.pendentes, required this.largo, required this.aoTocar});

  final List<LightDevice> luzes;
  final Set<String> pendentes;
  final bool largo;
  final ValueChanged<String> aoTocar;

  @override
  Widget build(BuildContext context) {
    final gap = largo ? 8.0 : 6.0;
    final linhas = <Widget>[];
    for (var i = 0; i < luzes.length; i += 2) {
      if (i > 0) linhas.add(SizedBox(height: gap));
      linhas.add(Row(
        children: [
          Expanded(child: _Comodo(luz: luzes[i], tipo: _tipoDe(luzes[i].name, i), esperando: pendentes.contains(luzes[i].name), largo: largo, aoTocar: aoTocar)),
          SizedBox(width: gap),
          Expanded(
            child: i + 1 < luzes.length
                ? _Comodo(luz: luzes[i + 1], tipo: _tipoDe(luzes[i + 1].name, i + 1), esperando: pendentes.contains(luzes[i + 1].name), largo: largo, aoTocar: aoTocar)
                : SizedBox(height: largo ? 208 : 116),
          ),
        ],
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 46,
            child: FittedBox(fit: BoxFit.fill, child: PixelDesenho(_telhado, cell: 1)),
          ),
        ),
        Container(
          color: kKitPalette['m'],
          padding: EdgeInsets.fromLTRB(gap, 0, gap, gap),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: linhas),
        ),
      ],
    );
  }
}

class _Comodo extends StatelessWidget {
  const _Comodo({required this.luz, required this.tipo, required this.esperando, required this.largo, required this.aoTocar});

  final LightDevice luz;
  final String tipo;
  final bool esperando;
  final bool largo;
  final ValueChanged<String> aoTocar;

  @override
  Widget build(BuildContext context) {
    final acesa = luz.state == LightState.on;
    final parede = acesa ? PixelCores.amarelo : PixelCores.fundoItem;
    final piso = acesa ? kKitPalette['t']! : PixelCores.destaque;
    final tinta = acesa ? PixelCores.tinta : PixelCores.lilas;
    final cores = acesa ? _coresAcesas[tipo]! : _coresApagadas;
    final paleta = {'a': cores[0], 'b': cores[1], 'c': cores[2], 'd': cores[3]};
    final lampada = {
      'f': acesa ? kKitPalette['m']! : PixelCores.roxo,
      'u': acesa ? PixelCores.coral : PixelCores.roxo,
      'z': acesa ? PixelCores.cremeFixo : PixelCores.destaque,
    };
    final sinal = luz.online ? 'sinal ${(luz.linkquality / 255 * 100).round()}%' : 'sem sinal';
    final escala = largo ? 5.0 : 3.0;

    return Semantics(
      button: true,
      toggled: acesa,
      label: '${luz.name}, ${acesa ? 'acesa' : 'apagada'}',
      excludeSemantics: true,
      child: Material(
        color: parede,
        child: InkWell(
          onTap: esperando ? null : () => aoTocar(luz.name),
          child: SizedBox(
            height: largo ? 208 : 116,
            child: Stack(
              children: [
                Positioned(
                  right: largo ? 50 : 30,
                  top: 0,
                  child: PixelDesenho(const ['....f....', '....f....', '....f....', '....f....', '...uuu...', '..uuuuu..', '.uuuuuuu.', '...zzz...'], cell: escala, paleta: lampada),
                ),
                Positioned(
                  right: largo ? 10 : 6,
                  bottom: largo ? 14 : 9,
                  child: PixelDesenho(_moveis[tipo]!, cell: escala, paleta: paleta),
                ),
                Positioned(left: 0, right: 0, bottom: 0, height: largo ? 14 : 9, child: ColoredBox(color: piso)),
                Positioned(
                  left: largo ? 16 : 10,
                  top: largo ? 12 : 7,
                  right: largo ? 90 : 56,
                  child: Text(luz.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: PixelTexto.titulo(largo ? 30 : 24, tinta).copyWith(height: 1)),
                ),
                Positioned(
                  left: largo ? 16 : 10,
                  top: largo ? 46 : 33,
                  child: Text(esperando ? 'um instante...' : sinal, style: PixelTexto.corpo(tamanho: 14, peso: 700, cor: tinta)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Alarmes ----------------

const _diasCurtos = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
const _mesesCurtos = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

String _repeticao(DeviceAlarm a) {
  final dias = a.recurrenceDays ?? const <int>[];
  switch (a.recurrenceType) {
    case RecurrenceType.daily:
      return 'todo dia';
    case RecurrenceType.weekly:
      final ordenados = [...dias]..sort();
      if (ordenados.length == 5 && ordenados.first == 1 && ordenados.last == 5) return 'segunda a sexta';
      if (ordenados.isEmpty) return 'toda semana';
      return ordenados.where((d) => d >= 1 && d <= 7).map((d) => _diasCurtos[d - 1]).join(', ');
    case RecurrenceType.monthly:
      if (dias.isEmpty) return 'todo mês';
      return dias.length == 1 ? 'todo dia ${dias.first}' : 'dias ${dias.join(', ')}';
    case null:
      final d = a.dueDate;
      return d == null ? 'uma vez' : 'uma vez, ${d.day} ${_mesesCurtos[d.month - 1]}';
  }
}

String _horaAlarme(String? h) {
  if (h == null) return '--';
  final p = h.split(':');
  if (p.length < 2) return h;
  return '${int.tryParse(p[0]) ?? p[0]}:${p[1].padLeft(2, '0')}';
}

class _LinhaAlarme extends StatelessWidget {
  const _LinhaAlarme({required this.alarme, required this.aoAlternar, required this.aoEditar});

  final DeviceAlarm alarme;
  final VoidCallback aoAlternar;
  final VoidCallback aoEditar;

  @override
  Widget build(BuildContext context) {
    final ligado = alarme.enabled;
    final tinta = ligado ? PixelCores.creme : PixelCores.lilas;
    final trilho = ligado ? const Color(0xFF2FA377) : PixelCores.roxo;
    final chave = ligado
        ? ['.tttttttttttttt.', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', 'tttttttttwwwwwwt', '.tttttttttttttt.']
        : ['.tttttttttttttt.', 'twwwwwwttttttttt', 'twwwwwwttttttttt', 'twwwwwwttttttttt', 'twwwwwwttttttttt', 'twwwwwwttttttttt', 'twwwwwwttttttttt', 'twwwwwwttttttttt', '.tttttttttttttt.'];
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: aoEditar,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 66, child: Text(_horaAlarme(alarme.dueTime), style: PixelTexto.titulo(30, tinta).copyWith(height: 1))),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(alarme.name, style: PixelTexto.corpo(tamanho: 16, cor: tinta, altura: 20 / 16)),
                          Text(_repeticao(alarme), style: PixelTexto.corpo(tamanho: 14, cor: PixelCores.lilas)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            toggled: ligado,
            label: ligado ? 'Desligar ${alarme.name}' : 'Ligar ${alarme.name}',
            button: true,
            child: InkResponse(
              onTap: aoAlternar,
              radius: 28,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: PixelDesenho(chave, cell: 3, paleta: {'t': trilho, 'w': PixelCores.cremeFixo}),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

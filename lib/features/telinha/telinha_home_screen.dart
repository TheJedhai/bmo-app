import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/identity/identity_state.dart';
import '../../core/time/current_minute_provider.dart';
import '../../core/widgets/bmo_frame.dart';
import '../calendar/data/calendar_providers.dart';
import '../calendar/data/models/calendar_event.dart';
import '../gallery/widgets/gallery_modal.dart';
import '../home_devices/data/device.dart';
import '../home_devices/providers/devices_providers.dart';
import '../routines/providers/routines_providers.dart';
import '../routines/widgets/notifications_bell.dart';
import '../routines/widgets/presence_button.dart';
import '../settings/widgets/settings_modal.dart';
import 'pixel/face_scene.dart';
import 'pixel/pixel_grid.dart';
import 'pixel/sprites.dart';
import 'telinha_colors.dart';
import 'telinha_data.dart';

/// Home Pixel: tudo acontece na telinha que é o rosto do BMO.
///
/// Os olhos ficam no alto, o chão do jardim é o sorriso e cada missão de
/// hoje é uma planta. Concluir uma missão abre a flor, alegra os olhos e faz
/// os bichos pularem. Missão não feita fica em botão; nada murcha.
///
/// Em teste na rota `/telinha` (ou na raiz com `--dart-define=HOME_PIXEL=true`).
/// Desenho de referência: quadro "App na telinha", versão Pixel.
class TelinhaHomeScreen extends ConsumerStatefulWidget {
  const TelinhaHomeScreen({super.key});

  @override
  ConsumerState<TelinhaHomeScreen> createState() => _TelinhaHomeScreenState();
}

class _TelinhaHomeScreenState extends ConsumerState<TelinhaHomeScreen> {
  Timer? _timer;
  int _quadro = 0;
  FlorAbrindo? _abrindo;
  final Set<int> _concluindo = {};
  bool _semMovimento = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Reduzir movimento" do sistema: a cena fica parada no último quadro.
    final semMovimento = MediaQuery.of(context).disableAnimations;
    if (semMovimento != _semMovimento || _timer == null) {
      _semMovimento = semMovimento;
      _timer?.cancel();
      _timer = semMovimento
          ? null
          : Timer.periodic(const Duration(milliseconds: 160), (_) {
              if (mounted) setState(() => _quadro++);
            });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _tocarMissao(int canteiro, Canteiro c) async {
    if (c.feita || _concluindo.contains(c.task.id)) return;
    setState(() => _concluindo.add(c.task.id));
    try {
      await concluirMissao(ref, c.task.id);
      if (!mounted) return;
      setState(() {
        if (!_semMovimento) _abrindo = FlorAbrindo(canteiro, _quadro);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Não consegui concluir a missão agora.')),
      );
    } finally {
      if (mounted) setState(() => _concluindo.remove(c.task.id));
    }
  }

  void _ir(String rota) => context.go(rota);

  @override
  Widget build(BuildContext context) {
    final canteiros = ref.watch(canteirosProvider).valueOrNull ?? const [];
    final agora = ref.watch(currentMinuteProvider);
    final luzes = ref.watch(devicesProvider).valueOrNull ?? const {};
    final eventos = ref.watch(upcomingEventsProvider(3)).valueOrNull ?? const [];
    final presenca = ref.watch(presenceControllerProvider).valueOrNull;
    final features = ref.watch(enabledFeaturesProvider);

    final feitas = canteiros.map((c) => c.feita).toList();
    final idade = _abrindo == null ? 99 : _quadro - _abrindo!.quadro;
    final falta = feitas.where((f) => !f).length;
    final fala = idade < 14
        ? 'Abriu mais uma flor!'
        : canteiros.isEmpty
            ? 'Nada plantado para hoje'
            : falta == 0
                ? 'Jardim todo aberto hoje!'
                : falta == 1
                    ? 'Só falta uma plantinha'
                    : '${const ['', '', 'Duas', 'Três', 'Quatro'][falta]} plantinhas esperando';

    final sala = _luzDaSala(luzes);
    final dados = _DadosHome(
      canteiros: canteiros,
      feitas: feitas,
      fala: fala,
      hora: hourFormatter.format(agora),
      data: DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(agora),
      presenca: presenca?.mode.label ?? 'em casa',
      luzes: luzes.values.take(3).toList(),
      sala: sala,
      eventos: eventos,
      coding: features.contains('coding'),
      concluindo: _concluindo,
    );

    return Material(
      color: TelinhaColors.corpo,
      child: LayoutBuilder(
        builder: (context, box) {
          final computador = box.maxWidth >= kMobileBreakpoint;
          final cena = montarCena(
            layout: computador ? LayoutCena.computadorLargo : LayoutCena.iphone,
            quadro: _quadro,
            feitas: feitas,
            abrindo: _abrindo,
            semMovimento: _semMovimento,
            salaAcesa: sala?.state == LightState.on,
          );
          return computador
              ? _Computador(
                  dados: dados,
                  cena: cena,
                  quadro: _quadro,
                  aoTocar: _tocarMissao,
                  ir: _ir,
                  alternarLuz: _alternarLuz,
                )
              : _Iphone(
                  dados: dados,
                  cena: cena,
                  quadro: _quadro,
                  aoTocar: _tocarMissao,
                  ir: _ir,
                  alternarLuz: _alternarLuz,
                );
        },
      ),
    );
  }

  LightDevice? _luzDaSala(Map<String, LightDevice> luzes) {
    if (luzes.isEmpty) return null;
    for (final l in luzes.values) {
      if (l.name.toLowerCase().contains('sala')) return l;
    }
    return luzes.values.first;
  }

  void _alternarLuz(LightDevice luz) {
    ref.read(devicesProvider.notifier).toggle(luz.name);
  }
}

class _DadosHome {
  const _DadosHome({
    required this.canteiros,
    required this.feitas,
    required this.fala,
    required this.hora,
    required this.data,
    required this.presenca,
    required this.luzes,
    required this.sala,
    required this.eventos,
    required this.coding,
    required this.concluindo,
  });

  final List<Canteiro> canteiros;
  final List<bool> feitas;
  final String fala;
  final String hora;
  final String data;
  final String presenca;
  final List<LightDevice> luzes;
  final LightDevice? sala;
  final List<CalendarEvent> eventos;
  final bool coding;
  final Set<int> concluindo;
}

typedef _AoTocar = Future<void> Function(int canteiro, Canteiro c);

String _quandoEvento(CalendarEvent e) {
  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final dia = DateTime(
      e.occurrenceDate.year, e.occurrenceDate.month, e.occurrenceDate.day);
  final diff = dia.difference(hoje).inDays;
  final hora = e.allDay ? '' : (e.startTime ?? '');
  if (diff <= 0) return hora.isEmpty ? 'hoje' : hora;
  if (diff == 1) return hora.isEmpty ? 'amanhã' : 'amanhã, $hora';
  return DateFormat('d/M', 'pt_BR').format(dia);
}

String _prazo(Canteiro c) {
  if (c.feita) return 'feita';
  final due = c.task.dueDate;
  if (due == null) return '';
  if (c.task.isOverdue) return 'atrasada';
  final hora = c.task.dueTime;
  if (hora == null) return 'hoje';
  return hora.length >= 5 ? hora.substring(0, 5) : hora;
}

// ============================================================
// iPhone
// ============================================================

class _Iphone extends StatelessWidget {
  const _Iphone({
    required this.dados,
    required this.cena,
    required this.quadro,
    required this.aoTocar,
    required this.ir,
    required this.alternarLuz,
  });

  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final void Function(String) ir;
  final void Function(LightDevice) alternarLuz;

  @override
  Widget build(BuildContext context) {
    final vp = MediaQuery.of(context).viewPadding;
    final proximo = dados.eventos.isEmpty ? null : dados.eventos.first;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, vp.top + 8, 14, 0),
      child: Column(
        children: [
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: TelinhaColors.tela,
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: TelinhaColors.contorno, width: 4),
                boxShadow: const [
                  BoxShadow(color: TelinhaColors.corpoClaro, offset: Offset(0, 8)),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    color: TelinhaColors.rosto,
                    child: AspectRatio(
                      aspectRatio: 90 / 74,
                      child: Stack(
                        children: [
                          Positioned.fill(child: _Cena(cena: cena, versao: quadro)),
                          Positioned(
                            left: 10,
                            top: 6,
                            child: _HoraPresenca(dados: dados),
                          ),
                          const Positioned(right: 6, top: 6, child: _AvisosAjustes()),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(dados.fala,
                              textAlign: TextAlign.center, style: TelinhaText.fala),
                        ),
                        const SizedBox(height: 2),
                        for (var i = 0; i < dados.canteiros.length; i++)
                          _LinhaMissao(
                            canteiro: dados.canteiros[i],
                            ocupada: dados.concluindo.contains(dados.canteiros[i].task.id),
                            aoTocar: () => aoTocar(i, dados.canteiros[i]),
                          ),
                        if (dados.canteiros.isEmpty)
                          _BotaoTexto(
                            texto: 'Abrir Missões',
                            aoTocar: () => ir('/missoes'),
                          ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: _Chip(
                                icone: kIcones['cal']!,
                                corIcone: TelinhaColors.azul,
                                texto: proximo == null
                                    ? 'Agenda livre'
                                    : '${_quandoEvento(proximo)} ${proximo.title ?? ''}',
                                aoTocar: () => ir('/calendario'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: dados.sala == null
                                  ? _Chip(
                                      icone: kIcones['luz']!,
                                      corIcone: TelinhaColors.roxo,
                                      texto: 'Casa',
                                      aoTocar: () => ir('/casa'),
                                    )
                                  : _Chip(
                                      icone: kIcones['luz']!,
                                      corIcone: dados.sala!.state == LightState.on
                                          ? TelinhaColors.amarelo
                                          : TelinhaColors.roxo,
                                      texto:
                                          '${dados.sala!.name} ${dados.sala!.state == LightState.on ? 'acesa' : 'apagada'}',
                                      selecionado: dados.sala!.state == LightState.on,
                                      aoTocar: () => alternarLuz(dados.sala!),
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _Lugares(coding: dados.coding, ir: ir),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(4, 14, 4, vp.bottom + 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _Tecla(rotulo: 'Início', icone: kIcones['inicio']!, ativa: true, aoTocar: () {}),
                _Tecla(rotulo: 'Missões', icone: kIcones['missoes']!, aoTocar: () => ir('/missoes')),
                _Tecla(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                _Tecla(rotulo: 'Chat', icone: kIcones['chat']!, aoTocar: () => ir('/chat')),
                _Tecla(rotulo: 'Calendário', icone: kIcones['cal']!, aoTocar: () => ir('/calendario')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Os lugares do jardim (iPhone): atalhos para as outras telas.
class _Lugares extends StatelessWidget {
  const _Lugares({required this.coding, required this.ir});

  final bool coding;
  final void Function(String) ir;

  @override
  Widget build(BuildContext context) {
    final itens = <(String, List<String>, VoidCallback)>[
      ('Casa', kCasa, () => ir('/casa')),
      ('Notícias', kCorreio, () => ir('/noticias')),
      ('Galeria', kCavalete, () => showGalleryModal(context)),
      if (coding) ('Coding', kComputador, () => ir('/coding')),
      ('Cofre', kBau, () => ir('/cofre')),
    ];
    return Semantics(
      container: true,
      label: 'Lugares do jardim',
      child: Row(
        children: [
          for (final it in itens)
            Expanded(
              child: InkWell(
                onTap: it.$3,
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  height: 72,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 46,
                        height: 36,
                        child: CustomPaint(
                          painter: PixelGridPainter(
                            grid: _spriteGrid(it.$2.map((l) => l.replaceAll('j', 'y')).toList()),
                            palette: kScenePalette,
                            version: 0,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(it.$1, style: TelinhaText.corpo(size: 13, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

PixelGrid _spriteGrid(List<String> sp) {
  final w = sp.fold<int>(0, (m, l) => l.length > m ? l.length : m);
  return PixelGrid(w, sp.length)..stamp(sp, 0, 0);
}

// ============================================================
// Computador
// ============================================================

class _Computador extends StatelessWidget {
  const _Computador({
    required this.dados,
    required this.cena,
    required this.quadro,
    required this.aoTocar,
    required this.ir,
    required this.alternarLuz,
  });

  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final void Function(String) ir;
  final void Function(LightDevice) alternarLuz;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A tela ocupa tudo menos a coluna das teclas.
          Expanded(
            child: _TelaComputador(
              dados: dados,
              cena: cena,
              quadro: quadro,
              aoTocar: aoTocar,
              ir: ir,
              alternarLuz: alternarLuz,
            ),
          ),
          SizedBox(
            width: 124,
            child: Padding(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 13,
                runSpacing: 13,
                children: [
                  _TeclaLarga(rotulo: 'Início', icone: kIcones['inicio']!, ativa: true, aoTocar: () {}),
                  _TeclaLarga(rotulo: 'Missões', icone: kIcones['missoes']!, aoTocar: () => ir('/missoes')),
                  _TeclaLarga(rotulo: 'Calendário', icone: kIcones['cal']!, aoTocar: () => ir('/calendario')),
                  _TeclaLarga(rotulo: 'Chat', icone: kIcones['chat']!, aoTocar: () => ir('/chat')),
                  _TeclaLarga(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                  _TeclaLarga(rotulo: 'Notícias', icone: kIcones['noticias']!, aoTocar: () => ir('/noticias')),
                  _TeclaLarga(rotulo: 'Casa', icone: kIcones['casa']!, aoTocar: () => ir('/casa')),
                  _TeclaLarga(rotulo: 'Galeria', icone: kIcones['galeria']!, aoTocar: () => showGalleryModal(context)),
                  if (dados.coding)
                    _TeclaLarga(rotulo: 'Coding', icone: kIcones['coding']!, aoTocar: () => ir('/coding')),
                  _TeclaLarga(rotulo: 'Cofre', icone: kIcones['cofre']!, aoTocar: () => ir('/cofre')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TelaComputador extends StatelessWidget {
  const _TelaComputador({
    required this.dados,
    required this.cena,
    required this.quadro,
    required this.aoTocar,
    required this.ir,
    required this.alternarLuz,
  });

  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final void Function(String) ir;
  final void Function(LightDevice) alternarLuz;

  static const _alturaCena = 380.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TelinhaColors.tela,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: TelinhaColors.contorno, width: 5),
        boxShadow: const [
          BoxShadow(color: TelinhaColors.corpoClaro, offset: Offset(0, 11)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: _alturaCena,
            child: LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final lc = LayoutCena.computadorLargo;
              final cel = (w / lc.w) > (_alturaCena / lc.h) ? w / lc.w : _alturaCena / lc.h;
              final ox = (w - lc.w * cel) / 2;
              final oy = (_alturaCena - lc.h * cel) / 2;
              Widget lugar(String nome, String rota, int x, int largura, {VoidCallback? acao}) {
                return Positioned(
                  left: ox + x * cel - 8,
                  width: largura * cel + 16,
                  top: oy + 34 * cel,
                  height: 26 * cel,
                  child: InkWell(
                    onTap: acao ?? () => ir(rota),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Text(nome, style: TelinhaText.corpo(size: 16, weight: FontWeight.w700)),
                    ),
                  ),
                );
              }

              return Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: TelinhaColors.rosto,
                      child: _Cena(cena: cena, versao: quadro, fit: PixelFit.cover),
                    ),
                  ),
                  lugar('Notícias', '/noticias', LayoutCena.lugares['noticias']!, 14),
                  lugar('Galeria', '', LayoutCena.lugares['galeria']!, 15,
                      acao: () => showGalleryModal(context)),
                  if (dados.coding)
                    lugar('Coding', '/coding', LayoutCena.lugares['coding']!, 15),
                  lugar('Casa', '/casa', LayoutCena.lugares['casa']!, 24),
                  lugar('Cofre', '/cofre', LayoutCena.lugares['cofre']!, 15),
                  Positioned(
                    left: 34,
                    top: 30,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dados.hora, style: TelinhaText.relogio.copyWith(fontSize: 32, height: 44 / 32)),
                        Text(dados.data,
                            style: TelinhaText.corpo(size: 17, color: TelinhaColors.textoSuave)),
                        _Presenca(texto: dados.presenca, tamanho: 16),
                      ],
                    ),
                  ),
                  const Positioned(right: 24, top: 24, child: _AvisosAjustes()),
                ],
              );
            }),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
            child: Semantics(
              liveRegion: true,
              child: Text(dados.fala,
                  textAlign: TextAlign.center,
                  style: TelinhaText.fala.copyWith(fontSize: 38, height: 1)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Wrap(
              spacing: 40,
              runSpacing: 12,
              children: [
                _Secao(
                  titulo: 'Hoje',
                  filhos: [
                    for (var i = 0; i < dados.canteiros.length; i++)
                      _LinhaMissao(
                        canteiro: dados.canteiros[i],
                        ocupada: dados.concluindo.contains(dados.canteiros[i].task.id),
                        aoTocar: () => aoTocar(i, dados.canteiros[i]),
                      ),
                    if (dados.canteiros.isEmpty)
                      _BotaoTexto(texto: 'Abrir Missões', aoTocar: () => ir('/missoes')),
                  ],
                ),
                _Secao(
                  titulo: 'Agenda',
                  filhos: [
                    for (final e in dados.eventos)
                      _LinhaSimples(
                        esquerda: _quandoEvento(e),
                        texto: e.title ?? '(sem título)',
                        aoTocar: () => ir('/calendario'),
                      ),
                    if (dados.eventos.isEmpty)
                      _LinhaSimples(esquerda: '', texto: 'Agenda livre', aoTocar: () => ir('/calendario')),
                  ],
                ),
                _Secao(
                  titulo: 'Casa',
                  filhos: [
                    for (final l in dados.luzes)
                      _LinhaLuz(luz: l, aoTocar: () => alternarLuz(l)),
                    if (dados.luzes.isEmpty)
                      _LinhaSimples(esquerda: '', texto: 'Abrir a Casa', aoTocar: () => ir('/casa')),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(34, 14, 34, 24),
            child: Material(
              color: TelinhaColors.rosto,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => ir('/chat'),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      const SizedBox(width: 20),
                      Text('>', style: TelinhaText.fala.copyWith(fontSize: 26, color: TelinhaColors.amarelo)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text('Escreva ou aperte o botão amarelo para falar',
                            overflow: TextOverflow.ellipsis,
                            style: TelinhaText.corpo(size: 17, weight: FontWeight.w500, color: TelinhaColors.textoSuave)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.filhos});

  final String titulo;
  final List<Widget> filhos;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 290,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(titulo, style: TelinhaText.fala.copyWith(fontSize: 30)),
          ),
          const SizedBox(height: 6),
          ...filhos,
        ],
      ),
    );
  }
}

// ============================================================
// Peças
// ============================================================

class _Cena extends StatelessWidget {
  const _Cena({required this.cena, required this.versao, this.fit = PixelFit.contain});

  final PixelGrid cena;
  final int versao;
  final PixelFit fit;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Rosto na tela: dois olhos e um sorriso de onde crescem as plantas das missões de hoje',
      child: CustomPaint(
        painter: PixelGridPainter(grid: cena, palette: kScenePalette, version: versao, fit: fit),
      ),
    );
  }
}

class _HoraPresenca extends StatelessWidget {
  const _HoraPresenca({required this.dados});

  final _DadosHome dados;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(dados.hora, style: TelinhaText.relogio),
        _Presenca(texto: dados.presenca, tamanho: 13),
      ],
    );
  }
}

class _Presenca extends StatelessWidget {
  const _Presenca({required this.texto, required this.tamanho});

  final String texto;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Presença: $texto. Trocar',
      child: InkWell(
        onTap: () => showPresenceDialog(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 8, height: 8, color: TelinhaColors.verde),
              const SizedBox(width: 6),
              ExcludeSemantics(
                child: Text(texto,
                    style: TelinhaText.corpo(size: tamanho, color: TelinhaColors.textoSuave)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Avisos e ajustes. O sino reaproveita o widget atual (badge e diálogo);
/// só o desenho do ícone ainda é o antigo.
class _AvisosAjustes extends StatelessWidget {
  const _AvisosAjustes();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NotificationsBell(size: 44, iconSize: 22),
        const SizedBox(width: 2),
        Semantics(
          button: true,
          label: 'Ajustes e perfil',
          child: InkWell(
            onTap: () => showSettingsModal(context),
            borderRadius: BorderRadius.circular(22),
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: PixelIcon(kIcones['ajustes']!, color: TelinhaColors.texto, cell: 2.3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinhaMissao extends StatelessWidget {
  const _LinhaMissao({required this.canteiro, required this.ocupada, required this.aoTocar});

  final Canteiro canteiro;
  final bool ocupada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final feita = canteiro.feita;
    return Semantics(
      button: !feita,
      checked: feita,
      label: canteiro.task.title,
      child: InkWell(
        onTap: feita || ocupada ? null : aoTocar,
        child: SizedBox(
          height: 47,
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: feita ? TelinhaColors.verde : TelinhaColors.roxo,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: feita
                    ? Center(child: PixelIcon(kIcones['marca']!, color: TelinhaColors.contorno, cell: 2.2))
                    : ocupada
                        ? const Padding(
                            padding: EdgeInsets.all(7),
                            child: CircularProgressIndicator(strokeWidth: 2, color: TelinhaColors.texto),
                          )
                        : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(canteiro.task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TelinhaText.corpo()),
                ),
              ),
              const SizedBox(width: 8),
              Text(_prazo(canteiro),
                  style: TelinhaText.corpo(size: 15, color: TelinhaColors.textoSuave)),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinhaSimples extends StatelessWidget {
  const _LinhaSimples({required this.esquerda, required this.texto, required this.aoTocar});

  final String esquerda;
  final String texto;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aoTocar,
      child: SizedBox(
        height: 46,
        child: Row(
          children: [
            if (esquerda.isNotEmpty) ...[
              SizedBox(
                width: 86,
                child: Text(esquerda,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TelinhaText.corpo(color: TelinhaColors.azul)),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(texto,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TelinhaText.corpo()),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinhaLuz extends StatelessWidget {
  const _LinhaLuz({required this.luz, required this.aoTocar});

  final LightDevice luz;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final acesa = luz.state == LightState.on;
    return Semantics(
      toggled: acesa,
      button: true,
      label: 'Luz ${luz.name}',
      child: InkWell(
        onTap: aoTocar,
        child: SizedBox(
          height: 46,
          child: Row(
            children: [
              PixelIcon(kIcones['luz']!,
                  color: acesa ? TelinhaColors.amarelo : TelinhaColors.roxo, cell: 2.4),
              const SizedBox(width: 14),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(luz.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TelinhaText.corpo()),
                ),
              ),
              ExcludeSemantics(
                child: Text(acesa ? 'acesa' : 'apagada',
                    style: TelinhaText.corpo(size: 15, color: TelinhaColors.textoSuave)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.icone,
    required this.corIcone,
    required this.texto,
    required this.aoTocar,
    this.selecionado,
  });

  final List<String> icone;
  final Color corIcone;
  final String texto;
  final VoidCallback aoTocar;
  final bool? selecionado;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: selecionado,
      child: Material(
        color: TelinhaColors.rosto,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: aoTocar,
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 12),
                PixelIcon(icone, color: corIcone, cell: 2),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(texto.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TelinhaText.corpo(size: 15)),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BotaoTexto extends StatelessWidget {
  const _BotaoTexto({required this.texto, required this.aoTocar});

  final String texto;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: aoTocar,
        child: Text(texto, style: TelinhaText.corpo(color: TelinhaColors.amarelo)),
      ),
    );
  }
}

/// Tecla do corpo do aparelho (iPhone): afunda 4 px quando apertada.
class _Tecla extends StatefulWidget {
  const _Tecla({
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.ativa = false,
    this.grande = false,
  });

  final String rotulo;
  final List<String> icone;
  final VoidCallback aoTocar;
  final bool ativa;
  final bool grande;

  @override
  State<_Tecla> createState() => _TeclaState();
}

class _TeclaState extends State<_Tecla> {
  bool _apertada = false;

  @override
  Widget build(BuildContext context) {
    final largura = widget.grande ? 82.0 : 56.0;
    final altura = widget.grande ? 52.0 : 48.0;
    final sombra = widget.grande ? 6.0 : 5.0;
    final fundo = widget.grande
        ? TelinhaColors.amarelo
        : widget.ativa
            ? TelinhaColors.teclaAtiva
            : TelinhaColors.tecla;
    return Semantics(
      button: true,
      selected: widget.ativa,
      label: widget.rotulo,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _apertada = true),
        onTapCancel: () => setState(() => _apertada = false),
        onTapUp: (_) => setState(() => _apertada = false),
        onTap: widget.aoTocar,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: largura,
              height: altura + sombra,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: altura,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: TelinhaColors.corpoSombra,
                        borderRadius: BorderRadius.circular(altura / 2.2),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _apertada ? sombra - 1 : 0,
                    height: altura,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fundo,
                        borderRadius: BorderRadius.circular(altura / 2.2),
                      ),
                      child: Center(
                        child: PixelIcon(widget.icone, color: TelinhaColors.teclaTinta, cell: 2.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Text(widget.rotulo,
                  style: TelinhaText.corpo(size: 13, weight: FontWeight.w700, color: TelinhaColors.teclaTinta)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tecla da coluna do computador: ícone e rótulo dentro.
class _TeclaLarga extends StatelessWidget {
  const _TeclaLarga({
    required this.rotulo,
    required this.icone,
    required this.aoTocar,
    this.ativa = false,
    this.grande = false,
  });

  final String rotulo;
  final List<String> icone;
  final VoidCallback aoTocar;
  final bool ativa;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final altura = grande ? 82.0 : 54.0;
    final fundo = grande
        ? TelinhaColors.amarelo
        : ativa
            ? TelinhaColors.teclaAtiva
            : TelinhaColors.tecla;
    return Semantics(
      button: true,
      selected: ativa,
      label: rotulo,
      child: Container(
        width: 84,
        height: altura,
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: BorderRadius.circular(grande ? 30 : 16),
          boxShadow: [
            BoxShadow(color: TelinhaColors.corpoSombra, offset: Offset(0, grande ? 6 : 5)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(grande ? 30 : 16),
            onTap: aoTocar,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PixelIcon(icone, color: TelinhaColors.teclaTinta, cell: grande ? 3.4 : 2.2),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: Text(rotulo,
                      style: TelinhaText.corpo(size: 13, weight: FontWeight.w700, color: TelinhaColors.teclaTinta)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

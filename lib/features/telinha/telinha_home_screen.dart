import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/identity/identity_state.dart';
import '../../core/time/current_minute_provider.dart';
import '../../core/widgets/bmo_frame.dart';
import '../calendar/data/calendar_providers.dart';
import '../calendar/data/models/calendar_event.dart';
import '../home_devices/data/device.dart';
import '../home_devices/providers/devices_providers.dart';
import '../routines/providers/routines_providers.dart';
import '../routines/widgets/presence_button.dart';
import '../rss/data/rss_providers.dart';
import 'pixel/face_scene.dart';
import 'pixel/jardim_vivo.dart';
import 'pixel/pixel_grid.dart';
import 'pixel/sprites.dart';
import 'telinha_colors.dart';
import 'telinha_chat_ponte.dart';
import 'telinha_data.dart';
import 'widgets/pixel_teclas.dart';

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
  int _ticks = 0;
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
          : Timer.periodic(const Duration(milliseconds: JardimVivo.quadroMs), (_) {
              if (!mounted) return;
              // Os bichos andam a 10 quadros por segundo; o resto da cena
              // (flores, olhos) segue no ritmo de antes, um quadro a cada 160 ms.
              _ticks++;
              setState(() => _quadro = _ticks * JardimVivo.quadroMs ~/ 160);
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
    final naoLidas = ref.watch(unreadCountProvider).valueOrNull ?? 0;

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
      ceu: corDoCeu(agora),
      cartaNova: naoLidas > 0,
    );

    return Material(
      color: TelinhaColors.corpo,
      child: LayoutBuilder(
        builder: (context, box) {
          final computador = box.maxWidth >= kMobileBreakpoint;
          // Largura da tela no computador (menos margens, borda e a coluna
          // das teclas): a cena ganha um pixel de arte a cada ~5 px, então
          // o céu cabe inteiro em qualquer proporção, sem cortar o topo.
          final larguraTela = box.maxWidth - 26 - 12 - 124 - 10;
          final layout = computador
              ? LayoutCena.computadorPara((larguraTela / 5).round())
              : LayoutCena.iphone;
          JardimVivo.instancia.atualizar(semMovimento: _semMovimento);
          final cena = montarCena(
            layout: layout,
            bichos: JardimVivo.instancia.naCena(),
            quadro: _quadro,
            feitas: feitas,
            abrindo: _abrindo,
            semMovimento: _semMovimento,
            salaAcesa: sala?.state == LightState.on,
            soCasaENoticias: true,
            cartaNova: naoLidas > 0,
            ceu: momentoDoCeu(agora),
            agora: agora,
          );
          return computador
              ? _Computador(
                  dados: dados,
                  layout: layout,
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
    required this.ceu,
    required this.cartaNova,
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

  /// Cor do céu agora (muda com o horário).
  final Color ceu;

  /// Há notícia para ler: a bandeirinha da caixa de correio fica levantada.
  final bool cartaNova;
}

typedef _AoTocar = Future<void> Function(int canteiro, Canteiro c);

String _quandoEvento(CalendarEvent e) {
  final agora = DateTime.now();
  final hoje = DateTime(agora.year, agora.month, agora.day);
  final dia = DateTime(
      e.occurrenceDate.year, e.occurrenceDate.month, e.occurrenceDate.day);
  final diff = dia.difference(hoje).inDays;
  final bruta = e.allDay ? '' : (e.startTime ?? '');
  // O servidor manda "19:00:00"; aqui basta "19:00".
  final hora = bruta.length > 5 ? bruta.substring(0, 5) : bruta;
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
                    color: dados.ceu,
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
                          const Positioned(right: 6, top: 6, child: PixelAvisosAjustes()),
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
                        _Lugares(coding: dados.coding, cartaNova: dados.cartaNova, ir: ir),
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
                PixelTecla(rotulo: 'Início', icone: kIcones['inicio']!, ativa: true, aoTocar: () {}),
                PixelTecla(rotulo: 'Missões', icone: kIcones['missoes']!, aoTocar: () => ir('/missoes')),
                PixelTecla(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                PixelTecla(rotulo: 'Chat', icone: kIcones['chat']!, aoTocar: () => ir('/chat')),
                PixelTecla(rotulo: 'Calendário', icone: kIcones['cal']!, aoTocar: () => ir('/calendario')),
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
  const _Lugares({required this.coding, required this.cartaNova, required this.ir});

  final bool coding;
  final bool cartaNova;
  final void Function(String) ir;

  @override
  Widget build(BuildContext context) {
    final itens = <(String, List<String>, VoidCallback)>[
      ('Casa', kCasa, () => ir('/casa')),
      ('Notícias', cartaNova ? kCorreio : kCorreioBaixo, () => ir('/noticias')),
      ('Galeria', kCavalete, () => ir('/galeria')),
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
    required this.layout,
    required this.cena,
    required this.quadro,
    required this.aoTocar,
    required this.ir,
    required this.alternarLuz,
  });

  final LayoutCena layout;
  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final void Function(String) ir;
  final void Function(LightDevice) alternarLuz;

  @override
  Widget build(BuildContext context) {
    // A tela vai até embaixo, como nas outras telas. Em janela muito baixa
    // o conteúdo da tela rola por dentro; abaixo de 640 px a página rola.
    return LayoutBuilder(builder: (context, box) {
      final altura = math.max(640.0, box.maxHeight);
      return SingleChildScrollView(
        child: SizedBox(
          height: altura,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 26, 12, 26),
            child: _conteudo(),
          ),
        ),
      );
    });
  }

  Widget _conteudo() {
    return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A tela ocupa tudo menos a coluna das teclas.
          Expanded(
            child: _TelaComputador(
              dados: dados,
              layout: layout,
              cena: cena,
              quadro: quadro,
              aoTocar: aoTocar,
              ir: ir,
              alternarLuz: alternarLuz,
            ),
          ),
          SizedBox(
            width: 124,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 12, top: 4),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 13,
                runSpacing: 13,
                children: [
                  PixelTeclaLarga(rotulo: 'Início', icone: kIcones['inicio']!, ativa: true, aoTocar: () {}),
                  PixelTeclaLarga(rotulo: 'Missões', icone: kIcones['missoes']!, aoTocar: () => ir('/missoes')),
                  PixelTeclaLarga(rotulo: 'Calendário', icone: kIcones['cal']!, aoTocar: () => ir('/calendario')),
                  PixelTeclaLarga(rotulo: 'Chat', icone: kIcones['chat']!, aoTocar: () => ir('/chat')),
                  PixelTeclaLarga(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                  PixelTeclaLarga(rotulo: 'Notícias', icone: kIcones['noticias']!, aoTocar: () => ir('/noticias')),
                  PixelTeclaLarga(rotulo: 'Casa', icone: kIcones['casa']!, aoTocar: () => ir('/casa')),
                  PixelTeclaLarga(rotulo: 'Galeria', icone: kIcones['galeria']!, aoTocar: () => ir('/galeria')),
                  if (dados.coding)
                    PixelTeclaLarga(rotulo: 'Coding', icone: kIcones['coding']!, aoTocar: () => ir('/coding')),
                  PixelTeclaLarga(rotulo: 'Cofre', icone: kIcones['cofre']!, aoTocar: () => ir('/cofre')),
                ],
              ),
            ),
          ),
        ],
    );
  }
}

class _TelaComputador extends StatelessWidget {
  const _TelaComputador({
    required this.dados,
    required this.layout,
    required this.cena,
    required this.quadro,
    required this.aoTocar,
    required this.ir,
    required this.alternarLuz,
  });

  final LayoutCena layout;
  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final void Function(String) ir;
  final void Function(LightDevice) alternarLuz;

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
          LayoutBuilder(builder: (context, box) {
              final w = box.maxWidth;
              final lc = layout;
              // A altura acompanha a largura: a cena aparece inteira.
              final cel = w / lc.w;
              final alturaCena = lc.h * cel;
              const ox = 0.0;
              const oy = 0.0;
              Widget lugar(String nome, String rota, int x, int largura, {VoidCallback? acao}) {
                return Positioned(
                  left: ox + x * cel - 8,
                  width: largura * cel + 16,
                  top: oy + 34 * cel,
                  height: 26 * cel,
                  // Sem rótulo escrito (pedido de 28/12): o desenho já diz o que
                  // é. Continua clicável, e o leitor de tela ainda fala o nome.
                  child: Semantics(
                    label: nome,
                    button: true,
                    child: InkWell(onTap: acao ?? () => ir(rota), child: const SizedBox.expand()),
                  ),
                );
              }

              return SizedBox(
                height: alturaCena,
                child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: dados.ceu,
                      child: _Cena(cena: cena, versao: quadro, fit: PixelFit.cover),
                    ),
                  ),
                  lugar('Notícias', '/noticias', lc.xNoticias, 14),
                  lugar('Casa', '/casa', lc.xCasa, 24),
                  Positioned(
                    left: 34,
                    top: 30,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(dados.hora, style: TelinhaText.relogio.copyWith(fontSize: 32, height: 44 / 32)),
                        Text(dados.data,
                            style: TelinhaText.corpo(size: 17, color: TelinhaColors.textoCeuSuave)),
                        _Presenca(texto: dados.presenca, tamanho: 16),
                      ],
                    ),
                  ),
                  const Positioned(right: 24, top: 24, child: PixelAvisosAjustes()),
                ],
                ),
              );
            }),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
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
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(34, 14, 34, 24),
            child: _CampoEscrever(ir: ir),
          ),
        ],
      ),
    );
  }
}

/// Campo "Escreva" da Home: dá para escrever aqui mesmo. Ao enviar, o
/// texto vai para o Chat, que abre já mandando a mensagem.
class _CampoEscrever extends ConsumerStatefulWidget {
  const _CampoEscrever({required this.ir});

  final void Function(String) ir;

  @override
  ConsumerState<_CampoEscrever> createState() => _CampoEscreverState();
}

class _CampoEscreverState extends ConsumerState<_CampoEscrever> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _enviar() {
    final t = _texto.text.trim();
    if (t.isEmpty) return;
    ref.read(mensagemDaHomeProvider.notifier).state = t;
    _texto.clear();
    widget.ir('/chat');
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TelinhaColors.caixa,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            const SizedBox(width: 20),
            ExcludeSemantics(
              child: Text('>', style: TelinhaText.fala.copyWith(fontSize: 26, color: TelinhaColors.amareloTexto)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: TextField(
                controller: _texto,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _enviar(),
                cursorColor: TelinhaColors.amareloTexto,
                style: TelinhaText.corpo(size: 17, weight: FontWeight.w500),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: 'Escreva ou aperte o botão amarelo para falar',
                  hintStyle: TelinhaText.corpo(size: 17, weight: FontWeight.w500, color: TelinhaColors.textoSuave),
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _texto,
              builder: (context, v, _) => v.text.trim().isEmpty
                  ? const SizedBox(width: 12)
                  : Padding(
                      padding: const EdgeInsets.only(left: 8, right: 6),
                      child: Semantics(
                        button: true,
                        label: 'Enviar',
                        child: Material(
                          color: TelinhaColors.verde,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _enviar,
                            child: const SizedBox(
                              width: 54,
                              height: 40,
                              child: Center(child: Icon(Icons.send_rounded, color: TelinhaColors.contorno, size: 22)),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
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
                    style: TelinhaText.corpo(size: tamanho, color: TelinhaColors.textoCeuSuave)),
              ),
            ],
          ),
        ),
      ),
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
                    style: TelinhaText.corpo(color: TelinhaColors.azulTexto)),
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
        color: TelinhaColors.caixa,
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
        child: Text(texto, style: TelinhaText.corpo(color: TelinhaColors.amareloTexto)),
      ),
    );
  }
}

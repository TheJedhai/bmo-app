import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/identity/identity_provider.dart';
import '../../core/identity/identity_state.dart';
import '../../core/time/current_minute_provider.dart';
import '../../core/widgets/bmo_frame.dart';
import '../cadernos/data/caderno_providers.dart';
import '../calendar/data/calendar_providers.dart';
import '../calendar/data/models/calendar_event.dart';
import '../habits/data/habito.dart';
import '../home_devices/data/device.dart';
import '../missions/data/models/task.dart';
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
import 'telas/pixel_habitos_screen.dart';
import 'telinha_data.dart';
import 'widgets/pixel_teclas.dart';

/// Home Pixel: tudo acontece na telinha que é o rosto do BMO.
///
/// Os olhos ficam no alto, o chão do jardim é o sorriso e cada hábito de
/// hoje é uma flor (desde 28/12/2026; antes eram as missões). Marcar um
/// hábito abre a flor aos poucos (broto, meio aberta, aberta), alegra os
/// olhos e o sorriso cresce com a parte do dia feita. Nada murcha.
/// As missões continuam na Home: um botão no iPhone e uma coluna no
/// computador.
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

  /// Último hábito marcado sem fechar a meta, para a fala "Mais uma!".
  Habito? _ultimoMarcado;
  int _quadroMarcado = -99;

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

  /// Conclui a missão; ela some da coluna quando a lista volta do servidor.
  /// As flores são dos hábitos, então concluir missão não abre flor.
  Future<void> _tocarMissao(Task t) async {
    if (_concluindo.contains(t.id)) return;
    setState(() => _concluindo.add(t.id));
    try {
      await concluirMissao(ref, t.id);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Não consegui concluir a missão agora.')),
      );
    } finally {
      if (mounted) setState(() => _concluindo.remove(t.id));
    }
  }

  Future<void> _tocarHabito(int canteiro, Habito h) async {
    if (h.done) return;
    final novo = await marcarHabito(context, ref, h);
    if (!mounted || novo == null) return;
    setState(() {
      if (novo.done) {
        _ultimoMarcado = null;
        if (!_semMovimento && canteiro < 4) _abrindo = FlorAbrindo(canteiro, _quadro);
      } else {
        _ultimoMarcado = novo;
        _quadroMarcado = _quadro;
      }
    });
  }

  void _ir(String rota) => context.go(rota);

  @override
  Widget build(BuildContext context) {
    final missoes = ref.watch(missoesDaHomeProvider).valueOrNull ?? const [];
    final jardim = ref.watch(jardimProvider).valueOrNull ?? JardimDoDia.vazio;
    final agora = ref.watch(currentMinuteProvider);
    final luzes = ref.watch(devicesProvider).valueOrNull ?? const {};
    final eventos = ref.watch(upcomingEventsProvider(3)).valueOrNull ?? const [];
    final presenca = ref.watch(presenceControllerProvider).valueOrNull;
    final features = ref.watch(enabledFeaturesProvider);
    final naoLidas = ref.watch(unreadCountProvider).valueOrNull ?? 0;
    final avisos = ref.watch(unreadBadgesProvider).valueOrNull ?? UnreadCounts.none;
    final prontas = ref.watch(ideiasProntasProvider);

    final idade = _abrindo == null ? 99 : _quadro - _abrindo!.quadro;
    final marcado = _ultimoMarcado != null && _quadro - _quadroMarcado < 14 ? _ultimoMarcado : null;
    final fala = idade < 14
        ? 'Abriu mais uma flor!'
        : marcado != null
            ? 'Mais uma! ${marcado.count} de ${marcado.timesPerDay}'
            : falaDoJardim(jardim);

    final sala = _luzDaSala(luzes);
    final dados = _DadosHome(
      missoes: missoes,
      jardim: jardim,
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
      noticiasNaoLidas: naoLidas,
      codingNaoLidas: avisos.coding,
      ideiasProntas: prontas,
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
            feitas: jardim.feitas,
            meias: jardim.meias,
            abertas: jardim.abertas,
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
                  aoTocarHabito: _tocarHabito,
                  ir: _ir,
                  alternarLuz: _alternarLuz,
                )
              : _Iphone(
                  dados: dados,
                  cena: cena,
                  quadro: _quadro,
                  aoTocar: _tocarMissao,
                  aoTocarHabito: _tocarHabito,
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
    required this.missoes,
    required this.jardim,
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
    this.noticiasNaoLidas = 0,
    this.codingNaoLidas = 0,
    this.ideiasProntas = 0,
  });

  /// Missões da coluna Missões do computador, já na ordem e sem as feitas
  /// (ver [missoesDaHome]).
  final List<Task> missoes;

  /// Hábitos de hoje: as flores do jardim.
  final JardimDoDia jardim;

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

  /// Contadores dos lugares do jardim no iPhone (notícias e Coding).
  final int noticiasNaoLidas;
  final int codingNaoLidas;

  /// Ideias do caderno de pesquisa esperando decisão (contador do Caderno).
  final int ideiasProntas;
}

typedef _AoTocar = Future<void> Function(Task t);
typedef _AoTocarHabito = Future<void> Function(int canteiro, Habito h);

/// O que o BMO diz embaixo do rosto, a partir dos hábitos de hoje.
String falaDoJardim(JardimDoDia j) {
  final h = j.habitos;
  if (h.isEmpty) return 'Nenhum hábito para hoje';
  final faltam = h.where((x) => !x.done && !x.skipped).toList();
  if (faltam.isEmpty) return 'Jardim todo aberto hoje!';
  if (faltam.length == 1) {
    final f = faltam.first;
    if (f.timesPerDay > 1 && f.count > 0) {
      return f.falta == 1 ? 'Só falta mais uma de ${f.title}' : 'Faltam ${f.falta} de ${f.title}';
    }
    return 'Só falta ${f.title}';
  }
  // "Flores" só quando todo hábito de hoje tem flor (até 4); com mais, fala
  // em hábitos, porque do 5º em diante eles não estão no jardim.
  if (h.length <= 4) {
    return '${const ['', '', 'Duas', 'Três', 'Quatro'][faltam.length]} flores esperando';
  }
  const nomes = ['', '', 'Dois', 'Três', 'Quatro', 'Cinco', 'Seis', 'Sete', 'Oito', 'Nove', 'Dez'];
  return faltam.length < nomes.length ? '${nomes[faltam.length]} hábitos esperando' : '${faltam.length} hábitos esperando';
}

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

String _prazo(Task t) {
  if (t.dueDate == null) return '';
  if (t.isOverdue) return 'atrasada';
  final hora = t.dueTime;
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
    required this.aoTocarHabito,
    required this.ir,
    required this.alternarLuz,
  });

  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final _AoTocarHabito aoTocarHabito;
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
                  // Só o meio rola (quando há mais de 4 hábitos). Os lugares
                  // ficam sempre à vista no pé da tela, como no desenho
                  // original: todas as telas a um toque (pedido de 28/12/2026).
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                      children: [
                        Semantics(
                          liveRegion: true,
                          child: Text(dados.fala,
                              textAlign: TextAlign.center, style: TelinhaText.fala),
                        ),
                        const SizedBox(height: 2),
                        for (var i = 0; i < dados.jardim.habitos.length; i++)
                          _LinhaHabito(
                            habito: dados.jardim.habitos[i],
                            flor: i < kOrdemFlores.length ? kOrdemFlores[i] : null,
                            aoTocar: () => aoTocarHabito(i, dados.jardim.habitos[i]),
                          ),
                        if (dados.jardim.habitos.isEmpty)
                          _BotaoTexto(
                            texto: 'Criar um hábito',
                            aoTocar: () => ir('/habitos'),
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
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
                    child: _Lugares(
                      coding: dados.coding,
                      cartaNova: dados.cartaNova,
                      noticias: dados.noticiasNaoLidas,
                      codingAvisos: dados.codingNaoLidas,
                      ideiasProntas: dados.ideiasProntas,
                      ir: ir,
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

/// Os lugares do jardim (iPhone): atalhos para as telas que não têm tecla,
/// sempre à vista no pé da tela, com o contador de cada uma.
class _Lugares extends StatelessWidget {
  const _Lugares({
    required this.coding,
    required this.cartaNova,
    required this.ir,
    this.noticias = 0,
    this.codingAvisos = 0,
    this.ideiasProntas = 0,
  });

  final bool coding;
  final bool cartaNova;
  final int noticias;
  final int codingAvisos;
  final int ideiasProntas;
  final void Function(String) ir;

  @override
  Widget build(BuildContext context) {
    final itens = <(String, List<String>, VoidCallback, int)>[
      ('Hábitos', kFlores['sol']!, () => ir('/habitos'), 0),
      ('Casa', kCasa, () => ir('/casa'), 0),
      ('Notícias', cartaNova ? kCorreio : kCorreioBaixo, () => ir('/noticias'), noticias),
      ('Galeria', kCavalete, () => ir('/galeria'), 0),
      ('Caderno', kCaderno, () => ir('/caderno'), ideiasProntas),
      if (coding) ('Coding', kComputador, () => ir('/coding'), codingAvisos),
      ('Cofre', kBau, () => ir('/cofre'), 0),
    ];
    return Semantics(
      container: true,
      label: 'Lugares do jardim',
      child: Row(
        children: [
          for (final it in itens)
            Expanded(
              child: Semantics(
                button: true,
                label: it.$4 > 0 ? '${it.$1}, ${it.$4} novas' : it.$1,
                child: InkWell(
                  onTap: it.$3,
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 66,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 46,
                          height: 34,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: PixelGridPainter(
                                    grid: _spriteGrid(it.$2.map((l) => l.replaceAll('j', 'y')).toList()),
                                    palette: kScenePalette,
                                    version: 0,
                                  ),
                                ),
                              ),
                              if (it.$4 > 0)
                                Positioned(
                                  right: -4,
                                  top: -6,
                                  child: ExcludeSemantics(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5),
                                      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                                      decoration: BoxDecoration(
                                        color: TelinhaColors.coral,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(it.$4 > 99 ? '99+' : '${it.$4}',
                                          style: TelinhaText.corpo(size: 12, weight: FontWeight.w800, color: TelinhaColors.textoCeu)),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        ExcludeSemantics(
                          child: Text(it.$1,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: TelinhaText.corpo(size: 12.5, weight: FontWeight.w700)),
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
    required this.aoTocarHabito,
    required this.ir,
    required this.alternarLuz,
  });

  final LayoutCena layout;
  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final _AoTocarHabito aoTocarHabito;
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
              aoTocarHabito: aoTocarHabito,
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
                  PixelTeclaLarga(rotulo: 'Hábitos', icone: kIcones['habitos']!, aoTocar: () => ir('/habitos')),
                  PixelTeclaLarga(rotulo: 'Calendário', icone: kIcones['cal']!, aoTocar: () => ir('/calendario')),
                  PixelTeclaLarga(rotulo: 'Chat', icone: kIcones['chat']!, aoTocar: () => ir('/chat')),
                  PixelTeclaLarga(rotulo: 'Falar', icone: kIcones['mic']!, grande: true, aoTocar: () => ir('/chat')),
                  PixelTeclaLarga(rotulo: 'Notícias', icone: kIcones['noticias']!, aoTocar: () => ir('/noticias')),
                  PixelTeclaLarga(rotulo: 'Casa', icone: kIcones['casa']!, aoTocar: () => ir('/casa')),
                  PixelTeclaLarga(rotulo: 'Galeria', icone: kIcones['galeria']!, aoTocar: () => ir('/galeria')),
                  PixelTeclaLarga(rotulo: 'Caderno', icone: kIcones['caderno']!, aoTocar: () => ir('/caderno')),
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
    required this.aoTocarHabito,
    required this.ir,
    required this.alternarLuz,
  });

  final LayoutCena layout;
  final _DadosHome dados;
  final PixelGrid cena;
  final int quadro;
  final _AoTocar aoTocar;
  final _AoTocarHabito aoTocarHabito;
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
            child: LayoutBuilder(builder: (context, box) {
              // Quatro colunas lado a lado quando cabem (tela cheia); senão,
              // duas por linha, como antes.
              const espaco = 32.0;
              final quatro = box.maxWidth >= 4 * 235 + 3 * espaco;
              final largura = quatro ? (box.maxWidth - 3 * espaco) / 4 : 290.0;
              return Wrap(
              spacing: quatro ? espaco : 40,
              runSpacing: 12,
              children: [
                _Secao(
                  titulo: 'Hábitos',
                  largura: largura,
                  acao: ('ver todos', () => ir('/habitos')),
                  filhos: [
                    for (var i = 0; i < dados.jardim.habitos.length; i++)
                      _LinhaHabito(
                        habito: dados.jardim.habitos[i],
                        flor: i < kOrdemFlores.length ? kOrdemFlores[i] : null,
                        aoTocar: () => aoTocarHabito(i, dados.jardim.habitos[i]),
                      ),
                    if (dados.jardim.habitos.isEmpty)
                      _BotaoTexto(texto: 'Criar um hábito', aoTocar: () => ir('/habitos')),
                  ],
                ),
                _Secao(
                  titulo: 'Missões',
                  largura: largura,
                  filhos: [
                    for (final m in dados.missoes)
                      _LinhaMissao(
                        missao: m,
                        ocupada: dados.concluindo.contains(m.id),
                        aoTocar: () => aoTocar(m),
                      ),
                    if (dados.missoes.isEmpty)
                      _BotaoTexto(texto: 'Abrir Missões', aoTocar: () => ir('/missoes')),
                  ],
                ),
                _Secao(
                  titulo: 'Agenda',
                  largura: largura,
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
                  largura: largura,
                  filhos: [
                    for (final l in dados.luzes)
                      _LinhaLuz(luz: l, aoTocar: () => alternarLuz(l)),
                    if (dados.luzes.isEmpty)
                      _LinhaSimples(esquerda: '', texto: 'Abrir a Casa', aoTocar: () => ir('/casa')),
                  ],
                ),
              ],
              );
            }),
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
  const _Secao({required this.titulo, required this.filhos, this.largura = 290, this.acao});

  final String titulo;
  final List<Widget> filhos;
  final double largura;

  /// Link pequeno à direita do título ("ver todos").
  final (String, VoidCallback)? acao;

  @override
  Widget build(BuildContext context) {
    final a = acao;
    return SizedBox(
      width: largura,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Altura fixa: com ou sem o link, os quatro títulos ficam na mesma linha.
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(titulo, style: TelinhaText.fala.copyWith(fontSize: 30)),
                  ),
                ),
                if (a != null)
                  Semantics(
                    button: true,
                    child: InkWell(
                      onTap: a.$2,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        child: Text(a.$1, style: TelinhaText.corpo(size: 15, color: TelinhaColors.azulTexto)),
                      ),
                    ),
                  ),
              ],
            ),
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
      label: 'Rosto na tela: dois olhos e um sorriso de onde crescem as flores dos hábitos de hoje',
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
  const _LinhaMissao({required this.missao, required this.ocupada, required this.aoTocar});

  final Task missao;
  final bool ocupada;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: missao.title,
      child: InkWell(
        onTap: ocupada ? null : aoTocar,
        child: SizedBox(
          height: 47,
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: TelinhaColors.roxo,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: ocupada
                    ? const Padding(
                        padding: EdgeInsets.all(7),
                        child: CircularProgressIndicator(strokeWidth: 2, color: TelinhaColors.texto),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(missao.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TelinhaText.corpo()),
                ),
              ),
              const SizedBox(width: 8),
              Text(_prazo(missao),
                  style: TelinhaText.corpo(size: 15, color: TelinhaColors.textoSuave)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Um hábito de hoje na Home: um toque marca +1, segurar abre o menu.
class _LinhaHabito extends ConsumerWidget {
  const _LinhaHabito({required this.habito, required this.flor, required this.aoTocar});

  final Habito habito;

  /// Qual flor ele é no jardim (nulo do 5º em diante).
  final String? flor;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = habito;
    final direita = estadoCurto(h);
    return Semantics(
      button: !h.done,
      checked: h.done,
      label: h.timesPerDay > 1 ? '${h.title}, ${h.count} de ${h.timesPerDay}' : h.title,
      child: InkWell(
        onTap: h.done ? null : aoTocar,
        onLongPress: () => abrirMenuHabito(context, ref, h),
        child: SizedBox(
          height: 47,
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: h.done ? TelinhaColors.verde : TelinhaColors.caixa,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Center(
                  child: h.done
                      ? PixelIcon(kIcones['marca']!, color: TelinhaColors.contorno, cell: 2.2)
                      : FlorMini(flor: flor, estado: h.flor, cell: 1.5),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TelinhaText.corpo()),
                ),
              ),
              if (h.timesPerDay > 1 && !h.skipped) ...[
                const SizedBox(width: 8),
                BolinhasHabito(feitas: h.count, total: h.timesPerDay, tamanho: 7),
              ],
              if (direita.isNotEmpty) ...[
                const SizedBox(width: 6),
                ExcludeSemantics(
                  child: Text(direita, style: TelinhaText.corpo(size: 15, color: TelinhaColors.textoSuave)),
                ),
              ],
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

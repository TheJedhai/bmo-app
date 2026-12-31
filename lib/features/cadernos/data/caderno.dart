/// Modelos do caderno de pesquisa (`/api/v1/cadernos` do bmo-server).
///
/// O caderno pesquisa um tema por várias noites: levanta ideias, investiga
/// cada uma com cinco perguntas fixas (a ficha) e dá um parecer. As ideias
/// prontas esperam a decisão do usuário.
library;

DateTime? _data(Object? v) => v is String ? DateTime.tryParse(v)?.toLocal() : null;

String? _texto(Object? v) {
  if (v is! String) return null;
  final limpo = v.trim();
  return limpo.isEmpty ? null : limpo;
}

/// Estados de uma ideia, na ordem em que a tela mostra.
enum EstadoIdeia {
  pronta,
  investigando,
  nova,
  aceita,
  descartada;

  static EstadoIdeia? deTexto(Object? v) {
    for (final e in values) {
      if (e.name == v) return e;
    }
    return null;
  }
}

class Caderno {
  const Caderno({
    required this.id,
    required this.nome,
    required this.tema,
    required this.criterios,
    required this.lugares,
    required this.ativo,
    required this.contagens,
    this.ultimoPassoEm,
  });

  final int id;
  final String nome;
  final String tema;
  final String criterios;
  final List<String> lugares;
  final bool ativo;
  final Map<EstadoIdeia, int> contagens;
  final DateTime? ultimoPassoEm;

  int get prontas => contagens[EstadoIdeia.pronta] ?? 0;

  factory Caderno.fromJson(Map<String, dynamic> j) {
    final contagens = <EstadoIdeia, int>{};
    final bruto = j['contagens'];
    if (bruto is Map) {
      bruto.forEach((k, v) {
        final e = EstadoIdeia.deTexto(k);
        if (e != null && v is num) contagens[e] = v.toInt();
      });
    }
    return Caderno(
      id: j['id'] as int,
      nome: j['nome'] as String? ?? 'Caderno',
      tema: j['tema'] as String? ?? '',
      criterios: j['criterios'] as String? ?? '',
      lugares: [for (final l in (j['lugares'] as List<dynamic>? ?? const [])) '$l'],
      ativo: j['ativo'] as bool? ?? true,
      contagens: contagens,
      ultimoPassoEm: _data(j['ultimo_passo_em']),
    );
  }
}

/// Uma nota conferida no navegador: o valor, o trecho e de onde veio.
class Anotacao {
  const Anotacao({required this.valor, required this.trecho, required this.url, this.site});

  final String valor;
  final String trecho;
  final String url;
  final String? site;

  factory Anotacao.fromJson(Map<String, dynamic> j) => Anotacao(
        valor: j['valor'] as String? ?? '',
        trecho: j['trecho'] as String? ?? '',
        url: j['url'] as String? ?? '',
        site: _texto(j['site']),
      );
}

enum EstadoPergunta { emAberto, respondida, naoEncontrada }

EstadoPergunta _estadoPergunta(Object? v) => switch (v) {
      'respondida' => EstadoPergunta.respondida,
      'nao_encontrada' => EstadoPergunta.naoEncontrada,
      _ => EstadoPergunta.emAberto,
    };

/// Uma das cinco perguntas da ficha.
class PerguntaFicha {
  const PerguntaFicha({
    required this.chave,
    required this.enunciado,
    required this.estado,
    this.resposta,
    this.anotacoes = const [],
  });

  final String chave;
  final String enunciado;
  final EstadoPergunta estado;
  final String? resposta;
  final List<Anotacao> anotacoes;

  factory PerguntaFicha.fromJson(Map<String, dynamic> j) => PerguntaFicha(
        chave: j['chave'] as String? ?? '',
        enunciado: j['enunciado'] as String? ?? '',
        estado: _estadoPergunta(j['estado']),
        resposta: _texto(j['resposta']),
        anotacoes: [
          for (final n in (j['anotacoes'] as List<dynamic>? ?? const []))
            Anotacao.fromJson(n as Map<String, dynamic>),
        ],
      );
}

/// Quanto da ficha já foi resolvido (respondida ou não encontrada).
class ResumoFicha {
  const ResumoFicha({this.respondidas = 0, this.naoEncontradas = 0, this.emAberto = 0});

  final int respondidas;
  final int naoEncontradas;
  final int emAberto;

  int get total => respondidas + naoEncontradas + emAberto;
  int get resolvidas => respondidas + naoEncontradas;

  factory ResumoFicha.fromJson(Object? v) {
    if (v is! Map) return const ResumoFicha();
    int n(String k) => (v[k] as num?)?.toInt() ?? 0;
    return ResumoFicha(respondidas: n('respondida'), naoEncontradas: n('nao_encontrada'), emAberto: n('em_aberto'));
  }
}

class IdeiaCaderno {
  const IdeiaCaderno({
    required this.id,
    required this.cadernoId,
    required this.titulo,
    required this.resumo,
    required this.origemUrl,
    required this.estado,
    this.lugarOrigem,
    this.motivo,
    this.motivoDoUsuario = false,
    this.parecerMotivo,
    this.parecerRiscos = const [],
    this.parecerMenorTeste,
    this.parecerPrevisao,
    this.ficha = const ResumoFicha(),
    this.perguntas = const [],
    this.criadaEm,
    this.prontaEm,
    this.decididaEm,
  });

  final int id;
  final int cadernoId;
  final String titulo;
  final String resumo;
  final String origemUrl;
  final EstadoIdeia estado;
  final String? lugarOrigem;
  final String? motivo;
  final bool motivoDoUsuario;
  final String? parecerMotivo;
  final List<String> parecerRiscos;
  final String? parecerMenorTeste;
  final String? parecerPrevisao;
  final ResumoFicha ficha;

  /// Só vem no detalhe (`GET /cadernos/{id}/ideias/{ideia}`).
  final List<PerguntaFicha> perguntas;
  final DateTime? criadaEm;
  final DateTime? prontaEm;
  final DateTime? decididaEm;

  factory IdeiaCaderno.fromJson(Map<String, dynamic> j) => IdeiaCaderno(
        id: j['id'] as int,
        cadernoId: j['caderno_id'] as int,
        titulo: j['titulo'] as String? ?? '',
        resumo: j['resumo'] as String? ?? '',
        origemUrl: j['origem_url'] as String? ?? '',
        estado: EstadoIdeia.deTexto(j['estado']) ?? EstadoIdeia.nova,
        lugarOrigem: _texto(j['lugar_origem']),
        motivo: _texto(j['motivo']),
        motivoDoUsuario: j['motivo_origem'] == 'usuario',
        parecerMotivo: _texto(j['parecer_motivo']),
        parecerRiscos: [
          for (final r in (j['parecer_riscos'] as List<dynamic>? ?? const []))
            if (_texto(r) != null) _texto(r)!,
        ],
        parecerMenorTeste: _texto(j['parecer_menor_teste']),
        parecerPrevisao: _texto(j['parecer_previsao']),
        ficha: ResumoFicha.fromJson(j['ficha']),
        perguntas: [
          for (final p in (j['perguntas'] as List<dynamic>? ?? const []))
            PerguntaFicha.fromJson(p as Map<String, dynamic>),
        ],
        criadaEm: _data(j['criada_em']),
        prontaEm: _data(j['pronta_em']),
        decididaEm: _data(j['decidida_em']),
      );
}

enum EstadoNoite { terminada, emAndamento, interrompida }

/// Ideia tocada numa noite.
class IdeiaDaNoite {
  const IdeiaDaNoite({required this.id, required this.cadernoId, required this.caderno, required this.titulo, required this.estado});

  final int id;
  final int cadernoId;
  final String caderno;
  final String titulo;
  final EstadoIdeia estado;

  factory IdeiaDaNoite.fromJson(Map<String, dynamic> j) => IdeiaDaNoite(
        id: j['id'] as int,
        cadernoId: j['caderno_id'] as int,
        caderno: j['caderno'] as String? ?? '',
        titulo: j['titulo'] as String? ?? '',
        estado: EstadoIdeia.deTexto(j['estado']) ?? EstadoIdeia.nova,
      );
}

/// Uma noite do caderno (`GET /cadernos/noites`). [noite] é o dia em que o
/// usuário acorda: a noite de 30 para 31/12 é 31/12.
class NoiteCaderno {
  const NoiteCaderno({
    required this.noite,
    required this.quandoFalado,
    required this.estado,
    required this.resumo,
    required this.texto,
    this.motivoFim,
    this.passos = 0,
    this.buscas = 0,
    this.avancou = false,
    this.ideias = const [],
  });

  final DateTime noite;
  final String quandoFalado;
  final EstadoNoite estado;
  final String resumo;
  final String texto;
  final String? motivoFim;
  final int passos;
  final int buscas;
  final bool avancou;
  final List<IdeiaDaNoite> ideias;

  factory NoiteCaderno.fromJson(Map<String, dynamic> j) => NoiteCaderno(
        noite: DateTime.parse(j['noite'] as String),
        quandoFalado: j['quando_falado'] as String? ?? '',
        estado: switch (j['estado']) {
          'em_andamento' => EstadoNoite.emAndamento,
          'interrompida' => EstadoNoite.interrompida,
          _ => EstadoNoite.terminada,
        },
        resumo: j['resumo'] as String? ?? '',
        texto: j['texto'] as String? ?? '',
        motivoFim: _texto(j['motivo_fim_falado']),
        passos: (j['passos'] as num?)?.toInt() ?? 0,
        buscas: (j['buscas'] as num?)?.toInt() ?? 0,
        avancou: j['avancou'] as bool? ?? false,
        ideias: [
          for (final i in (j['ideias'] as List<dynamic>? ?? const []))
            IdeiaDaNoite.fromJson(i as Map<String, dynamic>),
        ],
      );
}

/// O que o usuário decide sobre uma ideia (POST `.../decisao`).
enum DecisaoIdeia {
  aceitar('aceitar'),
  descartar('descartar'),
  investigarMais('investigar_mais'),
  reabrir('reabrir');

  const DecisaoIdeia(this.api);
  final String api;
}

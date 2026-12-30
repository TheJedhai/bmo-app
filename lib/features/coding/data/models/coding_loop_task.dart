// Tarefa do coding em loop (`/api/v1/coding-loop/tasks`): o modelo local
// trabalha item por item até os testes passarem, e a DeepSeek confere uma
// vez no fim. Classes simples, sem gerador de código.

/// Um item do plano (ou pedido pela conferência da DeepSeek).
class CodingLoopItem {
  final int id;
  final String titulo;
  final String status; // pendente, fazendo, feito, travado
  final String origem; // plano, deepseek, testes
  final int rodada;
  final int tentativas;
  final String? resumo;
  final String? motivo;
  final String? nota;

  const CodingLoopItem({
    required this.id,
    required this.titulo,
    required this.status,
    required this.origem,
    required this.rodada,
    required this.tentativas,
    this.resumo,
    this.motivo,
    this.nota,
  });

  factory CodingLoopItem.fromJson(Map<String, dynamic> j) => CodingLoopItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        titulo: j['titulo'] as String? ?? '',
        status: j['status'] as String? ?? 'pendente',
        origem: j['origem'] as String? ?? 'plano',
        rodada: (j['rodada'] as num?)?.toInt() ?? 1,
        tentativas: (j['tentativas'] as num?)?.toInt() ?? 0,
        resumo: j['resumo'] as String?,
        motivo: j['motivo'] as String?,
        nota: j['nota'] as String?,
      );
}

/// Última conferência da DeepSeek.
class CodingLoopRevisao {
  final bool aprovado;
  final String resumo;
  final List<String> oQueFazer;
  final int? rodada;

  const CodingLoopRevisao({required this.aprovado, required this.resumo, required this.oQueFazer, this.rodada});

  factory CodingLoopRevisao.fromJson(Map<String, dynamic> j) {
    final pedidos = <String>[];
    for (final p in (j['o_que_fazer'] as List<dynamic>? ?? const [])) {
      if (p is Map<String, dynamic>) {
        final t = (p['titulo'] ?? p['pedido'] ?? '').toString();
        if (t.isNotEmpty) pedidos.add(t);
      } else if (p != null) {
        pedidos.add(p.toString());
      }
    }
    return CodingLoopRevisao(
      aprovado: j['aprovado'] == true,
      resumo: j['resumo'] as String? ?? '',
      oQueFazer: pedidos,
      rodada: (j['rodada'] as num?)?.toInt(),
    );
  }
}

class CodingLoopTask {
  final int id;
  final int projectId;
  final String objective;
  final String status;
  final String quando;
  final bool internet;
  final String? branch;
  final int rodada;
  final int maxRodadas;
  final List<CodingLoopItem> itens;
  final int itensFeitos;
  final int itensTravados;
  final CodingLoopRevisao? revisao;
  final int revisoes;
  final double custoUsd;
  final String? ultimoEvento;
  final String? erro;
  final String? esperando;

  const CodingLoopTask({
    required this.id,
    required this.projectId,
    required this.objective,
    required this.status,
    required this.quando,
    required this.internet,
    required this.rodada,
    required this.maxRodadas,
    required this.itens,
    required this.itensFeitos,
    required this.itensTravados,
    required this.revisoes,
    required this.custoUsd,
    this.branch,
    this.revisao,
    this.ultimoEvento,
    this.erro,
    this.esperando,
  });

  factory CodingLoopTask.fromJson(Map<String, dynamic> j) {
    final rev = j['revisao'];
    return CodingLoopTask(
      id: (j['id'] as num).toInt(),
      projectId: (j['project_id'] as num?)?.toInt() ?? 0,
      objective: j['objective'] as String? ?? '',
      status: j['status'] as String? ?? 'preparando',
      quando: j['quando'] as String? ?? 'agora',
      internet: j['internet'] == true,
      branch: j['branch'] as String?,
      rodada: (j['rodada'] as num?)?.toInt() ?? 1,
      maxRodadas: (j['max_rodadas'] as num?)?.toInt() ?? 3,
      itens: [
        for (final i in (j['itens'] as List<dynamic>? ?? const []))
          if (i is Map<String, dynamic>) CodingLoopItem.fromJson(i),
      ],
      itensFeitos: (j['itens_feitos'] as num?)?.toInt() ?? 0,
      itensTravados: (j['itens_travados'] as num?)?.toInt() ?? 0,
      revisao: rev is Map<String, dynamic> ? CodingLoopRevisao.fromJson(rev) : null,
      revisoes: (j['revisoes'] as num?)?.toInt() ?? 0,
      custoUsd: (j['custo_usd'] as num?)?.toDouble() ?? 0,
      ultimoEvento: j['ultimo_evento'] as String?,
      erro: j['erro'] as String?,
      esperando: j['esperando'] as String?,
    );
  }

  /// Ainda trabalhando (vale atualizar a tela sozinha).
  bool get ativa => const {'preparando', 'planejando', 'trabalhando', 'conferindo'}.contains(status);

  bool get podeCancelar => ativa;
  bool get podeContinuar => status == 'travada';
  bool get podeJuntar => status == 'pronta';
}

/// Nome do estado para a tela.
String codingLoopStatusLabel(String status) => switch (status) {
      'preparando' => 'Preparando',
      'planejando' => 'Planejando',
      'trabalhando' => 'Trabalhando',
      'conferindo' => 'Conferindo',
      'pronta' => 'Pronta para juntar',
      'juntada' => 'Juntada',
      'travada' => 'Travada',
      'cancelada' => 'Cancelada',
      _ => status,
    };

String codingLoopItemLabel(String status) => switch (status) {
      'pendente' => 'falta',
      'fazendo' => 'fazendo',
      'feito' => 'feito',
      'travado' => 'travou',
      _ => status,
    };

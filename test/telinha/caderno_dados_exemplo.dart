import 'package:bmo_app/features/cadernos/data/caderno.dart';

/// Dados de exemplo do caderno para os testes da tela.
final cadernoExemplo = Caderno.fromJson({
  'id': 1,
  'nome': 'Renda extra',
  'tema': 'Pequenos serviços na internet que o BMO consiga manter sozinho',
  'criterios': 'até US\$ 100 por mês, pouco trabalho',
  'lugares': ['apify.com', 'rapidapi.com'],
  'ativo': true,
  'contagens': {'pronta': 2, 'investigando': 1, 'nova': 2, 'aceita': 1, 'descartada': 3},
});

Map<String, dynamic> _ideia(int id, String titulo, String estado, {Map<String, int>? ficha, Map<String, dynamic> extra = const {}}) => {
      'id': id,
      'caderno_id': 1,
      'titulo': titulo,
      'resumo': 'Resumo de exemplo da ideia $titulo.',
      'origem_url': 'https://apify.com/store',
      'lugar_origem': 'apify.com',
      'estado': estado,
      'ficha': ficha ?? {'respondida': 5, 'nao_encontrada': 0, 'em_aberto': 0},
      ...extra,
    };

final ideiasExemplo = [
  IdeiaCaderno.fromJson(_ideia(10, 'Idade de domínio', 'pronta', extra: {
    'resumo': 'API que diz há quanto tempo um domínio existe, para lojas checarem sites suspeitos.',
    'parecer_motivo': 'Já tem gente pagando por isso na Apify e na RapidAPI, e o BMO mantém sozinho.',
    'parecer_riscos': ['Os dados do WHOIS mudam de formato.', 'Concorrência com preço baixo.'],
    'parecer_menor_teste': 'Publicar um ator grátis na Apify e ver se alguém usa em duas semanas.',
    'parecer_previsao': 'Entre US\$ 10 e US\$ 30 por mês.',
  })),
  IdeiaCaderno.fromJson(_ideia(11, 'Headers de segurança', 'pronta', extra: {
    'resumo': 'Confere os cabeçalhos de segurança de um site e dá uma nota.',
    'parecer_motivo': 'Agências pequenas pagam por relatórios simples.',
    'parecer_riscos': ['Ferramentas grátis fazem parecido.'],
    'parecer_menor_teste': 'Oferecer 20 relatórios grátis num grupo de agências.',
    'parecer_previsao': 'Não dá para estimar.',
  })),
  IdeiaCaderno.fromJson(_ideia(12, 'Alerta de preço de passagem', 'investigando',
      ficha: {'respondida': 2, 'nao_encontrada': 1, 'em_aberto': 2})),
  IdeiaCaderno.fromJson(_ideia(13, 'Resumo de avaliações do Google', 'nova')),
  IdeiaCaderno.fromJson(_ideia(14, 'Monitor de CNPJ', 'nova')),
  IdeiaCaderno.fromJson(_ideia(15, 'Fila de reclamações', 'aceita', extra: {'decidida_em': '2026-12-29T10:00:00-03:00'})),
  IdeiaCaderno.fromJson(_ideia(16, 'Cupom de desconto', 'descartada',
      extra: {'motivo': 'dá trabalho demais', 'motivo_origem': 'usuario', 'decidida_em': '2026-12-28T10:00:00-03:00'})),
];

final noitesExemplo = [
  NoiteCaderno.fromJson({
    'noite': '2026-12-31',
    'quando_falado': 'a noite passada, de quarta para quinta (30 para 31/12)',
    'estado': 'terminada',
    'resumo': 'No caderno Renda extra, 2 ideias ficaram prontas para você decidir: Idade de domínio, Headers de segurança.',
    'texto': 'Caderno de pesquisa',
    'motivo_fim_falado': 'parou porque já há três ideias prontas esperando decisão',
    'passos': 6,
    'buscas': 14,
    'avancou': true,
    'ideias': [],
  }),
  NoiteCaderno.fromJson({
    'noite': '2026-12-30',
    'quando_falado': 'a noite anterior, de terça para quarta (29 para 30/12)',
    'estado': 'terminada',
    'resumo': 'No caderno Renda extra, 3 ideias novas apareceram.',
    'texto': 'Caderno de pesquisa',
    'passos': 4,
    'buscas': 9,
    'avancou': true,
    'ideias': [],
  }),
];

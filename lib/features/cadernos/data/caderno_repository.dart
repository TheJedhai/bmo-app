import 'caderno.dart';
import 'caderno_client.dart';

/// Camada fina sobre [CadernoClient], como nas outras features.
class CadernoRepository {
  CadernoRepository(this._client);

  final CadernoClient _client;

  Future<List<Caderno>> cadernos() => _client.cadernos();
  Future<List<IdeiaCaderno>> ideias(int cadernoId) => _client.ideias(cadernoId);
  Future<IdeiaCaderno> ideia(int cadernoId, int ideiaId) => _client.ideia(cadernoId, ideiaId);
  Future<List<NoiteCaderno>> noites({int dias = 7}) => _client.noites(dias: dias);
  Future<IdeiaCaderno> decidir(int cadernoId, int ideiaId, DecisaoIdeia acao, {String? motivo}) =>
      _client.decidir(cadernoId, ideiaId, acao, motivo: motivo);
}

import 'habito.dart';
import 'habitos_client.dart';

/// Camada fina sobre [HabitosClient], como nas outras features.
class HabitosRepository {
  HabitosRepository(this._client);

  final HabitosClient _client;

  Future<List<Habito>> hoje() => _client.hoje();
  Future<List<DiaHabitos>> semana({int dias = 7}) => _client.semana(dias: dias);
  Future<Habito> marcar(int id, {int vezes = 1}) => _client.marcar(id, vezes: vezes);
  Future<Habito> desmarcar(int id, {int vezes = 1}) => _client.desmarcar(id, vezes: vezes);
  Future<Habito> pular(int id, {bool pulado = true}) => _client.pular(id, pulado: pulado);
  Future<void> criar(DadosHabito d) => _client.criar(d);
  Future<void> editar(int id, DadosHabito d) => _client.editar(id, d);
  Future<void> apagar(int id) => _client.apagar(id);
  Future<void> reordenar(List<int> ids) => _client.reordenar(ids);
}

import '../../quadras/domain/quadra.dart';
import '../domain/reserva.dart';
import 'agendamento_repositorio.dart';
import 'dados_simulados.dart';

/// Repositório com os dados simulados (sem Supabase): usado nos testes e
/// quando a aplicação roda sem as chaves.
class AgendamentoSimulado implements AgendamentoRepositorio {
  const AgendamentoSimulado();

  @override
  DateTime hoje() => DadosSimulados.hoje();

  @override
  Future<List<Quadra>> buscarQuadrasAtivas() =>
      DadosSimulados.buscarQuadrasAtivas();

  @override
  Future<Quadra?> buscarQuadra(String id) async {
    final quadra = DadosSimulados.quadraPorId(id);
    return quadra != null && quadra.ativa ? quadra : null;
  }

  @override
  Future<List<int>> buscarHorariosLivres(Quadra quadra, DateTime data) =>
      DadosSimulados.buscarHorariosLivres(quadra, data);

  @override
  Future<DateTime> primeiroDiaComHorarios(
    Quadra quadra,
    DateTime desde,
  ) async => DadosSimulados.primeiroDiaComHorarios(quadra, desde);

  @override
  Future<Reserva> agendar({
    required HorarioEscolhido horario,
    required String nome,
    required String telefone,
  }) =>
      DadosSimulados.agendar(horario: horario, nome: nome, telefone: telefone);

  @override
  Future<Reserva?> consultarReserva({
    required String telefone,
    required String codigo,
  }) async =>
      DadosSimulados.consultarReserva(telefone: telefone, codigo: codigo);
}

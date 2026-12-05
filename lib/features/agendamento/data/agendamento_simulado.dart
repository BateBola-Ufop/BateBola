import '../../quadras/domain/quadra.dart';
import '../domain/convite.dart';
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
  Future<List<Quadra>> buscarQuadrasAtivas({DateTime? data}) =>
      DadosSimulados.buscarQuadrasAtivas(data: data);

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
  Future<List<Reserva>> consultarReservas({required String telefone}) async =>
      DadosSimulados.consultarReservas(telefone: telefone);

  @override
  Future<Convite?> verConvite(String codigo) async =>
      DadosSimulados.verConvite(codigo);

  @override
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  }) => DadosSimulados.entrarNoConvite(
    codigo: codigo,
    nome: nome,
    telefone: telefone,
  );

  @override
  Future<Map<String, List<String>>> convidadosDoTelefone(
    String telefone,
  ) async => DadosSimulados.convidadosDoTelefone(telefone);

  @override
  Future<List<Reserva>> reservasComoConvidado(String telefone) async =>
      DadosSimulados.reservasComoConvidado(telefone);
}

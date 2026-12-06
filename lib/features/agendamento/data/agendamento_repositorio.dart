import '../../../core/supabase/supabase_config.dart';
import '../../quadras/domain/quadra.dart';
import '../domain/convite.dart';
import '../domain/reserva.dart';
import 'agendamento_simulado.dart';
import 'agendamento_supabase.dart';

/// Acesso aos dados das telas do cliente (T58): quadras, horários livres e
/// reserva. As telas usam só esta interface, sem saber de onde vêm os dados.
abstract class AgendamentoRepositorio {
  /// Repositório usado pelas telas: o Supabase quando as chaves foram
  /// informadas no build, senão os dados simulados. Os testes podem trocar.
  static AgendamentoRepositorio atual = supabaseConfigurado
      ? AgendamentoSupabase()
      : const AgendamentoSimulado();

  /// Quantos dias à frente é possível agendar (P11).
  static const horizonteDias = 30;

  /// Data de hoje no horário de Brasília.
  DateTime hoje();

  /// Quadras ativas, em ordem de nome.
  /// Quando [data] é informada, inclui só quadras com horários livres nesse dia.
  Future<List<Quadra>> buscarQuadrasAtivas({DateTime? data});

  /// A quadra, se existir e estiver ativa; senão `null`.
  Future<Quadra?> buscarQuadra(String id);

  /// Horas livres (início de cada horário de 1 hora) da quadra na data.
  Future<List<int>> buscarHorariosLivres(Quadra quadra, DateTime data);

  /// Primeiro dia, a partir de [desde], em que a quadra tem horário livre.
  Future<DateTime> primeiroDiaComHorarios(Quadra quadra, DateTime desde);

  /// Cria a reserva ou lança `AgendamentoException` com a regra violada.
  Future<Reserva> agendar({
    required HorarioEscolhido horario,
    required String nome,
    required String telefone,
  });

  /// Reservas do telefone de hoje em diante, em ordem de data e hora
  /// (Minhas reservas, mudança #121).
  Future<List<Reserva>> consultarReservas({required String telefone});

  /// Convite da reserva com o [codigo], ou `null` se não existir.
  Future<Convite?> verConvite(String codigo);

  /// Confirma presença no convite ou lança `AgendamentoException`
  /// (convite inválido, encerrado, lotado, telefone já confirmado).
  Future<void> entrarNoConvite({
    required String codigo,
    required String nome,
    required String telefone,
  });

  /// Nome completo de quem confirmou presença em cada reserva do telefone,
  /// de hoje em diante (Minhas reservas). A chave é o id da reserva.
  Future<Map<String, List<String>>> convidadosDoTelefone(String telefone);

  /// Jogos de hoje em diante em que o telefone confirmou presença como
  /// convidado (Minhas reservas). Em cada [Reserva], `nomeCliente` é só o
  /// primeiro nome de quem reservou e `codigo` abre o convite.
  Future<List<Reserva>> reservasComoConvidado(String telefone);
}

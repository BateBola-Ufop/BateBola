import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';
import '../../agendamento/data/agendamento_supabase.dart';
import '../../agendamento/data/dados_simulados.dart';
import '../../agendamento/domain/reserva.dart';
import '../../quadras/domain/quadra.dart';

/// Consulta das reservas pelo proprietário logado (T31, T32).
abstract class AgendamentosProprietario {
  /// O Supabase quando as chaves foram informadas no build, senão os dados
  /// simulados. Os testes podem trocar.
  static AgendamentosProprietario atual = supabaseConfigurado
      ? AgendamentosSupabase()
      : const AgendamentosSimulados();

  /// Todas as quadras não removidas, ativas ou não (para o filtro).
  Future<List<Quadra>> buscarQuadras();

  /// Reservas de [de] até [ate] (inclusive), só da quadra [quadraId] quando
  /// informada. Ordem: data, depois horário, depois nome da quadra.
  Future<List<Reserva>> buscarReservas({
    required DateTime de,
    required DateTime ate,
    String? quadraId,
  });

  /// Uma reserva pelo id, ou `null` se não existir (detalhes do
  /// agendamento).
  Future<Reserva?> buscarReserva(String id);
}

/// Ordena por data, horário e nome da quadra.
int compararReservas(Reserva a, Reserva b) {
  final data = a.horario.data.compareTo(b.horario.data);
  if (data != 0) return data;
  final hora = a.horario.hora.compareTo(b.horario.hora);
  if (hora != 0) return hora;
  return a.horario.quadra.nome.compareTo(b.horario.quadra.nome);
}

class AgendamentosSimulados implements AgendamentosProprietario {
  const AgendamentosSimulados();

  @override
  Future<List<Quadra>> buscarQuadras() async =>
      [...DadosSimulados.todasQuadras()]
        ..sort((a, b) => a.nome.compareTo(b.nome));

  @override
  Future<List<Reserva>> buscarReservas({
    required DateTime de,
    required DateTime ate,
    String? quadraId,
  }) async {
    final inicio = DateTime(de.year, de.month, de.day);
    final fim = DateTime(ate.year, ate.month, ate.day);
    return [
      for (final reserva in DadosSimulados.todasAsReservas())
        if (!reserva.horario.data.isBefore(inicio) &&
            !reserva.horario.data.isAfter(fim) &&
            (quadraId == null || reserva.horario.quadra.id == quadraId))
          reserva,
    ]..sort(compararReservas);
  }

  @override
  Future<Reserva?> buscarReserva(String id) async {
    for (final reserva in DadosSimulados.todasAsReservas()) {
      if (reserva.id == id) return reserva;
    }
    return null;
  }
}

/// Lê `agendamentos` com a policy do proprietário (só quem está em
/// `proprietarios` vê nome e telefone dos clientes).
class AgendamentosSupabase implements AgendamentosProprietario {
  AgendamentosSupabase([SupabaseClient? cliente]) : _cliente = cliente;

  final SupabaseClient? _cliente;

  SupabaseClient get _db => _cliente ?? Supabase.instance.client;

  @override
  Future<List<Quadra>> buscarQuadras() async {
    final linhas = await _db
        .from('quadras')
        .select('id, nome, descricao, ativa')
        .isFilter('excluida_em', null)
        .order('nome', ascending: true);
    return [for (final linha in linhas) quadraDaLinha(linha)];
  }

  @override
  Future<List<Reserva>> buscarReservas({
    required DateTime de,
    required DateTime ate,
    String? quadraId,
  }) async {
    var consulta = _db
        .from('agendamentos')
        .select(_colunas)
        .gte('data', dataDoBanco(de))
        .lte('data', dataDoBanco(ate));
    if (quadraId != null) consulta = consulta.eq('quadra_id', quadraId);

    final linhas = await consulta;
    return [for (final linha in linhas) reservaDaLinha(linha)]
      ..sort(compararReservas);
  }

  @override
  Future<Reserva?> buscarReserva(String id) async {
    final linha = await _db
        .from('agendamentos')
        .select(_colunas)
        .eq('id', id)
        .maybeSingle();
    return linha == null ? null : reservaDaLinha(linha);
  }

  static const _colunas =
      'id, data, hora_inicio, nome_cliente, telefone_cliente, '
      'quadras(id, nome, descricao, ativa)';
}

/// Converte uma linha de `agendamentos` com a quadra embutida.
Reserva reservaDaLinha(Map<String, dynamic> linha) {
  final data = DateTime.parse(linha['data'] as String);
  return Reserva(
    id: linha['id'] as String,
    horario: HorarioEscolhido(
      quadra: quadraDaLinha(linha['quadras'] as Map<String, dynamic>),
      data: DateTime(data.year, data.month, data.day),
      hora: (linha['hora_inicio'] as num).toInt(),
    ),
    nomeCliente: linha['nome_cliente'] as String,
    telefone: linha['telefone_cliente'] as String,
  );
}

import 'package:batebola/core/supabase/supabase_config.dart';
import 'package:batebola/features/agendamento/data/agendamento_repositorio.dart';
import 'package:batebola/features/agendamento/data/agendamento_simulado.dart';
import 'package:batebola/features/agendamento/data/agendamento_supabase.dart';
import 'package:batebola/features/agendamento/domain/agendamento_erro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('sem as chaves no build, as telas usam os dados simulados', () {
    expect(supabaseConfigurado, isFalse);
    expect(AgendamentoRepositorio.atual, isA<AgendamentoSimulado>());
  });

  test('a data vai para o banco no formato do Postgres', () {
    expect(dataDoBanco(DateTime(2026, 12, 5)), '2026-12-05');
  });

  test('o telefone vai só com dígitos e sem o código do país', () {
    expect(somenteDigitos('(31) 99999-0000'), '31999990000');
    expect(somenteDigitos('+55 31 99999-0000'), '31999990000');
  });

  test('a linha da tabela quadras vira uma Quadra', () {
    final quadra = quadraDaLinha({
      'id': 'a1',
      'nome': 'Quadra 1',
      'descricao': null,
      'ativa': true,
    });

    expect(quadra.id, 'a1');
    expect(quadra.nome, 'Quadra 1');
    expect(quadra.descricao, '');
    expect(quadra.ativa, isTrue);
  });

  test('o código em details vira a regra violada', () {
    final erro = erroDoBanco(
      const PostgrestException(
        message: 'O limite é de 2 horários por dia para o mesmo telefone.',
        code: 'P0001',
        details: 'LIMITE_DIARIO',
      ),
    );

    expect(erro, isA<AgendamentoException>());
    final regra = erro as AgendamentoException;
    expect(regra.codigo, CodigoErroAgendamento.limiteDiario);
    expect(regra.mensagem, contains('2 horários'));
  });

  test('erro sem código conhecido continua como erro do banco', () {
    final erro = erroDoBanco(
      const PostgrestException(message: 'falha', code: '500'),
    );

    expect(erro, isA<PostgrestException>());
  });
}

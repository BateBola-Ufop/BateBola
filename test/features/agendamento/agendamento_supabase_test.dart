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

  test('foto_url da linha vira a foto da quadra', () {
    final quadra = quadraDaLinha({
      'id': 'a1',
      'nome': 'Quadra 1',
      'ativa': true,
      'foto_url': 'https://exemplo.test/quadras/a1/1.jpg',
    });

    expect(quadra.fotoUrl, 'https://exemplo.test/quadras/a1/1.jpg');
  });

  test(
    'sem as colunas opcionais no banco, repete a consulta sem elas',
    () async {
      final pedidas = <String>[];
      final resultado = await comColunasOpcionais((foto) async {
        pedidas.add(foto);
        if (foto.isNotEmpty) {
          throw const PostgrestException(
            message: 'column quadras.foto_url does not exist',
            code: '42703',
          );
        }
        return 'ok';
      });

      expect(resultado, 'ok');
      expect(pedidas, [
        ', foto_url, rua, numero, complemento, bairro, cidade, uf, cep',
        ', foto_url, cidade, uf',
        ', foto_url',
        '',
      ]);
    },
  );

  test('outros erros do banco não são escondidos', () {
    expect(
      comColunasOpcionais<String>(
        (_) async =>
            throw const PostgrestException(message: 'falha', code: '500'),
      ),
      throwsA(isA<PostgrestException>()),
    );
  });
}

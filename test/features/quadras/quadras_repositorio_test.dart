import 'package:batebola/features/quadras/data/quadras_repositorio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem as chaves no build, o painel usa os dados simulados', () {
    expect(QuadrasRepositorio.atual, isA<QuadrasSimuladas>());
  });

  test('a linha do banco vira uma quadra com as janelas por dia', () {
    final quadra = quadraComJanelas({
      'id': 'q1',
      'nome': 'Quadra 1',
      'descricao': 'Saibro, coberta',
      'ativa': false,
      'disponibilidades': [
        {'dia_semana': 6, 'hora_inicio': 8, 'hora_fim': 12},
        {'dia_semana': 1, 'hora_inicio': 8, 'hora_fim': 18},
      ],
    });

    expect(quadra.nome, 'Quadra 1');
    expect(quadra.ativa, isFalse);
    expect([for (final j in quadra.janelas) j.diaSemana], [1, 6]);
    expect(quadra.janelas.last.horaFim, 12);
  });

  test('a linha do banco carrega todos os campos opcionais do endereço', () {
    final quadra = quadraComJanelas({
      'id': 'q2',
      'nome': 'Quadra 2',
      'descricao': '',
      'rua': 'Rua das Flores',
      'numero': '123',
      'complemento': 'Fundos',
      'bairro': 'Centro',
      'cidade': 'Mariana',
      'uf': 'MG',
      'cep': '35400000',
      'disponibilidades': <dynamic>[],
    });

    expect(
      (
        quadra.rua,
        quadra.numero,
        quadra.complemento,
        quadra.bairro,
        quadra.cidade,
        quadra.uf,
        quadra.cep,
      ),
      (
        'Rua das Flores',
        '123',
        'Fundos',
        'Centro',
        'Mariana',
        'MG',
        '35400000',
      ),
    );
  });

  test('quadra sem horários cadastrados fica sem janelas', () {
    final quadra = quadraComJanelas({
      'id': 'q9',
      'nome': 'Quadra 9',
      'descricao': null,
      'ativa': true,
      'disponibilidades': <dynamic>[],
    });

    expect(quadra.janelas, isEmpty);
    expect(quadra.descricao, '');
  });
}

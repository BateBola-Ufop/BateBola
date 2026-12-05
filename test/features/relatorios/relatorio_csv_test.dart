import 'dart:convert';

import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:batebola/features/relatorios/domain/relatorio_csv.dart';
import 'package:flutter_test/flutter_test.dart';

Reserva _reserva({
  String quadra = 'Quadra 1',
  String nome = 'Ana Lúcia',
  int hora = 9,
}) => Reserva(
  id: '1',
  horario: HorarioEscolhido(
    quadra: Quadra(id: 'q1', nome: quadra, descricao: ''),
    data: DateTime(2026, 12, 7),
    hora: hora,
  ),
  nomeCliente: nome,
  telefone: '31999990003',
);

void main() {
  group('T33: CSV do relatório', () {
    test('tem cabeçalho e uma linha por locação, separados por ;', () {
      final csv = relatorioCsv([_reserva(), _reserva(hora: 10)]);

      expect(csv.split('\r\n'), [
        'Quadra;Data;Horário;Cliente;Telefone',
        'Quadra 1;07/12/2026;09:00 às 10:00;Ana Lúcia;(31) 99999-0003',
        'Quadra 1;07/12/2026;10:00 às 11:00;Ana Lúcia;(31) 99999-0003',
      ]);
    });

    test('sem locações, sai só o cabeçalho', () {
      expect(relatorioCsv([]), 'Quadra;Data;Horário;Cliente;Telefone');
    });

    test('põe entre aspas o campo com ; ou aspas', () {
      final csv = relatorioCsv([_reserva(quadra: 'Quadra "A"; coberta')]);

      expect(csv.split('\r\n')[1], startsWith('"Quadra ""A""; coberta";'));
    });

    test('os bytes começam com o BOM, para o Excel ler os acentos', () {
      final bytes = relatorioCsvBytes([_reserva()]);

      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(bytes.skip(3).toList()), contains('Horário'));
    });

    test('nome do arquivo traz o período', () {
      expect(
        nomeArquivoRelatorio(DateTime(2026, 12, 1), DateTime(2026, 12, 31)),
        'locacoes_2026-12-01_a_2026-12-31.csv',
      );
    });
  });
}

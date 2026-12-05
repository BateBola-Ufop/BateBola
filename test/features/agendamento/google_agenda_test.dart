import 'package:batebola/features/agendamento/domain/google_agenda.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:batebola/features/quadras/domain/quadra.dart';
import 'package:flutter_test/flutter_test.dart';

Reserva _reserva({int hora = 9}) => Reserva(
  id: '1',
  horario: HorarioEscolhido(
    quadra: const Quadra(id: 'q1', nome: 'Quadra 1', descricao: ''),
    data: DateTime(2026, 12, 7),
    hora: hora,
  ),
  nomeCliente: 'Ana Lúcia',
  telefone: '31999990003',
);

void main() {
  group('Google Agenda', () {
    test('preenche o evento com quadra, horário e fuso de Brasília', () {
      final link = linkGoogleAgenda(_reserva());

      expect(link.host, 'calendar.google.com');
      expect(link.path, '/calendar/render');
      expect(link.queryParameters['action'], 'TEMPLATE');
      expect(link.queryParameters['text'], 'Tênis – Quadra 1');
      expect(link.queryParameters['dates'], '20261207T090000/20261207T100000');
      expect(link.queryParameters['ctz'], 'America/Sao_Paulo');
      expect(link.queryParameters['details'], contains('Ana Lúcia'));
    });

    test('o horário das 23h termina à meia-noite do dia seguinte', () {
      final link = linkGoogleAgenda(_reserva(hora: 23));

      expect(link.queryParameters['dates'], '20261207T230000/20261208T000000');
    });
  });
}

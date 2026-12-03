import 'package:batebola/features/agendamento/data/dados_simulados.dart';
import 'package:batebola/features/agendamento/domain/agendamento_erro.dart';
import 'package:batebola/features/agendamento/domain/reserva.dart';
import 'package:flutter_test/flutter_test.dart';

// Hoje é terça-feira, 1/12/2026, 9h.
final _agora = DateTime(2026, 12, 1, 9);
final _quarta = DateTime(2026, 12, 2);
final _quinta = DateTime(2026, 12, 3);
final _sabado = DateTime(2026, 12, 5);
final _domingo = DateTime(2026, 12, 6);

Future<Reserva> _agendar({
  required DateTime data,
  required int hora,
  String quadraId = '1',
  String nome = 'Carlos Eduardo Dias',
  String telefone = '31999990000',
}) {
  return DadosSimulados.agendar(
    horario: HorarioEscolhido(
      quadra: DadosSimulados.quadraPorId(quadraId)!,
      data: data,
      hora: hora,
    ),
    nome: nome,
    telefone: telefone,
  );
}

Matcher _erroComCodigo(CodigoErroAgendamento codigo) => throwsA(
  isA<AgendamentoException>().having((e) => e.codigo, 'codigo', codigo),
);

void main() {
  setUp(() {
    DadosSimulados.reiniciar();
    DadosSimulados.agora = () => _agora;
    DadosSimulados.atraso = Duration.zero;
  });

  tearDown(DadosSimulados.reiniciar);

  group('horários livres', () {
    test('sábado da Quadra 1 libera 8h às 12h, com a 9h ocupada', () {
      final quadra = DadosSimulados.quadraPorId('1')!;

      expect(DadosSimulados.horariosLivres(quadra, _sabado), [8, 10, 11]);
    });

    test('domingo fechado e Quadra 3 fecha aos sábados', () {
      final quadra1 = DadosSimulados.quadraPorId('1')!;
      final quadra3 = DadosSimulados.quadraPorId('3')!;

      expect(DadosSimulados.horariosLivres(quadra1, _domingo), isEmpty);
      expect(DadosSimulados.horariosLivres(quadra3, _sabado), isEmpty);
    });

    test('hoje não mostra horários que já passaram', () {
      final quadra = DadosSimulados.quadraPorId('1')!;
      final livres = DadosSimulados.horariosLivres(quadra, _agora);

      expect(livres, isNotEmpty);
      expect(livres, everyElement(greaterThan(9)));
    });

    test('quadra desativada não tem horários', () {
      final quadra = DadosSimulados.quadraPorId('4')!;

      expect(DadosSimulados.horariosLivres(quadra, _quarta), isEmpty);
    });
  });

  group('agendar', () {
    test('aceita uma reserva válida e a tira dos horários livres', () async {
      final reserva = await _agendar(data: _quarta, hora: 10);

      expect(reserva.id, isNotEmpty);
      expect(reserva.telefone, '31999990000');

      final quadra = DadosSimulados.quadraPorId('1')!;
      expect(
        DadosSimulados.horariosLivres(quadra, _quarta),
        isNot(contains(10)),
      );
    });

    test(
      'LIMITE_DIARIO: o terceiro horário do mesmo telefone no dia',
      () async {
        await _agendar(data: _quarta, hora: 10, telefone: '(31) 99999-0000');
        // O mesmo número com +55 conta como o mesmo telefone.
        await _agendar(data: _quarta, hora: 11, telefone: '+55 31 99999-0000');

        await expectLater(
          _agendar(data: _quarta, hora: 13),
          _erroComCodigo(CodigoErroAgendamento.limiteDiario),
        );
        // Em outro dia, o mesmo telefone pode agendar.
        expect((await _agendar(data: _quinta, hora: 10)).id, isNotEmpty);
      },
    );

    test('HORARIO_OCUPADO: outro telefone no mesmo horário', () async {
      await _agendar(data: _quarta, hora: 10);

      await expectLater(
        _agendar(data: _quarta, hora: 10, telefone: '31999990001'),
        _erroComCodigo(CodigoErroAgendamento.horarioOcupado),
      );
    });

    test('HORARIO_PASSADO: horário de hoje que já passou', () async {
      await expectLater(
        _agendar(data: _agora, hora: 8),
        _erroComCodigo(CodigoErroAgendamento.horarioPassado),
      );
    });

    test('HORIZONTE_EXCEDIDO: mais de 30 dias à frente', () async {
      await expectLater(
        _agendar(data: DateTime(2027, 1, 1), hora: 10),
        _erroComCodigo(CodigoErroAgendamento.horizonteExcedido),
      );
    });

    test('FORA_DA_DISPONIBILIDADE: domingo', () async {
      await expectLater(
        _agendar(data: _domingo, hora: 10),
        _erroComCodigo(CodigoErroAgendamento.foraDaDisponibilidade),
      );
    });

    test('QUADRA_INDISPONIVEL: quadra desativada', () async {
      await expectLater(
        _agendar(data: _quarta, hora: 10, quadraId: '4'),
        _erroComCodigo(CodigoErroAgendamento.quadraIndisponivel),
      );
    });

    test('DADOS_OBRIGATORIOS: nome sem sobrenome ou telefone curto', () async {
      await expectLater(
        _agendar(data: _quarta, hora: 10, nome: 'Maria'),
        _erroComCodigo(CodigoErroAgendamento.dadosObrigatorios),
      );
      await expectLater(
        _agendar(data: _quarta, hora: 10, telefone: '3199'),
        _erroComCodigo(CodigoErroAgendamento.dadosObrigatorios),
      );
    });
  });

  test('doBanco converte o código que vem em `details`', () {
    expect(
      CodigoErroAgendamento.doBanco('LIMITE_DIARIO'),
      CodigoErroAgendamento.limiteDiario,
    );
    expect(CodigoErroAgendamento.doBanco('OUTRO'), isNull);
  });
}

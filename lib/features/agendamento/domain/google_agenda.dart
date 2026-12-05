import 'reserva.dart';

/// Link que abre o Google Agenda com o evento da reserva já preenchido
/// (tela de reserva confirmada do Figma).
///
/// As horas vão sem fuso e com `ctz=America/Sao_Paulo`: o Google entende
/// que 09:00 é 09:00 em Brasília, onde quer que a pessoa esteja.
Uri linkGoogleAgenda(Reserva reserva) {
  final horario = reserva.horario;
  final inicio = _dataHora(horario.data, horario.hora);
  final fim = _dataHora(horario.data, horario.hora + 1);
  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': 'Tênis – ${horario.quadra.nome}',
    'dates': '$inicio/$fim',
    'ctz': 'America/Sao_Paulo',
    'details':
        'Reserva feita no BateBola em nome de ${reserva.nomeCliente}. '
        'Horário: ${horario.rotulo}.'
        '${reserva.codigo.isEmpty ? '' : ' Código da reserva: ${reserva.codigo} '
                  '(consulte em Minhas reservas com seu telefone).'}',
  });
}

/// Por exemplo `20261207T090000`. A hora 24 vira 00:00 do dia seguinte.
String _dataHora(DateTime data, int hora) {
  final momento = DateTime(data.year, data.month, data.day, hora);
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${momento.year}${dois(momento.month)}${dois(momento.day)}'
      'T${dois(momento.hour)}0000';
}

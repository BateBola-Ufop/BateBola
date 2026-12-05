/// Textos de datas das telas do cliente, em português, sem depender da
/// inicialização do `intl` (funcionam iguais no app e nos testes).
class Datas {
  Datas._();

  static const _diasCurtos = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
  static const _dias = [
    'Domingo',
    'Segunda-feira',
    'Terça-feira',
    'Quarta-feira',
    'Quinta-feira',
    'Sexta-feira',
    'Sábado',
  ];
  static const _meses = [
    'janeiro',
    'fevereiro',
    'março',
    'abril',
    'maio',
    'junho',
    'julho',
    'agosto',
    'setembro',
    'outubro',
    'novembro',
    'dezembro',
  ];

  /// Por exemplo "Sáb".
  static String diaSemanaCurto(DateTime dia) => _diasCurtos[dia.weekday % 7];

  /// Por exemplo "Dezembro de 2026".
  static String mesAno(DateTime dia) {
    final mes = _meses[dia.month - 1];
    return '${mes[0].toUpperCase()}${mes.substring(1)} de ${dia.year}';
  }

  /// Por exemplo "Sábado, 5 de dezembro".
  static String diaPorExtenso(DateTime dia) =>
      '${_dias[dia.weekday % 7]}, ${dia.day} de ${_meses[dia.month - 1]}';

  /// Por exemplo "12h–13h".
  static String faixaHoras(int hora) => '${hora}h–${hora + 1}h';

  /// Por exemplo "2026-12-05".
  static String iso(DateTime dia) {
    final mes = dia.month.toString().padLeft(2, '0');
    final d = dia.day.toString().padLeft(2, '0');
    return '${dia.year}-$mes-$d';
  }
}

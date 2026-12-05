/// Textos de datas das telas do cliente e do proprietário, em português, sem depender da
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

  /// Por exemplo "Sábado, 5 de dezembro de 2026".
  static String diaPorExtensoComAno(DateTime dia) =>
      '${diaPorExtenso(dia)} de ${dia.year}';

  /// Por exemplo "5 de dezembro de 2026".
  static String dataPorExtenso(DateTime dia) =>
      '${dia.day} de ${_meses[dia.month - 1]} de ${dia.year}';

  /// Por exemplo "09h–10h" (tabelas do proprietário).
  static String faixaHorasTabela(int hora) => '${_hh(hora)}h–${_hh(hora + 1)}h';

  /// Por exemplo "09h às 10h · 1 hora".
  static String faixaHorasDetalhe(int hora) =>
      '${_hh(hora)}h às ${_hh(hora + 1)}h · 1 hora';

  /// Período por extenso: "De 1 a 30 de novembro de 2026",
  /// "De 20 de novembro a 5 de dezembro de 2026" ou, em anos diferentes,
  /// "De 20 de dezembro de 2026 a 5 de janeiro de 2027".
  static String periodo(DateTime de, DateTime ate) {
    if (de.year != ate.year) {
      return 'De ${dataPorExtenso(de)} a ${dataPorExtenso(ate)}';
    }
    if (de.month != ate.month) {
      return 'De ${de.day} de ${_meses[de.month - 1]} a ${dataPorExtenso(ate)}';
    }
    if (de.day == ate.day) return 'Em ${dataPorExtenso(de)}';
    return 'De ${de.day} a ${dataPorExtenso(ate)}';
  }

  /// Nome curto do mês com inicial maiúscula, por exemplo "Jan" (mês 1).
  static String mesCurto(int mes) {
    final nome = _meses[mes - 1].substring(0, 3);
    return '${nome[0].toUpperCase()}${nome.substring(1)}';
  }

  static String _hh(int hora) => hora.toString().padLeft(2, '0');

  /// Por exemplo "2026-12-05".
  static String iso(DateTime dia) {
    final mes = dia.month.toString().padLeft(2, '0');
    final d = dia.day.toString().padLeft(2, '0');
    return '${dia.year}-$mes-$d';
  }
}

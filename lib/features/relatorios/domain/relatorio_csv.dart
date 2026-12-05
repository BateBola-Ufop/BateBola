import 'dart:convert';
import 'dart:typed_data';

import '../../../core/utils/formatters.dart';
import '../../agendamento/domain/reserva.dart';

/// Gera o CSV do relatório de locações (T33, RF11).
///
/// Feito para abrir direto no Excel em português: separador `;`,
/// quebra de linha `\r\n` e UTF-8 com BOM, para os acentos saírem certos.
String relatorioCsv(List<Reserva> reservas) {
  final linhas = <List<String>>[
    ['Quadra', 'Data', 'Horário', 'Cliente', 'Telefone'],
    for (final reserva in reservas)
      [
        reserva.horario.quadra.nome,
        Formatters.date(reserva.horario.data),
        reserva.horario.rotulo,
        reserva.nomeCliente,
        Formatters.phone(reserva.telefone),
      ],
  ];
  return linhas.map((linha) => linha.map(_campo).join(';')).join('\r\n');
}

/// O CSV em bytes, com o BOM do UTF-8 na frente.
Uint8List relatorioCsvBytes(List<Reserva> reservas) => Uint8List.fromList([
  0xEF,
  0xBB,
  0xBF,
  ...utf8.encode(relatorioCsv(reservas)),
]);

/// Nome do arquivo, por exemplo `locacoes_2026-12-01_a_2026-12-31.csv`.
String nomeArquivoRelatorio(DateTime de, DateTime ate) =>
    'locacoes_${_iso(de)}_a_${_iso(ate)}.csv';

String _iso(DateTime data) =>
    '${data.year}-${data.month.toString().padLeft(2, '0')}-'
    '${data.day.toString().padLeft(2, '0')}';

/// Põe o campo entre aspas quando ele tem `;`, aspas ou quebra de linha.
String _campo(String valor) {
  if (!valor.contains(RegExp('[;"\r\n]'))) return valor;
  return '"${valor.replaceAll('"', '""')}"';
}

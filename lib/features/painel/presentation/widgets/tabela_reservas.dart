import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';
import '../../../agendamento/domain/reserva.dart';

/// Tabela de reservas do proprietário: quadra, data, horário, nome e
/// telefone. Rola na horizontal em telas estreitas.
class TabelaReservas extends StatelessWidget {
  const TabelaReservas({
    super.key,
    required this.reservas,
    this.mostrarData = true,
  });

  final List<Reserva> reservas;

  /// A lista de um único dia (T31) não precisa repetir a data.
  final bool mostrarData;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingTextStyle: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700),
        columns: [
          const DataColumn(label: Text('Quadra')),
          if (mostrarData) const DataColumn(label: Text('Data')),
          const DataColumn(label: Text('Horário')),
          const DataColumn(label: Text('Nome')),
          const DataColumn(label: Text('Telefone')),
        ],
        rows: [
          for (final reserva in reservas)
            DataRow(
              key: ValueKey('reserva-${reserva.id}'),
              cells: [
                DataCell(Text(reserva.horario.quadra.nome)),
                if (mostrarData)
                  DataCell(Text(Formatters.date(reserva.horario.data))),
                DataCell(Text(reserva.horario.rotulo)),
                DataCell(Text(reserva.nomeCliente)),
                DataCell(Text(Formatters.phone(reserva.telefone))),
              ],
            ),
        ],
      ),
    );
  }
}

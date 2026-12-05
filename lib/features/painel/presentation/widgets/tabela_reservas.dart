import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../agendamento/domain/reserva.dart';

/// Tabela de reservas do proprietário (Figma P12 e P14): data, horário,
/// quadra, cliente, telefone e "Ver detalhes", num cartão com borda. Rola na
/// horizontal em telas estreitas.
class TabelaReservas extends StatelessWidget {
  const TabelaReservas({super.key, required this.reservas, this.onAbrir});

  final List<Reserva> reservas;

  /// Quando informado, cada linha ganha o botão "Ver detalhes".
  final void Function(Reserva reserva)? onAbrir;

  static const _larguraMinima = 820.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cabecalho = text.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.textStrong,
    );
    final celula = text.bodyMedium;
    final onAbrir = this.onAbrir;

    Widget emCelula(Widget filho) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: filho,
    );

    return CartaoContorno(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largura = constraints.maxWidth < _larguraMinima
              ? _larguraMinima
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: largura,
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: const {
                  0: FlexColumnWidth(1.2),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(1.6),
                  3: FlexColumnWidth(2.2),
                  4: FlexColumnWidth(1.8),
                  5: FlexColumnWidth(1.2),
                },
                children: [
                  TableRow(
                    children: [
                      for (final titulo in const [
                        'Data',
                        'Horário',
                        'Quadra',
                        'Cliente',
                        'Telefone',
                        'Ações',
                      ])
                        emCelula(Text(titulo, style: cabecalho)),
                    ],
                  ),
                  for (final reserva in reservas)
                    TableRow(
                      key: ValueKey('reserva-${reserva.id}'),
                      decoration: const BoxDecoration(
                        border: Border(
                          top: BorderSide(color: AppColors.surface),
                        ),
                      ),
                      children: [
                        emCelula(
                          Text(
                            Formatters.date(reserva.horario.data),
                            style: celula,
                          ),
                        ),
                        emCelula(
                          Text(
                            Datas.faixaHorasTabela(reserva.horario.hora),
                            style: celula?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        emCelula(
                          Text(reserva.horario.quadra.nome, style: celula),
                        ),
                        emCelula(Text(reserva.nomeCliente, style: celula)),
                        emCelula(
                          Text(
                            Formatters.phone(reserva.telefone),
                            style: celula,
                          ),
                        ),
                        if (onAbrir == null)
                          const SizedBox.shrink()
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              key: ValueKey('detalhes-${reserva.id}'),
                              onPressed: () => onAbrir(reserva),
                              child: const Text('Ver detalhes'),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

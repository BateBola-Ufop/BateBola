import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamentos_proprietario.dart';
import '../widgets/tabela_reservas.dart';

/// Agendamentos de um dia, com filtro por data e por quadra (T31, RF10).
class AgendamentosPage extends StatefulWidget {
  const AgendamentosPage({super.key, this.dataInicial});

  /// Data mostrada ao abrir. Padrão: hoje, no horário de Brasília.
  final DateTime? dataInicial;

  @override
  State<AgendamentosPage> createState() => _AgendamentosPageState();
}

class _AgendamentosPageState extends State<AgendamentosPage> {
  AgendamentosProprietario get _dados => AgendamentosProprietario.atual;

  late DateTime _data = widget.dataInicial ?? hojeEmBrasilia();
  String? _quadraId;
  late Future<List<Quadra>> _quadras;
  late Future<List<Reserva>> _reservas;

  @override
  void initState() {
    super.initState();
    _quadras = _dados.buscarQuadras();
    _carregar();
  }

  void _carregar() {
    _reservas = _dados.buscarReservas(
      de: _data,
      ate: _data,
      quadraId: _quadraId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hoje = hojeEmBrasilia();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Agendamentos',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Escolha a data e, se quiser, uma quadra.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 240,
                child: AppDateField(
                  value: _data,
                  isRequired: false,
                  firstDate: DateTime(hoje.year - 1, hoje.month, hoje.day),
                  lastDate: DateTime(hoje.year + 1, hoje.month, hoje.day),
                  onChanged: (data) => setState(() {
                    _data = data;
                    _carregar();
                  }),
                ),
              ),
              SizedBox(width: 260, child: _filtroQuadra()),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FutureBuilder<List<Reserva>>(
            future: _reservas,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando agendamentos...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar os agendamentos.',
                  onRetry: () => setState(_carregar),
                );
              }
              final reservas = snapshot.data ?? const <Reserva>[];
              if (reservas.isEmpty) {
                return Text(
                  'Nenhum agendamento nesta data.',
                  style: text.bodyLarge,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    reservas.length == 1
                        ? '1 agendamento'
                        : '${reservas.length} agendamentos',
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TabelaReservas(
                    reservas: reservas,
                    mostrarData: false,
                    onAbrir: (reserva) => context.push(
                      AppRoutes.detalhesDoAgendamento(reserva.id),
                      extra: reserva,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _filtroQuadra() {
    return FutureBuilder<List<Quadra>>(
      future: _quadras,
      builder: (context, snapshot) {
        final quadras = snapshot.data ?? const <Quadra>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quadra',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String?>(
              key: const Key('filtro-quadra'),
              initialValue: _quadraId,
              isExpanded: true,
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Todas as quadras'),
                ),
                for (final quadra in quadras)
                  DropdownMenuItem(value: quadra.id, child: Text(quadra.nome)),
              ],
              onChanged: (id) => setState(() {
                _quadraId = id;
                _carregar();
              }),
            ),
          ],
        );
      },
    );
  }
}

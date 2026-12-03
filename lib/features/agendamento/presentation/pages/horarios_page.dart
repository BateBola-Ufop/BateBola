import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/dados_simulados.dart';
import '../../domain/reserva.dart';

/// Horários livres de uma quadra em uma data.
class HorariosPage extends StatefulWidget {
  const HorariosPage({super.key, required this.quadraId, this.dataInicial});

  final String quadraId;

  /// Data mostrada ao abrir. Padrão: o primeiro dia com horários livres.
  final DateTime? dataInicial;

  @override
  State<HorariosPage> createState() => _HorariosPageState();
}

class _HorariosPageState extends State<HorariosPage> {
  late DateTime _data;
  Future<List<int>>? _horarios;

  @override
  void initState() {
    super.initState();
    final quadra = DadosSimulados.quadraPorId(widget.quadraId);
    final hoje = DadosSimulados.hoje();
    _data =
        widget.dataInicial ??
        (quadra == null
            ? hoje
            : DadosSimulados.primeiroDiaComHorarios(quadra, hoje));
    _carregar();
  }

  void _carregar() {
    final quadra = DadosSimulados.quadraPorId(widget.quadraId);
    if (quadra == null || !quadra.ativa) {
      _horarios = null;
      return;
    }
    // TODO(back-end): trocar pela função horarios_disponiveis (T57).
    _horarios = DadosSimulados.buscarHorariosLivres(quadra, _data);
  }

  @override
  Widget build(BuildContext context) {
    final quadra = DadosSimulados.quadraPorId(widget.quadraId);

    if (quadra == null || !quadra.ativa) {
      return EmptyView(
        message: 'Quadra não encontrada.',
        icon: Icons.search_off,
        action: AppSecondaryButton(
          label: 'Ver quadras',
          onPressed: () => context.go(AppRoutes.quadras),
        ),
      );
    }

    final text = Theme.of(context).textTheme;
    final hoje = DadosSimulados.hoje();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.quadras),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar às quadras'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            quadra.nome,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(quadra.descricao, style: text.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: 320,
            child: AppDateField(
              value: _data,
              isRequired: false,
              firstDate: hoje,
              lastDate: hoje.add(
                const Duration(days: DadosSimulados.horizonteDias),
              ),
              onChanged: (data) => setState(() {
                _data = data;
                _carregar();
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Horários livres',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cada horário dura 1 hora. Dá para agendar até '
            '${DadosSimulados.horizonteDias} dias à frente.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<List<int>>(
            future: _horarios,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando horários...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar os horários.',
                  onRetry: () => setState(_carregar),
                );
              }

              final horarios = snapshot.data ?? const <int>[];
              if (horarios.isEmpty) {
                return Text(
                  'Não há horários livres nesta data. Escolha outra data.',
                  style: text.bodyLarge,
                );
              }

              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final hora in horarios)
                    _HorarioButton(
                      hora: hora,
                      onPressed: () => context.go(
                        AppRoutes.reserva,
                        extra: HorarioEscolhido(
                          quadra: quadra,
                          data: _data,
                          hora: hora,
                        ),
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
}

class _HorarioButton extends StatelessWidget {
  const _HorarioButton({required this.hora, required this.onPressed});

  final int hora;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: ValueKey('hora-$hora'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
      child: Text(rotuloInicio(hora)),
    );
  }
}

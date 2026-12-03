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
  const HorariosPage({super.key, required this.quadraId});

  final String quadraId;

  @override
  State<HorariosPage> createState() => _HorariosPageState();
}

class _HorariosPageState extends State<HorariosPage> {
  late DateTime _data;

  @override
  void initState() {
    super.initState();
    final quadra = DadosSimulados.quadraPorId(widget.quadraId);
    final hoje = DadosSimulados.hoje();
    _data = quadra == null
        ? hoje
        : DadosSimulados.primeiroDiaComHorarios(quadra, hoje);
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
    // TODO(back-end): buscar os horários livres (função horarios_disponiveis).
    final horarios = DadosSimulados.horariosLivres(quadra, _data);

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
              onChanged: (data) => setState(() => _data = data),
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
          if (horarios.isEmpty)
            Text(
              'Sem horários livres nesta data. Escolha outra data.',
              style: text.bodyLarge,
            )
          else
            Wrap(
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

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/google_agenda.dart';
import '../../domain/reserva.dart';
import '../widgets/resumo_horario.dart';

/// Tela final: mostra os dados da reserva confirmada.
class ConfirmacaoPage extends StatelessWidget {
  const ConfirmacaoPage({super.key, required this.reserva});

  /// Reserva confirmada. É nula se a página for aberta direto pelo endereço.
  final Reserva? reserva;

  @override
  Widget build(BuildContext context) {
    final reserva = this.reserva;

    if (reserva == null) {
      return EmptyView(
        message: 'Nenhuma reserva para mostrar.',
        icon: Icons.event_busy,
        action: AppSecondaryButton(
          label: 'Ver quadras',
          onPressed: () => context.go(AppRoutes.quadras),
        ),
      );
    }

    final text = Theme.of(context).textTheme;

    return PageBody(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 32,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Reserva confirmada',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ResumoHorario(horario: reserva.horario),
            const SizedBox(height: AppSpacing.md),
            Text('Nome: ${reserva.nomeCliente}', style: text.bodyLarge),
            Text(
              'Telefone: ${Formatters.phone(reserva.telefone)}',
              style: text.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppSecondaryButton(
              key: const Key('google-agenda'),
              label: 'Adicionar ao Google Agenda',
              onPressed: () => launchUrl(
                linkGoogleAgenda(reserva),
                webOnlyWindowName: '_blank',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppPrimaryButton(
              label: 'Voltar às quadras',
              onPressed: () => context.go(AppRoutes.quadras),
            ),
          ],
        ),
      ),
    );
  }
}

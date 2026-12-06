import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_modal_sheet.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/google_agenda.dart';
import '../../domain/reserva.dart';
import '../widgets/caixa_destaque.dart';
import '../widgets/etapas_reserva.dart';

/// Texto do convite para quem vai jogar junto. Com o código da reserva, o
/// link leva ao convite, onde o amigo confirma presença.
String textoConvite(Reserva reserva) {
  final horario = reserva.horario;
  final inicio =
      'Bora jogar tênis? Reservei a ${horario.quadra.nome} no BateBola: '
      '${textoHorario(horario)}.';
  if (reserva.codigo.isEmpty) {
    return '$inicio ${AppRoutes.linkPublico(AppRoutes.quadras)}';
  }
  final link = AppRoutes.linkPublico(
    AppRoutes.conviteDaReserva(reserva.codigo),
  );
  return '$inicio Confirme sua presença: $link';
}

/// Etapa final do Figma ("10 · Reserva confirmada"), no painel ao lado da
/// lista de quadras.
class ConfirmacaoPage extends StatelessWidget {
  const ConfirmacaoPage({super.key, required this.reserva});

  /// Reserva confirmada. É nula se a página for aberta direto pelo endereço.
  final Reserva? reserva;

  Future<void> _convidar(BuildContext context, Reserva reserva) async {
    final convite = textoConvite(reserva);
    final copiar = await mostrarModalSheet(
      context,
      titulo: 'Convidar jogadores',
      subtitulo:
          'Copie o convite e envie para quem vai jogar com você. Quem '
          'confirmar aparece em Minhas reservas.',
      rotuloPrincipal: 'Copiar convite',
      conteudo: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: SelectableText(
          convite,
          key: const Key('texto-convite'),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
    if (!copiar) return;
    await Clipboard.setData(ClipboardData(text: convite));
    if (!context.mounted) return;
    mostrarToast(
      context,
      titulo: 'Convite copiado',
      mensagem: 'Cole o convite na conversa com quem vai jogar.',
    );
  }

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
    final horario = reserva.horario;
    final quadra = horario.quadra;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const EtapasReserva(
          etapas: [
            ('Quadra e horário', null),
            ('Responsável', null),
            ('Reserva confirmada', null),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            const Icon(Icons.check_circle, color: AppColors.success, size: 28),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Reserva confirmada!', style: text.headlineMedium),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(quadra.nome, style: text.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(textoHorario(horario), style: text.bodyMedium),
        if (quadra.descricao.isNotEmpty)
          Text(quadra.descricao, style: text.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        CaixaDestaque(
          titulo: 'Responsável',
          texto:
              '${reserva.nomeCliente} · ${Formatters.phone(reserva.telefone)}',
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Suas reservas ficam em Minhas reservas: basta informar o seu '
          'telefone. Compartilhe o convite com quem vai jogar.',
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              key: const Key('google-agenda'),
              style: estiloContornoCompacto,
              onPressed: () => launchUrl(
                linkGoogleAgenda(reserva),
                webOnlyWindowName: '_blank',
              ),
              child: const Text('Adicionar ao Google Agenda'),
            ),
            OutlinedButton(
              key: const Key('convidar'),
              style: estiloContornoCompacto,
              onPressed: () => _convidar(context, reserva),
              child: const Text('Convidar jogadores'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const Key('voltar-quadras'),
          onPressed: () => context.go(AppRoutes.quadras),
          child: const Text('Voltar às quadras'),
        ),
      ],
    );
  }
}

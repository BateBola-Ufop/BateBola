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
import '../../../agendamento/domain/reserva.dart';
import '../../data/agendamentos_proprietario.dart';

/// Detalhes de um agendamento: quadra, data, horário e contato do cliente
/// (tela "Detalhes do agendamento" do Figma).
class DetalhesAgendamentoPage extends StatefulWidget {
  const DetalhesAgendamentoPage({
    super.key,
    required this.reservaId,
    this.reserva,
  });

  final String reservaId;

  /// Reserva já carregada pela lista. Sem ela (link direto ou recarga da
  /// página), a tela busca pelo id.
  final Reserva? reserva;

  @override
  State<DetalhesAgendamentoPage> createState() =>
      _DetalhesAgendamentoPageState();
}

class _DetalhesAgendamentoPageState extends State<DetalhesAgendamentoPage> {
  late Future<Reserva?> _reserva = _carregar();

  Future<Reserva?> _carregar() async =>
      widget.reserva ??
      await AgendamentosProprietario.atual.buscarReserva(widget.reservaId);

  void _voltar() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.proprietarioAgendamentos);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Reserva?>(
      future: _reserva,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const PageBody(
            child: LoadingView(message: 'Carregando agendamento...'),
          );
        }
        if (snapshot.hasError) {
          return PageBody(
            child: ErrorView(
              message: 'Não foi possível carregar o agendamento.',
              onRetry: () => setState(() => _reserva = _carregar()),
            ),
          );
        }
        final reserva = snapshot.data;
        if (reserva == null) {
          return EmptyView(
            message: 'Agendamento não encontrado.',
            icon: Icons.search_off,
            action: AppSecondaryButton(
              label: 'Voltar aos agendamentos',
              onPressed: () => context.go(AppRoutes.proprietarioAgendamentos),
            ),
          );
        }
        return _detalhes(context, reserva);
      },
    );
  }

  Widget _detalhes(BuildContext context, Reserva reserva) {
    final text = Theme.of(context).textTheme;
    final horario = reserva.horario;

    return PageBody(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: _voltar,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Voltar'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Detalhes do agendamento',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Bloco(
              titulo: 'Reserva',
              linhas: [
                ('Quadra', horario.quadra.nome),
                ('Data', Formatters.dateLong(horario.data)),
                ('Horário', horario.rotulo),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _Bloco(
              titulo: 'Cliente',
              linhas: [
                ('Nome', reserva.nomeCliente),
                ('Telefone', Formatters.phone(reserva.telefone)),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: 260,
              child: AppSecondaryButton(
                key: const Key('whatsapp'),
                label: 'Conversar no WhatsApp',
                onPressed: () => launchUrl(
                  Uri.https('wa.me', '/55${reserva.telefone}'),
                  webOnlyWindowName: '_blank',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bloco extends StatelessWidget {
  const _Bloco({required this.titulo, required this.linhas});

  final String titulo;
  final List<(String, String)> linhas;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (rotulo, valor) in linhas)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$rotulo: ',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    TextSpan(text: valor),
                  ],
                ),
                style: text.bodyLarge,
              ),
            ),
        ],
      ),
    );
  }
}

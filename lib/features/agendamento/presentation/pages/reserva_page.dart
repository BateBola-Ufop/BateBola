import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/reserva.dart';
import '../widgets/resumo_horario.dart';

/// Formulário de reserva: o cliente informa nome completo e telefone.
class ReservaPage extends StatefulWidget {
  const ReservaPage({super.key, required this.horario});

  /// Horário escolhido. É nulo se a página for aberta direto pelo endereço.
  final HorarioEscolhido? horario;

  @override
  State<ReservaPage> createState() => _ReservaPageState();
}

class _ReservaPageState extends State<ReservaPage> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  void _confirmar(HorarioEscolhido horario) {
    if (!_formKey.currentState!.validate()) return;

    final reserva = Reserva(
      horario: horario,
      nomeCliente: _nome.text.trim(),
      telefone: Validators.onlyDigits(_telefone.text),
    );
    // TODO(back-end): registrar a reserva (função no banco, limite de 2
    // horários por dia por telefone).
    context.go(AppRoutes.confirmacao, extra: reserva);
  }

  @override
  Widget build(BuildContext context) {
    final horario = widget.horario;

    if (horario == null) {
      return EmptyView(
        message: 'Escolha um horário antes de reservar.',
        icon: Icons.event_busy,
        action: AppSecondaryButton(
          label: 'Ver quadras',
          onPressed: () => context.go(AppRoutes.quadras),
        ),
      );
    }

    final text = Theme.of(context).textTheme;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () =>
                context.go(AppRoutes.horariosDaQuadra(horario.quadra.id)),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar aos horários'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Confirme sua reserva',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ResumoHorario(horario: horario),
                const SizedBox(height: AppSpacing.lg),
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppTextField(
                        label: 'Nome completo',
                        hint: 'Seu nome',
                        controller: _nome,
                        validator: (valor) => Validators.required(
                          valor,
                          message: 'Informe seu nome completo',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppPhoneField(
                        controller: _telefone,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppPrimaryButton(
                        label: 'Confirmar reserva',
                        onPressed: () => _confirmar(horario),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

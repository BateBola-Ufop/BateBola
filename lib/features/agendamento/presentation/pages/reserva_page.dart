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
import '../../data/agendamento_repositorio.dart';
import '../../domain/agendamento_erro.dart';
import '../../domain/reserva.dart';
import '../widgets/erro_reserva.dart';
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

  bool _enviando = false;
  AgendamentoException? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  Future<void> _confirmar(HorarioEscolhido horario) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _enviando = true;
      _erro = null;
    });

    try {
      final reserva = await AgendamentoRepositorio.atual.agendar(
        horario: horario,
        nome: _nome.text,
        telefone: _telefone.text,
      );
      if (!mounted) return;
      context.go(AppRoutes.confirmacao, extra: reserva);
    } on AgendamentoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro;
        _enviando = false;
      });
    } catch (_) {
      // Falha de rede ou erro inesperado do banco.
      if (!mounted) return;
      setState(() {
        _erro = const AgendamentoException(
          CodigoErroAgendamento.semConexao,
          'Não foi possível concluir a reserva. Verifique a conexão e tente '
          'de novo.',
        );
        _enviando = false;
      });
    }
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
    final erro = _erro;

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
                        validator: Validators.nomeCompleto,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppPhoneField(
                        controller: _telefone,
                        textInputAction: TextInputAction.done,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (erro != null) ...[
                        ErroReserva(
                          erro: erro,
                          onEscolherOutro: () => context.go(
                            AppRoutes.horariosDaQuadra(horario.quadra.id),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AppPrimaryButton(
                        label: _enviando ? 'Enviando...' : 'Confirmar reserva',
                        onPressed: _enviando ? null : () => _confirmar(horario),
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

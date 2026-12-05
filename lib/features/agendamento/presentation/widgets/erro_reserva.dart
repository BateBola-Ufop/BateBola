import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../domain/agendamento_erro.dart';

/// Aviso de uma regra de agendamento violada, com a mensagem do banco e, quando
/// faz sentido, um botão para escolher outra data ou outro horário.
class ErroReserva extends StatelessWidget {
  const ErroReserva({
    super.key,
    required this.erro,
    required this.onEscolherOutro,
  });

  final AgendamentoException erro;
  final VoidCallback onEscolherOutro;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final codigo = erro.codigo;

    final titulo = switch (codigo) {
      CodigoErroAgendamento.limiteDiario => 'Limite diário atingido',
      CodigoErroAgendamento.horarioOcupado => 'Horário indisponível',
      CodigoErroAgendamento.dadosObrigatorios => 'Confira seus dados',
      _ => 'Não foi possível reservar',
    };
    final precisaEscolherOutro =
        codigo != CodigoErroAgendamento.dadosObrigatorios &&
        codigo != CodigoErroAgendamento.semConexao;
    final rotuloBotao = codigo == CodigoErroAgendamento.limiteDiario
        ? 'Escolher outra data'
        : 'Escolher outro horário';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.required.withValues(alpha: 0.08),
        border: Border.all(color: AppColors.required),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.required),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  titulo,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(erro.mensagem, style: text.bodyMedium),
          if (precisaEscolherOutro) ...[
            const SizedBox(height: AppSpacing.md),
            AppSecondaryButton(label: rotuloBotao, onPressed: onEscolherOutro),
          ],
        ],
      ),
    );
  }
}

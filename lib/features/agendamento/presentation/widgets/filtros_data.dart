import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/calendario_suspenso.dart';
import '../../data/agendamento_repositorio.dart';

/// Campo de data com o calendário do Figma, aberto logo abaixo do campo
/// (dentro do período de agendamento).
class CampoData extends StatelessWidget {
  const CampoData({
    super.key,
    required this.data,
    required this.hoje,
    required this.onData,
    this.largura = 150,
    this.chave = const Key('data-quadras'),
  });

  final DateTime? data;
  final DateTime hoje;
  final ValueChanged<DateTime?> onData;
  final double largura;

  /// Chave do campo (para os testes encontrarem cada um).
  final Key chave;

  Future<void> _abrirCalendario(BuildContext context) async {
    final ultimo = hoje.add(
      const Duration(days: AgendamentoRepositorio.horizonteDias),
    );
    final escolhida = await mostrarCalendario(
      context,
      selecionada: data,
      primeiro: hoje,
      ultimo: ultimo,
    );
    if (escolhida != null) onData(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    final sufixo = data == null
        ? const Icon(Icons.calendar_today_outlined, size: 18)
        : IconButton(
            tooltip: 'Limpar data',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => onData(null),
          );

    return SizedBox(
      width: largura,
      child: InkWell(
        key: chave,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: () => _abrirCalendario(context),
        child: InputDecorator(
          isEmpty: data == null,
          decoration: InputDecoration(hintText: 'Data', suffixIcon: sufixo),
          child: Text(
            Formatters.date(data),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );
  }
}

/// Grupo "Hoje | Amanhã | Sáb 05/12" do Figma.
class AtalhosData extends StatelessWidget {
  const AtalhosData({
    super.key,
    required this.hoje,
    required this.data,
    required this.onData,
    this.expandir = false,
  });

  final DateTime hoje;
  final DateTime? data;
  final ValueChanged<DateTime?> onData;

  /// Ocupa a largura toda, com as opções divididas por igual (celular).
  final bool expandir;

  static const _dias = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

  @override
  Widget build(BuildContext context) {
    final depois = hoje.add(const Duration(days: 2));
    final opcoes = <(String, DateTime)>[
      ('Hoje', hoje),
      ('Amanhã', hoje.add(const Duration(days: 1))),
      (
        '${_dias[depois.weekday % 7]} ${Formatters.date(depois).substring(0, 5)}',
        depois,
      ),
    ];
    final text = Theme.of(context).textTheme.labelLarge;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: expandir ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final (rotulo, dia) in opcoes)
            _Atalho(
              expandir: expandir,
              rotulo: rotulo,
              selecionado: data != null && DateUtils.isSameDay(data, dia),
              style: text,
              onTap: () => onData(
                data != null && DateUtils.isSameDay(data, dia) ? null : dia,
              ),
            ),
        ],
      ),
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({
    required this.rotulo,
    required this.selecionado,
    required this.style,
    required this.onTap,
    this.expandir = false,
  });

  final bool expandir;
  final String rotulo;
  final bool selecionado;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final atalho = Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? AppColors.primaryDark : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          key: ValueKey('atalho:$rotulo'),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.smd,
              vertical: AppSpacing.sm,
            ),
            child: Text(
              rotulo,
              textAlign: TextAlign.center,
              style: style?.copyWith(
                color: selecionado ? AppColors.onPrimary : AppColors.textHint,
                fontWeight: selecionado ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
    return expandir ? Expanded(child: atalho) : atalho;
  }
}

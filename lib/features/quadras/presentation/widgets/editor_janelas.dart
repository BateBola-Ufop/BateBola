import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

const diasDaSemana = [
  'Domingo',
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
];

String _rotuloHora(int hora) => '${hora.toString().padLeft(2, '0')}:00';

/// Horário de funcionamento por dia da semana: uma linha por dia, com
/// liga/desliga e os horários de início e fim (T23).
///
/// `janelas[dia]` é `null` quando a quadra não funciona naquele dia
/// (0 = domingo até 6 = sábado).
class EditorJanelas extends StatelessWidget {
  const EditorJanelas({
    super.key,
    required this.janelas,
    required this.onChanged,
  });

  final List<(int horaInicio, int horaFim)?> janelas;
  final void Function(int dia, (int, int)? faixa) onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (var dia = 0; dia < 7; dia++) _linha(context, dia)],
    );
  }

  Widget _linha(BuildContext context, int dia) {
    final faixa = janelas[dia];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: 170,
            // Material próprio: na transição de página o ListTile fica
            // dentro de um ColoredBox e o Flutter acusa erro sem ele.
            child: Material(
              type: MaterialType.transparency,
              child: CheckboxListTile(
                key: ValueKey('dia-$dia'),
                value: faixa != null,
                onChanged: (ligado) =>
                    onChanged(dia, (ligado ?? false) ? (8, 18) : null),
                title: Text(diasDaSemana[dia]),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
              ),
            ),
          ),
          if (faixa != null) ...[
            _seletorHora(
              hourKey: ValueKey('inicio-$dia'),
              value: faixa.$1,
              onChanged: (hora) => onChanged(dia, (hora, faixa.$2)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('às'),
            ),
            _seletorHora(
              hourKey: ValueKey('fim-$dia'),
              value: faixa.$2,
              onChanged: (hora) => onChanged(dia, (faixa.$1, hora)),
            ),
          ] else
            Text('Fechada', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _seletorHora({
    required Key hourKey,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return DropdownButton<int>(
      key: hourKey,
      value: value,
      items: [
        for (var hora = 0; hora <= 23; hora++)
          DropdownMenuItem(value: hora, child: Text(_rotuloHora(hora))),
      ],
      onChanged: (hora) => hora == null ? null : onChanged(hora),
    );
  }
}

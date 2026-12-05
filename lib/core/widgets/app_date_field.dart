import 'package:material_ui/material_ui.dart';

import '../utils/data_hora.dart';
import '../utils/formatters.dart';
import 'app_text_field.dart';
import 'calendario_suspenso.dart';

/// Campo de data: ao tocar, abre o seletor de data. Exibe dd/MM/aaaa.
///
/// O seletor aparece em português, porque o app usa o idioma pt-BR (T61).
class AppDateField extends StatefulWidget {
  const AppDateField({
    super.key,
    required this.onChanged,
    this.value,
    this.label = 'Data',
    this.firstDate,
    this.lastDate,
    this.validator,
    this.isRequired = true,
  });

  final DateTime? value;
  final ValueChanged<DateTime> onChanged;
  final String label;

  /// Primeira data permitida. Padrão: hoje, no horário de Brasília.
  final DateTime? firstDate;

  /// Última data permitida. Padrão: 1 ano a partir de hoje.
  final DateTime? lastDate;

  final String? Function(DateTime?)? validator;
  final bool isRequired;

  @override
  State<AppDateField> createState() => _AppDateFieldState();
}

class _AppDateFieldState extends State<AppDateField> {
  late final TextEditingController _controller = TextEditingController(
    text: Formatters.date(widget.value),
  );

  @override
  void didUpdateWidget(covariant AppDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.text = Formatters.date(widget.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final today = hojeEmBrasilia();
    final first = widget.firstDate ?? today;
    final last = widget.lastDate ?? today.add(const Duration(days: 365));

    // Calendário do Figma, aberto logo abaixo do campo.
    final picked = await mostrarCalendario(
      context,
      selecionada: widget.value,
      primeiro: first,
      ultimo: last,
    );
    if (picked != null) widget.onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final validator = widget.validator;

    return AppTextField(
      label: widget.label,
      hint: 'dd/mm/aaaa',
      controller: _controller,
      readOnly: true,
      onTap: _pick,
      isRequired: widget.isRequired,
      suffixIcon: const Icon(Icons.calendar_today_outlined),
      validator: validator == null ? null : (_) => validator(widget.value),
    );
  }
}

import 'package:mask_text_input_formatter/mask_text_input_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../utils/validators.dart';
import 'app_text_field.dart';

/// Campo de telefone (celular com DDD) com máscara (00) 00000-0000.
///
/// O texto do controller fica mascarado; use `Validators.onlyDigits` para
/// guardar só os números.
class AppPhoneField extends StatefulWidget {
  const AppPhoneField({
    super.key,
    this.controller,
    this.label = 'Telefone',
    this.validator = Validators.phone,
    this.textInputAction = TextInputAction.next,
    this.suffixIcon,
    this.isRequired = true,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final String label;
  final String? Function(String?)? validator;
  final TextInputAction textInputAction;
  final Widget? suffixIcon;
  final bool isRequired;

  /// Enter no campo.
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppPhoneField> createState() => _AppPhoneFieldState();
}

class _AppPhoneFieldState extends State<AppPhoneField> {
  final _mask = MaskTextInputFormatter(
    mask: '(##) #####-####',
    filter: {'#': RegExp(r'[0-9]')},
  );

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      hint: '(00) 00000-0000',
      controller: widget.controller,
      validator: widget.validator,
      keyboardType: TextInputType.phone,
      inputFormatters: [_mask],
      textInputAction: widget.textInputAction,
      suffixIcon: widget.suffixIcon,
      isRequired: widget.isRequired,
      onSubmitted: widget.onSubmitted,
    );
  }
}

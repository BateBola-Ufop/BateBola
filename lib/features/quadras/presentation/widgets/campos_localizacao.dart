import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Siglas dos estados brasileiros, para validar a UF.
const siglasUf = {
  'AC', 'AL', 'AP', 'AM', 'BA', 'CE', 'DF', 'ES', 'GO', 'MA', 'MT', 'MS', //
  'MG', 'PA', 'PB', 'PR', 'PE', 'PI', 'RJ', 'RN', 'RS', 'RO', 'RR', 'SC', //
  'SP', 'SE', 'TO',
};

/// Cidade: opcional, até 80 caracteres (como no banco).
String? validarCidade(String? valor) {
  final cidade = (valor ?? '').trim();
  if (cidade.length > 80) return 'Use até 80 caracteres';
  return null;
}

/// UF: opcional; quando informada, uma sigla de estado válida.
String? validarUf(String? valor) {
  final uf = (valor ?? '').trim().toUpperCase();
  if (uf.isEmpty) return null;
  if (!siglasUf.contains(uf)) return 'UF inválida';
  return null;
}

/// Campos "Cidade" e "UF" da quadra, usados na busca por localização do
/// cliente. O formulário pode definir se são obrigatórios.
class CamposLocalizacao extends StatelessWidget {
  const CamposLocalizacao({
    super.key,
    required this.cidade,
    required this.uf,
    this.obrigatorio = false,
  });

  final TextEditingController cidade;
  final TextEditingController uf;
  final bool obrigatorio;

  @override
  Widget build(BuildContext context) {
    final campoCidade = AppTextField(
      key: const Key('campo-cidade'),
      label: 'Cidade',
      hint: 'Ex.: Ouro Preto',
      controller: cidade,
      isRequired: obrigatorio,
      validator: (valor) {
        final erro = obrigatorio
            ? Validators.required(valor, message: 'Informe a cidade')
            : null;
        return erro ?? validarCidade(valor);
      },
    );
    final campoUf = AppTextField(
      key: const Key('campo-uf'),
      label: 'UF',
      hint: 'MG',
      controller: uf,
      isRequired: obrigatorio,
      validator: (valor) {
        final erro = obrigatorio
            ? Validators.required(valor, message: 'Informe a UF')
            : null;
        return erro ?? validarUf(valor);
      },
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp('[a-zA-Z]')),
        LengthLimitingTextInputFormatter(2),
        _Maiusculas(),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              campoCidade,
              const SizedBox(height: AppSpacing.md),
              campoUf,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: campoCidade),
            const SizedBox(width: AppSpacing.md),
            SizedBox(width: 120, child: campoUf),
          ],
        );
      },
    );
  }
}

class _Maiusculas extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

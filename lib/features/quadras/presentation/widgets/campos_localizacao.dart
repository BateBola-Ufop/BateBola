import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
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
/// cliente. Opcionais: sem eles, a quadra só não aparece quando o cliente
/// busca por cidade ou estado.
class CamposLocalizacao extends StatelessWidget {
  const CamposLocalizacao({super.key, required this.cidade, required this.uf});

  final TextEditingController cidade;
  final TextEditingController uf;

  @override
  Widget build(BuildContext context) {
    final campoCidade = AppTextField(
      key: const Key('campo-cidade'),
      label: 'Cidade',
      hint: 'Ex.: Ouro Preto',
      controller: cidade,
      isRequired: false,
      validator: validarCidade,
    );
    final campoUf = AppTextField(
      key: const Key('campo-uf'),
      label: 'UF',
      hint: 'MG',
      controller: uf,
      isRequired: false,
      validator: validarUf,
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

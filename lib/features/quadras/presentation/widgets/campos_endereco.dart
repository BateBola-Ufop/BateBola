import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import 'campos_localizacao.dart';

String? _validarTexto(
  String? valor,
  int limite,
  String mensagemObrigatoria,
  bool obrigatorio,
) {
  final texto = (valor ?? '').trim();
  if (texto.isEmpty && obrigatorio) {
    return Validators.required(valor, message: mensagemObrigatoria);
  }
  if (texto.isNotEmpty && texto.length > limite) {
    return 'Use até $limite caracteres';
  }
  return null;
}

String? _validarCep(String? valor, bool obrigatorio) {
  final cep = (valor ?? '').trim();
  if (cep.isEmpty) {
    return obrigatorio ? 'Informe o CEP' : null;
  }
  if (RegExp(r'^\d{8}$').hasMatch(cep)) return null;
  return 'Informe os 8 dígitos do CEP';
}

/// Campos do endereço da quadra.
class CamposEndereco extends StatelessWidget {
  const CamposEndereco({
    super.key,
    required this.rua,
    required this.numero,
    required this.complemento,
    required this.bairro,
    required this.cidade,
    required this.uf,
    required this.cep,
    this.obrigatorio = false,
  });

  final TextEditingController rua;
  final TextEditingController numero;
  final TextEditingController complemento;
  final TextEditingController bairro;
  final TextEditingController cidade;
  final TextEditingController uf;
  final TextEditingController cep;
  final bool obrigatorio;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppTextField(
        key: const Key('campo-rua'),
        label: 'Rua',
        hint: 'Ex.: Rua das Flores',
        controller: rua,
        isRequired: obrigatorio,
        maxLength: 120,
        validator: (valor) =>
            _validarTexto(valor, 120, 'Informe a rua', obrigatorio),
      ),
      const SizedBox(height: AppSpacing.md),
      AppTextField(
        key: const Key('campo-numero'),
        label: 'Número',
        hint: 'Ex.: 123',
        controller: numero,
        isRequired: obrigatorio,
        maxLength: 20,
        validator: (valor) =>
            _validarTexto(valor, 20, 'Informe o número', obrigatorio),
      ),
      const SizedBox(height: AppSpacing.md),
      AppTextField(
        key: const Key('campo-complemento'),
        label: 'Complemento',
        hint: 'Ex.: Próximo ao ginásio',
        controller: complemento,
        isRequired: false,
        maxLength: 60,
        validator: (valor) => _validarTexto(
          valor,
          60,
          'Informe o complemento',
          false,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AppTextField(
        key: const Key('campo-bairro'),
        label: 'Bairro',
        hint: 'Ex.: Centro',
        controller: bairro,
        isRequired: obrigatorio,
        maxLength: 80,
        validator: (valor) =>
            _validarTexto(valor, 80, 'Informe o bairro', obrigatorio),
      ),
      const SizedBox(height: AppSpacing.md),
      CamposLocalizacao(
        cidade: cidade,
        uf: uf,
        obrigatorio: obrigatorio,
      ),
      const SizedBox(height: AppSpacing.md),
      AppTextField(
        key: const Key('campo-cep'),
        label: 'CEP',
        hint: 'Ex.: 35400000',
        controller: cep,
        isRequired: obrigatorio,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(8),
        ],
        maxLength: 8,
        validator: (valor) => _validarCep(valor, obrigatorio),
      ),
    ],
  );
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/endereco.dart';

/// Validação de um campo obrigatório de texto com até [maximo] caracteres
/// (os mesmos limites do banco).
String? Function(String?) obrigatorio(String mensagem, {required int maximo}) =>
    (valor) {
      final texto = (valor ?? '').trim();
      if (texto.isEmpty) return mensagem;
      if (texto.length > maximo) return 'Use até $maximo caracteres';
      return null;
    };

/// CEP: obrigatório, com 8 dígitos.
String? validarCep(String? valor) {
  final digitos = (valor ?? '').replaceAll(RegExp(r'\D'), '');
  if (digitos.isEmpty) return 'Informe o CEP';
  if (digitos.length != 8) return 'CEP inválido';
  return null;
}

/// Complemento: opcional, até 60 caracteres.
String? validarComplemento(String? valor) =>
    (valor ?? '').trim().length > 60 ? 'Use até 60 caracteres' : null;

/// Os campos do endereço de um formulário. Guarde em um `State` e chame
/// [dispose] junto com ele.
class ControlesEndereco {
  ControlesEndereco([Endereco inicial = const Endereco()])
    : cep = TextEditingController(text: inicial.cepFormatado),
      cidade = TextEditingController(text: inicial.cidade),
      bairro = TextEditingController(text: inicial.bairro),
      rua = TextEditingController(text: inicial.rua),
      numero = TextEditingController(text: inicial.numero),
      complemento = TextEditingController(text: inicial.complemento),
      uf = ValueNotifier(
        estadosBrasileiros.containsKey(inicial.uf.toUpperCase())
            ? inicial.uf.toUpperCase()
            : null,
      );

  final TextEditingController cep;
  final TextEditingController cidade;
  final TextEditingController bairro;
  final TextEditingController rua;
  final TextEditingController numero;
  final TextEditingController complemento;

  /// Sigla do estado escolhido.
  final ValueNotifier<String?> uf;

  Endereco get valor => Endereco(
    rua: rua.text,
    numero: numero.text,
    complemento: complemento.text,
    bairro: bairro.text,
    cidade: cidade.text,
    uf: uf.value ?? '',
    cep: cep.text,
  ).limpo();

  void dispose() {
    for (final controle in [cep, cidade, bairro, rua, numero, complemento]) {
      controle.dispose();
    }
    uf.dispose();
  }
}

/// Campos do endereço da quadra, na ordem do Figma (P04 "Onde a quadra
/// fica?"): CEP e Cidade, Estado e Bairro, Rua / avenida e Número, e
/// "Complemento e orientação de acesso". Em telas estreitas, um por linha.
class CamposEndereco extends StatelessWidget {
  const CamposEndereco({super.key, required this.controles});

  final ControlesEndereco controles;

  @override
  Widget build(BuildContext context) {
    final cep = AppTextField(
      key: const Key('campo-cep'),
      label: 'CEP',
      hint: '00000-000',
      controller: controles.cep,
      keyboardType: TextInputType.number,
      validator: validarCep,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(8),
        _MascaraCep(),
      ],
    );
    final cidade = AppTextField(
      key: const Key('campo-cidade'),
      label: 'Cidade',
      hint: 'Ex.: João Monlevade',
      controller: controles.cidade,
      validator: obrigatorio('Informe a cidade', maximo: 80),
    );
    final estado = _CampoEstado(uf: controles.uf);
    final bairro = AppTextField(
      key: const Key('campo-bairro'),
      label: 'Bairro',
      hint: 'Ex.: Novo Horizonte',
      controller: controles.bairro,
      validator: obrigatorio('Informe o bairro', maximo: 80),
    );
    final rua = AppTextField(
      key: const Key('campo-rua'),
      label: 'Rua / avenida',
      hint: 'Ex.: Rua das Quadras',
      controller: controles.rua,
      validator: obrigatorio('Informe a rua ou avenida', maximo: 120),
    );
    final numero = AppTextField(
      key: const Key('campo-numero'),
      label: 'Número',
      hint: 'Ex.: 120',
      controller: controles.numero,
      validator: obrigatorio('Informe o número', maximo: 20),
    );
    final complemento = AppTextField(
      key: const Key('campo-complemento'),
      label: 'Complemento e orientação de acesso',
      hint: 'Ex.: Entrada pela portaria principal',
      controller: controles.complemento,
      isRequired: false,
      validator: validarComplemento,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final campos = <Widget>[];
        if (constraints.maxWidth < 520) {
          campos.addAll([cep, cidade, estado, bairro, rua, numero]);
        } else {
          // Proporções do Figma (720 px): 220 + 484, 352 + 352, 544 + 160.
          campos.addAll([
            _linha([(cep, 220), (cidade, 484)]),
            _linha([(estado, 1), (bairro, 1)]),
            _linha([(rua, 544), (numero, 160)]),
          ]);
        }
        campos.add(complemento);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < campos.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.md),
              campos[i],
            ],
          ],
        );
      },
    );
  }

  static Widget _linha(List<(Widget, int)> campos) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < campos.length; i++) ...[
        if (i > 0) const SizedBox(width: AppSpacing.md),
        Expanded(flex: campos[i].$2, child: campos[i].$1),
      ],
    ],
  );
}

/// "Estado": lista com os nomes dos estados; guarda a sigla.
class _CampoEstado extends StatelessWidget {
  const _CampoEstado({required this.uf});

  final ValueNotifier<String?> uf;

  @override
  Widget build(BuildContext context) {
    final rotulo = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Estado',
            style: rotulo,
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.required),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: const Key('campo-estado'),
          initialValue: uf.value,
          isExpanded: true,
          hint: const Text('Selecione'),
          items: [
            for (final MapEntry(key: sigla, value: nome)
                in estadosBrasileiros.entries)
              DropdownMenuItem(value: sigla, child: Text(nome)),
          ],
          validator: (valor) => valor == null ? 'Selecione o estado' : null,
          onChanged: (valor) => uf.value = valor,
        ),
      ],
    );
  }
}

/// Mostra o CEP como "35930-060" enquanto a pessoa digita.
class _MascaraCep extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitos = newValue.text.replaceAll(RegExp(r'\D'), '');
    final texto = digitos.length > 5
        ? '${digitos.substring(0, 5)}-${digitos.substring(5)}'
        : digitos;
    return TextEditingValue(
      text: texto,
      selection: TextSelection.collapsed(offset: texto.length),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/animacao_modal.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';

typedef DadosJogador = ({String nome, String telefone});

/// Escolha "Entrar como proprietário", devolvida pelo modal.
enum _Opcao { proprietario }

/// Modal "Entrar" (Figma): o jogador informa nome e celular; embaixo,
/// "Gerencie suas quadras!" leva ao acesso do proprietário.
///
/// Devolve os dados do jogador, ou nulo se ele fechar o modal. Ao tocar em
/// "Entrar como proprietário", o modal fecha e chama [onEntrarProprietario]
/// (que abre o modal de acesso do proprietário).
Future<DadosJogador?> mostrarEntradaJogador(
  BuildContext context, {
  Future<void> Function()? onEntrarProprietario,
}) async {
  final resultado = await mostrarModalAnimado<Object>(
    context,
    builder: (_) =>
        _ModalEntradaJogador(comProprietario: onEntrarProprietario != null),
  );
  if (resultado == _Opcao.proprietario) {
    await onEntrarProprietario?.call();
    return null;
  }
  return resultado is DadosJogador ? resultado : null;
}

class _ModalEntradaJogador extends StatefulWidget {
  const _ModalEntradaJogador({required this.comProprietario});

  /// Mostra a seção "Gerencie suas quadras!".
  final bool comProprietario;

  @override
  State<_ModalEntradaJogador> createState() => _ModalEntradaJogadorState();
}

class _ModalEntradaJogadorState extends State<_ModalEntradaJogador> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  void _entrar() {
    if (!_formulario.currentState!.validate()) return;
    Navigator.of(context).pop((
      nome: _nome.text.trim(),
      telefone: Validators.onlyDigits(_telefone.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final estiloTitulo = texto.headlineMedium?.copyWith(
      fontWeight: FontWeight.w400,
    );
    return Dialog(
      key: const Key('modal-entrada-jogador'),
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 436),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xxl,
          ),
          child: Form(
            key: _formulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppLogo(size: 74, bolaInclinada: true)),
                const SizedBox(height: AppSpacing.md),
                Text.rich(
                  const TextSpan(
                    text: 'Acompanhe ',
                    children: [
                      TextSpan(
                        text: 'seus jogos!',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: estiloTitulo,
                ),
                Text(
                  'É só informar seu nome completo e seu celular para continuar.',
                  textAlign: TextAlign.center,
                  style: texto.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  key: const Key('entrada-jogador-nome'),
                  label: 'Nome completo',
                  hint: 'Digite seu nome completo',
                  controller: _nome,
                  validator: Validators.nomeCompleto,
                  isRequired: false,
                ),
                const SizedBox(height: AppSpacing.smd),
                AppPhoneField(
                  key: const Key('entrada-jogador-telefone'),
                  label: 'Número de celular',
                  controller: _telefone,
                  isRequired: false,
                  suffixIcon: const Icon(Icons.phone_outlined, size: 18),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    key: const Key('confirmar-entrada-jogador'),
                    onPressed: _entrar,
                    child: const Text('Entrar'),
                  ),
                ),
                if (widget.comProprietario) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text.rich(
                    const TextSpan(
                      text: 'Gerencie ',
                      children: [
                        TextSpan(
                          text: 'suas quadras!',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: estiloTitulo,
                  ),
                  Text(
                    'Entre com seu e-mail e sua senha para acessar a área do '
                    'proprietário.',
                    textAlign: TextAlign.center,
                    style: texto.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      key: const Key('entrar-como-proprietario'),
                      onPressed: () =>
                          Navigator.of(context).pop(_Opcao.proprietario),
                      child: const Text('Entrar como proprietário'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

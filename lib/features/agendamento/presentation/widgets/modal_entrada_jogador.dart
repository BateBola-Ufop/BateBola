import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/animacao_modal.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';

typedef DadosJogador = ({String nome, String telefone});

Future<DadosJogador?> mostrarEntradaJogador(BuildContext context) =>
    mostrarModalAnimado(context, builder: (_) => const _ModalEntradaJogador());

class _ModalEntradaJogador extends StatefulWidget {
  const _ModalEntradaJogador();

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
                  style: texto.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

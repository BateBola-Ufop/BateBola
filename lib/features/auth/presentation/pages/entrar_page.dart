import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/autenticacao.dart';

/// Tela de login do proprietário (T18).
class EntrarPage extends StatefulWidget {
  const EntrarPage({super.key, this.destino});

  /// Para onde voltar depois de entrar (a página que pediu o login).
  final String? destino;

  @override
  State<EntrarPage> createState() => _EntrarPageState();
}

class _EntrarPageState extends State<EntrarPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _senha = TextEditingController();

  bool _entrando = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _entrando = true;
      _erro = null;
    });

    try {
      await Autenticacao.atual.entrar(email: _email.text, senha: _senha.text);
      if (!mounted) return;
      final destino = widget.destino;
      context.go(
        destino != null && destino.startsWith('/proprietario/')
            ? destino
            : AppRoutes.proprietarioQuadras,
      );
    } on AutenticacaoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.mensagem;
        _entrando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final erro = _erro;

    return PageBody(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Área do proprietário',
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Entre com o e-mail e a senha da sua conta.',
                style: text.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'E-mail',
                hint: 'voce@exemplo.com',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (valor) {
                  final vazio = Validators.required(
                    valor,
                    message: 'Informe o e-mail',
                  );
                  if (vazio != null) return vazio;
                  return valor!.contains('@')
                      ? null
                      : 'Informe um e-mail válido';
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Senha',
                hint: 'Sua senha',
                controller: _senha,
                obscureText: true,
                textInputAction: TextInputAction.done,
                validator: (valor) =>
                    Validators.required(valor, message: 'Informe a senha'),
              ),
              if (erro != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  erro,
                  key: const Key('erro-login'),
                  style: const TextStyle(color: AppColors.required),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              AppPrimaryButton(
                label: _entrando ? 'Entrando...' : 'Entrar',
                onPressed: _entrando ? null : _entrar,
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                key: const Key('ir-para-cadastro'),
                onPressed: () => context.go(AppRoutes.proprietarioCadastro),
                child: const Text('Ainda não tem conta? Cadastre seu espaço'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

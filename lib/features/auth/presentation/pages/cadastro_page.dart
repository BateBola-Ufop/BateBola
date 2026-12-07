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

/// Cadastro do proprietário pelo site (T67, mudança #112).
class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  final _formKey = GlobalKey<FormState>();
  final _espaco = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _enviando = false;
  String? _erro;

  /// Preenchido quando o Supabase pede para confirmar o e-mail.
  String? _emailParaConfirmar;

  @override
  void dispose() {
    _espaco.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _cadastrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _enviando = true;
      _erro = null;
    });

    try {
      final resultado = await Autenticacao.atual.cadastrar(
        nomeEspaco: _espaco.text,
        email: _email.text,
        senha: _senha.text,
      );
      if (!mounted) return;
      if (resultado == ResultadoCadastro.logado) {
        context.go(AppRoutes.proprietarioQuadras);
      } else {
        setState(() {
          _emailParaConfirmar = _email.text.trim();
          _enviando = false;
        });
      }
    } on AutenticacaoException catch (erro) {
      if (!mounted) return;
      setState(() {
        _erro = erro.mensagem;
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final emailParaConfirmar = _emailParaConfirmar;

    return PageBody(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: emailParaConfirmar != null
            ? _ConfirmeEmail(email: emailParaConfirmar)
            : _formulario(text),
      ),
    );
  }

  Widget _formulario(TextTheme text) {
    final erro = _erro;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cadastrar meu espaço',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Crie sua conta para cadastrar suas quadras e acompanhar as '
            'reservas. Você só vê as suas quadras e os seus clientes.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            key: const Key('cadastro-espaco'),
            label: 'Nome do espaço',
            hint: 'Ex.: Clube Ouro Preto',
            controller: _espaco,
            validator: validarNomeEspaco,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('cadastro-email'),
            label: 'E-mail',
            hint: 'voce@exemplo.com',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: validarEmail,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('cadastro-senha'),
            label: 'Senha',
            hint: 'Pelo menos 6 caracteres',
            controller: _senha,
            obscureText: true,
            validator: validarSenha,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            key: const Key('cadastro-confirmacao'),
            label: 'Confirme a senha',
            hint: 'Repita a senha',
            controller: _confirmacao,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _cadastrar(),
            validator: (valor) =>
                valor == _senha.text ? null : 'As senhas não são iguais',
          ),
          if (erro != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              erro,
              key: const Key('erro-cadastro'),
              style: const TextStyle(color: AppColors.required),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppPrimaryButton(
            key: const Key('cadastrar'),
            label: _enviando ? 'Criando conta...' : 'Criar conta',
            onPressed: _enviando ? null : _cadastrar,
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(
            key: const Key('ir-para-entrar'),
            onPressed: () => context.go(AppRoutes.proprietarioEntrar),
            child: const Text('Já tenho conta. Entrar'),
          ),
        ],
      ),
    );
  }
}

class _ConfirmeEmail extends StatelessWidget {
  const _ConfirmeEmail({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      key: const Key('confirme-email'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Confirme seu e-mail',
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Enviamos um link de confirmação para $email. Abra o e-mail, '
          'confirme a conta e depois entre com seu e-mail e senha.',
          style: text.bodyLarge,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppPrimaryButton(
          label: 'Ir para o login',
          onPressed: () => context.go(AppRoutes.proprietarioEntrar),
        ),
      ],
    );
  }
}

/// Nome do espaço: obrigatório, de 2 a 80 caracteres (o mesmo limite do banco).
String? validarNomeEspaco(String? valor) {
  final nome = (valor ?? '').trim();
  if (nome.isEmpty) return 'Informe o nome do espaço';
  if (nome.length < 2) return 'O nome precisa ter pelo menos 2 letras';
  if (nome.length > 80) return 'Use no máximo 80 caracteres';
  return null;
}

String? validarEmail(String? valor) {
  final vazio = Validators.required(valor, message: 'Informe o e-mail');
  if (vazio != null) return vazio;
  final email = valor!.trim();
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)
      ? null
      : 'Informe um e-mail válido';
}

/// Senha com pelo menos 6 caracteres, o mínimo padrão do Supabase.
String? validarSenha(String? valor) {
  final senha = valor ?? '';
  if (senha.isEmpty) return 'Informe a senha';
  if (senha.length < 6) return 'A senha precisa ter pelo menos 6 caracteres';
  return null;
}

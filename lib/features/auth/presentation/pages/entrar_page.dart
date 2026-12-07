import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/autenticacao.dart';

/// "Entrar para gerenciar quadras" (T18; Figma P00 e P21): chamada com a
/// foto à esquerda e o cartão de login à direita.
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
    final estreita = MediaQuery.sizeOf(context).width < 600;

    final chamada = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Mais tempo para o jogo.',
          style: text.headlineLarge?.copyWith(
            fontSize: estreita ? 32 : 42,
            height: 1.3,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Gerencie suas quadras em um só lugar.',
          style: text.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: const AspectRatio(
            aspectRatio: 456 / 255,
            child: FotoDaQuadra(),
          ),
        ),
      ],
    );

    return PageBody(
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: DuasColunas(
          espaco: AppSpacing.xxl,
          esquerda: chamada,
          direita: _cartao(context),
        ),
      ),
    );
  }

  Widget _cartao(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final erro = _erro;

    return CartaoContorno(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entre para gerenciar suas quadras',
              style: text.headlineMedium?.copyWith(fontSize: 28, height: 1.4),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Área do proprietário: use o acesso do seu espaço esportivo.',
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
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
                return valor!.contains('@') ? null : 'Informe um e-mail válido';
              },
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Senha',
              hint: 'Sua senha',
              controller: _senha,
              obscureText: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _entrar(),
              validator: (valor) =>
                  Validators.required(valor, message: 'Informe a senha'),
            ),
            if (erro != null) ...[
              const SizedBox(height: AppSpacing.md),
              CaixaInfo(
                key: const Key('erro-login'),
                titulo: 'Não foi possível entrar',
                texto: erro,
                erro: true,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('entrar'),
              style: estiloPrincipalCompacto,
              onPressed: _entrando ? null : _entrar,
              child: Text(_entrando ? 'Entrando...' : 'Entrar'),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                TextButton(
                  key: const Key('voltar-ao-site'),
                  onPressed: () => context.go(AppRoutes.quadras),
                  child: const Text('Voltar ao site'),
                ),
                TextButton(
                  key: const Key('ir-para-cadastro'),
                  onPressed: () => context.go(AppRoutes.proprietarioCadastro),
                  child: const Text('Ainda não tem conta? Cadastre seu espaço'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

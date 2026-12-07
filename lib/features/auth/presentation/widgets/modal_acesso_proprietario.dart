import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/animacao_modal.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/autenticacao.dart';
import '../pages/cadastro_page.dart';

/// Abre o acesso do proprietário (Figma "Login proprietário" e "Cadastro
/// proprietário"). A mesma janela troca entre entrar e criar conta pelos
/// links "Não tem uma conta? Clique aqui" e "Já tem uma conta? Entrar".
///
/// Devolve `true` quando a pessoa entrou (ou criou a conta e já entrou).
Future<bool> mostrarAcessoProprietario(
  BuildContext context, {
  bool cadastro = false,
}) async {
  final entrou = await mostrarModalAnimado<bool>(
    context,
    builder: (_) => ModalAcessoProprietario(cadastroInicial: cadastro),
  );
  return entrou ?? false;
}

class ModalAcessoProprietario extends StatefulWidget {
  const ModalAcessoProprietario({super.key, this.cadastroInicial = false});

  final bool cadastroInicial;

  @override
  State<ModalAcessoProprietario> createState() =>
      _ModalAcessoProprietarioState();
}

enum _Tela { entrar, cadastro, confirmarEmail }

class _ModalAcessoProprietarioState extends State<ModalAcessoProprietario> {
  late _Tela _tela = widget.cadastroInicial ? _Tela.cadastro : _Tela.entrar;

  final _formulario = GlobalKey<FormState>();
  final _espaco = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _enviando = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    // A lista "A senha deve conter" acompanha o que a pessoa digita.
    _senha.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _espaco.dispose();
    _email.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  void _trocar(_Tela tela) => setState(() {
    _tela = tela;
    _erro = null;
    _formulario.currentState?.reset();
  });

  Future<void> _enviar() async {
    if (!_formulario.currentState!.validate()) return;
    setState(() {
      _enviando = true;
      _erro = null;
    });
    try {
      final auth = Autenticacao.atual;
      if (_tela == _Tela.entrar) {
        await auth.entrar(email: _email.text.trim(), senha: _senha.text);
      } else {
        final resultado = await auth.cadastrar(
          nomeEspaco: _espaco.text,
          email: _email.text.trim(),
          senha: _senha.text,
        );
        if (resultado == ResultadoCadastro.confirmarEmail) {
          if (!mounted) return;
          setState(() {
            _enviando = false;
            _tela = _Tela.confirmarEmail;
          });
          return;
        }
      }
      if (mounted) Navigator.of(context).pop(true);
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
    return Dialog(
      key: const Key('modal-acesso-proprietario'),
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 436),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xxl,
          ),
          child: AnimatedSize(
            duration: duracaoModal,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: switch (_tela) {
              _Tela.entrar => _formularioEntrar(context),
              _Tela.cadastro => _formularioCadastro(context),
              _Tela.confirmarEmail => _confirmeEmail(context),
            },
          ),
        ),
      ),
    );
  }

  /// Logo e o título do Figma: a segunda parte em negrito.
  Widget _cabecalho(
    BuildContext context, {
    required String inicio,
    required String destaque,
    required String texto,
  }) {
    final estilos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: AppLogo(size: 74, bolaInclinada: true)),
        const SizedBox(height: AppSpacing.md),
        Text.rich(
          TextSpan(
            text: '$inicio ',
            children: [
              TextSpan(
                text: destaque,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: estilos.headlineMedium?.copyWith(fontWeight: FontWeight.w400),
        ),
        Text(texto, textAlign: TextAlign.center, style: estilos.bodyLarge),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _botao({required Key chave, required String rotulo}) => SizedBox(
    height: 48,
    child: FilledButton(
      key: chave,
      onPressed: _enviando ? null : _enviar,
      child: Text(rotulo),
    ),
  );

  /// "Não tem uma conta? Clique aqui" / "Já tem uma conta? Entrar".
  Widget _link({
    required Key chave,
    required String pergunta,
    required String acao,
    required _Tela destino,
  }) {
    final estilo = Theme.of(context).textTheme.bodyLarge;
    return Center(
      child: TextButton(
        key: chave,
        onPressed: _enviando ? null : () => _trocar(destino),
        style: TextButton.styleFrom(foregroundColor: AppColors.textPrimary),
        child: Text.rich(
          TextSpan(
            text: '$pergunta ',
            children: [
              TextSpan(
                text: acao,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          style: estilo,
        ),
      ),
    );
  }

  List<Widget> _erroEnvio() {
    final erro = _erro;
    if (erro == null) return const [];
    return [
      CaixaInfo(
        key: const Key('erro-acesso-proprietario'),
        titulo: _tela == _Tela.entrar
            ? 'Não foi possível entrar'
            : 'Não foi possível criar a conta',
        texto: erro,
        erro: true,
      ),
      const SizedBox(height: AppSpacing.md),
    ];
  }

  Widget _formularioEntrar(BuildContext context) {
    return Form(
      key: _formulario,
      child: Column(
        key: const Key('acesso-entrar'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho(
            context,
            inicio: 'Gerencie',
            destaque: 'suas quadras!',
            texto:
                'Entre com seu e-mail e sua senha para acessar a área do '
                'proprietário.',
          ),
          AppTextField(
            key: const Key('acesso-email'),
            label: 'E-mail',
            hint: 'Digite seu e-mail',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            isRequired: false,
            validator: validarEmail,
          ),
          const SizedBox(height: AppSpacing.smd),
          _CampoSenha(
            chave: const Key('acesso-senha'),
            rotulo: 'Senha',
            dica: 'Digite sua senha',
            controller: _senha,
            acao: TextInputAction.done,
            aoEnviar: (_) => _enviar(),
            validator: (valor) =>
                (valor ?? '').isEmpty ? 'Informe a senha' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          ..._erroEnvio(),
          _botao(
            chave: const Key('acesso-entrar-botao'),
            rotulo: _enviando ? 'Entrando...' : 'Entrar',
          ),
          const SizedBox(height: AppSpacing.sm),
          _link(
            chave: const Key('ir-para-cadastro-modal'),
            pergunta: 'Não tem uma conta?',
            acao: 'Clique aqui',
            destino: _Tela.cadastro,
          ),
        ],
      ),
    );
  }

  Widget _formularioCadastro(BuildContext context) {
    final senhaOk = _senha.text.length >= 6;
    final estilos = Theme.of(context).textTheme;
    return Form(
      key: _formulario,
      child: Column(
        key: const Key('acesso-cadastro'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cabecalho(
            context,
            inicio: 'Anuncie',
            destaque: 'suas quadras!',
            texto:
                'Crie sua conta para cadastrar suas quadras e acompanhar as '
                'reservas.',
          ),
          AppTextField(
            key: const Key('acesso-espaco'),
            label: 'Nome do espaço',
            hint: 'Ex: Clube Ouro Preto',
            controller: _espaco,
            isRequired: false,
            validator: validarNomeEspaco,
          ),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(
            key: const Key('acesso-email'),
            label: 'E-mail',
            hint: 'Digite seu e-mail',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            isRequired: false,
            validator: validarEmail,
          ),
          const SizedBox(height: AppSpacing.smd),
          _CampoSenha(
            chave: const Key('acesso-senha'),
            rotulo: 'Crie uma senha',
            dica: 'Digite sua nova senha',
            controller: _senha,
            validator: validarSenha,
          ),
          const SizedBox(height: AppSpacing.sm),
          // "A senha deve conter" com o item marcado quando cumprido.
          Container(
            key: const Key('regras-senha'),
            padding: const EdgeInsets.all(AppSpacing.smd),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(AppSpacing.radius),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  const TextSpan(
                    text: 'A ',
                    children: [
                      TextSpan(
                        text: 'senha',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' deve conter'),
                    ],
                  ),
                  style: estilos.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(
                      senhaOk ? Icons.check_box : Icons.check_box_outline_blank,
                      key: ValueKey('regra-senha-6:$senhaOk'),
                      size: 18,
                      color: senhaOk ? AppColors.primary : AppColors.textHint,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text('No mínimo 6 caracteres', style: estilos.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.smd),
          _CampoSenha(
            chave: const Key('acesso-confirmacao'),
            rotulo: 'Confirme a senha',
            dica: 'Repita a senha',
            controller: _confirmacao,
            acao: TextInputAction.done,
            aoEnviar: (_) => _enviar(),
            validator: (valor) =>
                valor == _senha.text ? null : 'As senhas não são iguais',
          ),
          const SizedBox(height: AppSpacing.lg),
          ..._erroEnvio(),
          _botao(
            chave: const Key('acesso-criar-conta'),
            rotulo: _enviando ? 'Criando conta...' : 'Criar Conta',
          ),
          const SizedBox(height: AppSpacing.sm),
          _link(
            chave: const Key('ir-para-entrar-modal'),
            pergunta: 'Já tem uma conta?',
            acao: 'Entrar',
            destino: _Tela.entrar,
          ),
        ],
      ),
    );
  }

  Widget _confirmeEmail(BuildContext context) {
    return Column(
      key: const Key('acesso-confirme-email'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cabecalho(
          context,
          inicio: 'Confirme',
          destaque: 'seu e-mail',
          texto:
              'Enviamos um link de confirmação para ${_email.text.trim()}. '
              'Confirme a conta e depois entre com seu e-mail e senha.',
        ),
        SizedBox(
          height: 48,
          child: FilledButton(
            onPressed: () => _trocar(_Tela.entrar),
            child: const Text('Ir para o login'),
          ),
        ),
      ],
    );
  }
}

/// Campo de senha com o olho para mostrar ou esconder o que foi digitado.
class _CampoSenha extends StatefulWidget {
  const _CampoSenha({
    required this.chave,
    required this.rotulo,
    required this.dica,
    required this.controller,
    required this.validator,
    this.acao = TextInputAction.next,
    this.aoEnviar,
  });

  final Key chave;
  final String rotulo;
  final String dica;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final TextInputAction acao;
  final ValueChanged<String>? aoEnviar;

  @override
  State<_CampoSenha> createState() => _CampoSenhaState();
}

class _CampoSenhaState extends State<_CampoSenha> {
  bool _visivel = false;

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      key: widget.chave,
      label: widget.rotulo,
      hint: widget.dica,
      controller: widget.controller,
      obscureText: !_visivel,
      isRequired: false,
      textInputAction: widget.acao,
      onSubmitted: widget.aoEnviar,
      validator: widget.validator,
      suffixIcon: IconButton(
        tooltip: _visivel ? 'Esconder senha' : 'Mostrar senha',
        icon: Icon(
          _visivel ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 18,
        ),
        onPressed: () => setState(() => _visivel = !_visivel),
      ),
    );
  }
}

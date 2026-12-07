import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'responsive_scaffold.dart';

/// Menu de conta compartilhado pelos cabeçalhos do jogador e do proprietário.
///
/// Com [atalhos] (proprietário logado; Figma "Minha conta"), mostra os links
/// da área do proprietário embaixo de "Meu perfil" e não mostra o convite
/// "Tem uma quadra de tênis?".
class MenuAvatar extends StatelessWidget {
  const MenuAvatar({
    super.key,
    required this.onAnunciar,
    required this.onContato,
    required this.onEntrar,
    required this.onPerfil,
    required this.onSair,
    this.nome,
    this.detalhe,
    this.atalhos = const [],
    this.onAtalho,
    this.caminhoAtual,
    this.caminhoPerfil,
  });

  /// Página aberta e endereço de "Meu perfil": o item da página aberta fica
  /// destacado (azul); os outros, só texto.
  final String? caminhoAtual;
  final String? caminhoPerfil;

  final List<NavItem> atalhos;
  final ValueChanged<String>? onAtalho;

  final String? nome;
  final String? detalhe;
  final VoidCallback onAnunciar;
  final VoidCallback onContato;
  final VoidCallback onEntrar;
  final VoidCallback onPerfil;
  final VoidCallback onSair;

  static const _largura = 284.0;

  bool _estaEm(String? caminho) {
    final atual = caminhoAtual;
    if (atual == null || caminho == null) return false;
    return atual == caminho || atual.startsWith('$caminho/');
  }

  @override
  Widget build(BuildContext context) {
    final nome = this.nome;
    final detalhe = this.detalhe;
    final texto = Theme.of(context).textTheme;
    final inicial = nome?.characters.first.toUpperCase();
    final controller = MenuController();

    VoidCallback fecharEExecutar(VoidCallback acao) => () {
      controller.close();
      acao();
    };

    return MenuAnchor(
      controller: controller,
      alignmentOffset: const Offset(-_largura, AppSpacing.xs),
      style: const MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        backgroundColor: WidgetStatePropertyAll(AppColors.background),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
        elevation: WidgetStatePropertyAll(6),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(AppSpacing.radiusLg),
            ),
            side: BorderSide(color: AppColors.border),
          ),
        ),
      ),
      builder: (context, controller, _) => IconButton(
        key: const Key('avatar'),
        tooltip: 'Menu da conta',
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: _Avatar(inicial: inicial),
      ),
      menuChildren: [
        SizedBox(
          key: const Key('menu-avatar'),
          width: _largura,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.smd,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (nome == null) ...[
                  Text(
                    'Acesse sua conta',
                    textAlign: TextAlign.center,
                    style: texto.titleLarge,
                  ),
                  Text(
                    'Entre para acompanhar seus jogos!',
                    textAlign: TextAlign.center,
                    style: texto.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ] else
                  Row(
                    children: [
                      _Avatar(inicial: inicial, radius: 24),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nome, style: texto.bodyMedium),
                            if (detalhe != null)
                              Text(
                                detalhe,
                                key: const Key('avatar-detalhe'),
                                style: texto.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.md),
                _ItemMenu(
                  chave: Key(nome == null ? 'entrar-avatar' : 'perfil-avatar'),
                  rotulo: nome == null ? 'Entrar' : 'Meu perfil',
                  acao: fecharEExecutar(nome == null ? onEntrar : onPerfil),
                  destacado: nome == null || _estaEm(caminhoPerfil),
                ),
                if (atalhos.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  for (final item in atalhos)
                    _ItemMenu(
                      chave: ValueKey('menu:${item.path}'),
                      rotulo: item.label,
                      acao: fecharEExecutar(() => onAtalho?.call(item.path)),
                      destacado: _estaEm(item.path),
                    ),
                ],
                SizedBox(
                  height: atalhos.isEmpty ? AppSpacing.md : AppSpacing.xs,
                ),
                _AcaoTexto(
                  key: const Key('contato-avatar'),
                  icone: Icons.contact_support_outlined,
                  rotulo: 'Fale conosco',
                  acao: fecharEExecutar(onContato),
                ),
                if (nome != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _AcaoTexto(
                    key: const Key('sair'),
                    icone: Icons.logout,
                    rotulo: 'Sair da conta',
                    acao: fecharEExecutar(onSair),
                  ),
                ],
                if (atalhos.isEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Tem uma quadra de tênis?',
                    textAlign: TextAlign.center,
                    style: texto.titleLarge,
                  ),
                  Text(
                    'Anuncie sua quadra e receba reservas de quem quer jogar.',
                    textAlign: TextAlign.center,
                    style: texto.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _AcaoPrincipal(
                    chave: const Key('anunciar-avatar'),
                    rotulo: 'Anunciar minha quadra',
                    acao: fecharEExecutar(onAnunciar),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.inicial, this.radius = 20});

  final String? inicial;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: AppColors.secondary,
    foregroundColor: AppColors.onPrimary,
    child: inicial == null
        ? const Icon(Icons.person_outline, size: 24)
        : Text(inicial!, style: TextStyle(fontSize: radius == 24 ? 24 : 16)),
  );
}

const _alturaAcaoAvatar = 34.0;

ButtonStyle _estiloAcaoAvatar(BuildContext context) => ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, _alturaAcaoAvatar)),
  fixedSize: const WidgetStatePropertyAll(Size.fromHeight(_alturaAcaoAvatar)),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: AppSpacing.smd),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.standard,
  textStyle: WidgetStatePropertyAll(
    Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontWeight: FontWeight.w600),
  ),
  shape: const WidgetStatePropertyAll(
    RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radiusSm)),
    ),
  ),
);

/// Item do menu: azul cheio na página aberta, só texto nas outras.
class _ItemMenu extends StatelessWidget {
  const _ItemMenu({
    required this.chave,
    required this.rotulo,
    required this.acao,
    required this.destacado,
  });

  final Key chave;
  final String rotulo;
  final VoidCallback acao;
  final bool destacado;

  @override
  Widget build(BuildContext context) => destacado
      ? FilledButton(
          key: chave,
          onPressed: acao,
          style: _estiloAcaoAvatar(context),
          child: Text(rotulo),
        )
      : TextButton(
          key: chave,
          onPressed: acao,
          style: _estiloAcaoAvatar(context),
          child: Text(rotulo),
        );
}

class _AcaoPrincipal extends StatelessWidget {
  const _AcaoPrincipal({
    required this.chave,
    required this.rotulo,
    required this.acao,
  });

  final Key chave;
  final String rotulo;
  final VoidCallback acao;

  @override
  Widget build(BuildContext context) => FilledButton(
    key: chave,
    onPressed: acao,
    style: _estiloAcaoAvatar(context),
    child: Text(rotulo),
  );
}

class _AcaoTexto extends StatelessWidget {
  const _AcaoTexto({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.acao,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback acao;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: acao,
    style: _estiloAcaoAvatar(context),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, size: 16),
        const SizedBox(width: AppSpacing.xs),
        Text(rotulo),
      ],
    ),
  );
}

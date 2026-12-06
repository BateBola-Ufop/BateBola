import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../versao.dart';
import '../widgets/app_logo.dart';
import 'breakpoints.dart';
import 'estado_topo.dart';

const _alturaTopo = 72.0;

/// Item do menu de navegação.
class NavItem {
  const NavItem({required this.label, required this.path, required this.icon});

  final String label;
  final String path;
  final IconData icon;
}

/// Estrutura de página com menu responsivo: links no topo a partir de
/// [Breakpoints.desktop] e gaveta lateral abaixo disso.
class ResponsiveScaffold extends StatelessWidget {
  const ResponsiveScaffold({
    super.key,
    required this.items,
    required this.currentPath,
    required this.homePath,
    required this.child,
    this.onSair,
    this.onAbrirBusca,
    this.dicaBusca = 'Buscar quadras...',
    this.acoes,
    this.acoesCompactas,
    this.onNavegar,
    this.mostrarVersao = true,
    this.buscaComecaOculta = false,
  });

  final List<NavItem> items;
  final String currentPath;
  final String homePath;
  final Widget child;

  /// Quando informado, mostra "Sair" na gaveta do celular e, se não houver
  /// [acoes], também no topo do desktop (área do proprietário).
  final VoidCallback? onSair;

  /// Abre a busca ao tocar no campo central, quando há espaço no cabeçalho.
  final VoidCallback? onAbrirBusca;
  final String dicaBusca;

  /// Botões do topo no desktop, no lugar dos links do menu (o menu continua
  /// na gaveta do celular).
  final List<Widget>? acoes;
  final List<Widget>? acoesCompactas;
  final ValueChanged<String>? onNavegar;

  /// Mostra a versão embaixo da tela. Desligue nas páginas com [AppFooter],
  /// que já mostra a versão.
  final bool mostrarVersao;

  /// A página tem filtros de quadras no conteúdo: a busca do topo começa
  /// oculta e só aparece quando eles saem de vista ([EstadoTopo]).
  final bool buscaComecaOculta;

  bool _isSelected(NavItem item) =>
      currentPath == item.path || currentPath.startsWith('${item.path}/');

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= Breakpoints.desktop;
        return ListenableBuilder(
          listenable: Listenable.merge([
            EstadoTopo.filtrosVisiveis,
            EstadoTopo.fundoEscuro,
          ]),
          builder: (context, _) => _estrutura(context, isDesktop),
        );
      },
    );
  }

  Widget _estrutura(BuildContext context, bool isDesktop) {
    final filtrosVisiveis =
        EstadoTopo.filtrosVisiveis.valor ?? buscaComecaOculta;
    final abrirBuscaTopo = filtrosVisiveis ? null : onAbrirBusca;
    final escuro = EstadoTopo.fundoEscuro.valor ?? false;
    final tema = Theme.of(context);
    // Sobre a seção azul-escura: contorno e ícones em branco.
    final temaTopo = escuro
        ? tema.copyWith(
            iconTheme: tema.iconTheme.copyWith(color: AppColors.onPrimary),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.onPrimary,
                side: const BorderSide(color: AppColors.onPrimary),
              ).merge(tema.outlinedButtonTheme.style),
            ),
          )
        : tema;
    void abrirInicio() => context.go(homePath);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: escuro ? AppColors.navy : null,
        foregroundColor: escuro ? AppColors.onPrimary : null,
        automaticallyImplyLeading: false,
        excludeHeaderSemantics: true,
        toolbarHeight: _alturaTopo,
        titleSpacing: isDesktop ? AppSpacing.xl : 0,
        title: Theme(
          data: temaTopo,
          child: CustomMultiChildLayout(
            delegate: _LayoutTopo(),
            children: [
              LayoutId(
                id: _ParteTopo.logo,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isDesktop)
                      SizedBox(
                        width: kToolbarHeight,
                        child: Builder(
                          builder: (menuContext) => IconButton(
                            key: const Key('menu-button'),
                            icon: const Icon(Icons.menu),
                            tooltip: 'Menu',
                            onPressed: () =>
                                Scaffold.of(menuContext).openDrawer(),
                          ),
                        ),
                      ),
                    Semantics(
                      container: true,
                      label: 'BateBola',
                      button: true,
                      onTap: abrirInicio,
                      excludeSemantics: true,
                      child: InkWell(
                        key: const Key('logo'),
                        customBorder: const StadiumBorder(),
                        onTap: abrirInicio,
                        child: AppLogo(
                          size: isDesktop ? 46 : 40,
                          bolaInclinada: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (abrirBuscaTopo case final abrirBusca?)
                LayoutId(
                  id: _ParteTopo.busca,
                  child: LayoutBuilder(
                    builder: (context, constraints) => constraints.maxWidth == 0
                        ? const SizedBox.shrink()
                        : _BuscaTopo(dica: dicaBusca, onTap: abrirBusca),
                  ),
                ),
              LayoutId(
                id: _ParteTopo.acoes,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isDesktop)
                      ...?acoesCompactas
                    else if (acoes case final acoes?) ...[
                      for (var i = 0; i < acoes.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.sm),
                        acoes[i],
                      ],
                    ] else ...[
                      for (final item in items)
                        _TopNavButton(
                          item: item,
                          selected: _isSelected(item),
                          onPressed: () => context.go(item.path),
                        ),
                      if (onSair != null)
                        TextButton.icon(
                          key: const Key('sair'),
                          onPressed: onSair,
                          icon: const Icon(Icons.logout),
                          label: const Text('Sair'),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      drawer: isDesktop
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    for (final item in items)
                      ListTile(
                        key: ValueKey('drawer:${item.path}'),
                        leading: Icon(item.icon),
                        title: Text(item.label),
                        selected: _isSelected(item),
                        onTap: () {
                          Navigator.of(context).pop();
                          final navegar = onNavegar;
                          if (navegar == null) {
                            context.go(item.path);
                          } else {
                            navegar(item.path);
                          }
                        },
                      ),
                    if (onSair != null)
                      ListTile(
                        key: const Key('drawer:sair'),
                        leading: const Icon(Icons.logout),
                        title: const Text('Sair'),
                        onTap: () {
                          Navigator.of(context).pop();
                          onSair!();
                        },
                      ),
                  ],
                ),
              ),
            ),
      body: child,
      bottomNavigationBar: mostrarVersao ? const _RodapeVersao() : null,
    );
  }
}

enum _ParteTopo { logo, busca, acoes }

class _LayoutTopo extends MultiChildLayoutDelegate {
  static const _larguraBusca = 675.0;
  static const _larguraMinimaBusca = 112.0;

  @override
  Size getSize(BoxConstraints constraints) =>
      Size(constraints.maxWidth, _alturaTopo);

  @override
  void performLayout(Size size) {
    final limites = BoxConstraints.loose(size);
    final logo = layoutChild(_ParteTopo.logo, limites);
    final acoes = layoutChild(_ParteTopo.acoes, limites);
    positionChild(_ParteTopo.logo, Offset(0, (size.height - logo.height) / 2));
    positionChild(
      _ParteTopo.acoes,
      Offset(size.width - acoes.width, (size.height - acoes.height) / 2),
    );

    if (hasChild(_ParteTopo.busca)) {
      // Reserva o mesmo espaço nos dois lados para manter o centro fixo.
      final margem = math.max(logo.width, acoes.width) + AppSpacing.sm;
      final livre = size.width - margem * 2;
      final largura = livre < _larguraMinimaBusca
          ? 0.0
          : math.min(_larguraBusca, livre);
      final busca = layoutChild(
        _ParteTopo.busca,
        BoxConstraints.tightFor(width: largura).enforce(limites),
      );
      positionChild(
        _ParteTopo.busca,
        Offset(
          (size.width - busca.width) / 2,
          (size.height - busca.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_LayoutTopo oldDelegate) => false;
}

/// Campo de busca do topo (Figma: "Buscar por quadras ou pessoas..."). Tem
/// cara de campo, mas é um botão: abre o modal de busca.
class _BuscaTopo extends StatelessWidget {
  const _BuscaTopo({required this.dica, required this.onTap});

  final String dica;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: dica,
      excludeSemantics: true,
      child: InkWell(
        key: const Key('busca-topo'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        child: InputDecorator(
          isEmpty: true,
          decoration: InputDecoration(
            hintText: dica,
            suffixIcon: const Icon(Icons.search, size: 20),
          ),
          child: const SizedBox.shrink(),
        ),
      ),
    );
  }
}

class _TopNavButton extends StatelessWidget {
  const _TopNavButton({
    required this.item,
    required this.selected,
    required this.onPressed,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: ValueKey('nav:${item.path}'),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: selected ? AppColors.primary : AppColors.textSecondary,
        textStyle: AppTypography.textTheme.labelLarge?.copyWith(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      child: Text(item.label),
    );
  }
}

/// Rodapé com a versão publicada, para saber o que está no ar.
class _RodapeVersao extends StatelessWidget {
  const _RodapeVersao();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          rotuloVersao(),
          key: const Key('rodape-versao'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

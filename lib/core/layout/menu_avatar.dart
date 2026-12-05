import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'responsive_scaffold.dart';

/// Avatar do topo da área do proprietário (Figma P01 "Menu do avatar"): ao
/// tocar, abre o menu com o nome e o e-mail da conta, os atalhos do painel e
/// "Sair da conta".
class MenuAvatar extends StatelessWidget {
  const MenuAvatar({
    super.key,
    required this.itens,
    required this.onSair,
    this.nome,
    this.email,
  });

  final List<NavItem> itens;
  final VoidCallback onSair;

  /// Nome mostrado no topo do menu (o nome do espaço); sem ele, "Minha conta".
  final String? nome;
  final String? email;

  static const _sair = '__sair__';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final email = this.email;

    return PopupMenuButton<String>(
      key: const Key('avatar'),
      tooltip: 'Menu da conta',
      offset: const Offset(0, 56),
      color: AppColors.background,
      elevation: 6,
      constraints: const BoxConstraints(minWidth: 240, maxWidth: 280),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      onSelected: (valor) {
        if (valor == _sair) {
          onSair();
        } else {
          context.go(valor);
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nome ?? 'Minha conta',
                style: text.titleLarge?.copyWith(color: AppColors.textStrong),
              ),
              if (email != null)
                Text(
                  email,
                  key: const Key('avatar-email'),
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        for (final item in itens)
          PopupMenuItem<String>(
            key: ValueKey('menu:${item.path}'),
            value: item.path,
            child: _Linha(icone: item.icon, rotulo: item.label),
          ),
        const PopupMenuItem<String>(
          key: Key('sair'),
          value: _sair,
          child: _Linha(icone: Icons.logout, rotulo: 'Sair da conta'),
        ),
      ],
      child: const CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.onPrimary,
        child: Icon(Icons.person_outline, size: 22),
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.icone, required this.rotulo});

  final IconData icone;
  final String rotulo;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icone, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.smd),
        Flexible(
          child: Text(rotulo, style: Theme.of(context).textTheme.bodyLarge),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'animacao_modal.dart';

/// Quem abriu o "Meu perfil".
enum TipoPerfil { proprietario, jogador }

/// Abre a modal "Meu perfil", a mesma para o proprietário e para o jogador.
///
/// Por enquanto mostra só os dados da conta: o design definitivo ainda será
/// enviado, e o conteúdo entra aqui sem mudar quem chama.
Future<void> mostrarMeuPerfil(
  BuildContext context, {
  required TipoPerfil tipo,
  required String nome,
  List<String> detalhes = const [],
}) => mostrarModalAnimado<void>(
  context,
  builder: (_) => ModalMeuPerfil(tipo: tipo, nome: nome, detalhes: detalhes),
);

class ModalMeuPerfil extends StatelessWidget {
  const ModalMeuPerfil({
    super.key,
    required this.tipo,
    required this.nome,
    this.detalhes = const [],
  });

  final TipoPerfil tipo;
  final String nome;

  /// Linhas embaixo do nome: e-mail, telefone...
  final List<String> detalhes;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final inicial = nome.trim().isEmpty
        ? null
        : nome.trim().characters.first.toUpperCase();

    return Dialog(
      key: const Key('modal-meu-perfil'),
      insetPadding: const EdgeInsets.all(AppSpacing.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 436),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Meu perfil', style: texto.titleLarge)),
                  IconButton(
                    key: const Key('fechar-meu-perfil'),
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.secondary,
                  foregroundColor: AppColors.onPrimary,
                  child: inicial == null
                      ? const Icon(Icons.person_outline, size: 36)
                      : Text(inicial, style: const TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                nome,
                key: const Key('meu-perfil-nome'),
                textAlign: TextAlign.center,
                style: texto.titleLarge,
              ),
              for (final linha in detalhes)
                Text(
                  linha,
                  textAlign: TextAlign.center,
                  style: texto.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Text(
                  tipo == TipoPerfil.proprietario
                      ? 'Conta de proprietário'
                      : 'Conta de jogador',
                  key: const Key('meu-perfil-tipo'),
                  style: texto.labelMedium?.copyWith(color: AppColors.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Em breve você poderá ver e editar seus dados por aqui.',
                textAlign: TextAlign.center,
                style: texto.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

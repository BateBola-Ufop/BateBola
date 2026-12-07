import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/animacao_modal.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/cadastro_de_quadras.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/cartao_minha_quadra.dart';

/// "Minhas quadras" (T20, T22; Figma P09 e P22): as quadras do proprietário
/// em cartões, publicadas ou desativadas, com editar, horários e
/// desativar/ativar.
class PainelQuadrasPage extends StatefulWidget {
  const PainelQuadrasPage({super.key});

  @override
  State<PainelQuadrasPage> createState() => _PainelQuadrasPageState();
}

class _PainelQuadrasPageState extends State<PainelQuadrasPage> {
  late Future<List<Quadra>> _quadras;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    _quadras = QuadrasRepositorio.atual.todas();
  }

  Future<void> _desativar(Quadra quadra) async {
    final confirmou = await confirmarDesativacao(context, quadra.nome);
    if (!confirmou || !mounted) return;
    if (await _alterarSituacao(quadra, ativa: false) && mounted) {
      context.go(AppRoutes.resultadoDaQuadra(quadra.id, 'desativada'));
    }
  }

  Future<void> _ativar(Quadra quadra) async {
    if (!await _alterarSituacao(quadra, ativa: true) || !mounted) return;
    mostrarToast(
      context,
      titulo: 'Quadra ativada',
      mensagem: '${quadra.nome} voltou a aparecer para os jogadores.',
    );
    setState(_carregar);
  }

  Future<bool> _alterarSituacao(Quadra quadra, {required bool ativa}) async {
    try {
      await QuadrasRepositorio.atual.alterarSituacao(
        id: quadra.id,
        ativa: ativa,
      );
      return true;
    } catch (erro) {
      if (mounted) {
        mostrarToast(
          context,
          tipo: TipoToast.erro,
          titulo: 'Não foi possível alterar a quadra',
          mensagem: erro is QuadraSemAcessoException
              ? erro.mensagem
              : 'Tente de novo em instantes.',
        );
        setState(_carregar);
      }
      return false;
    }
  }

  Future<void> _confirmarRemocao(Quadra quadra) async {
    final repositorio = QuadrasRepositorio.atual;
    late final int reservasFuturas;
    try {
      reservasFuturas = await repositorio.contarReservasFuturas(id: quadra.id);
    } catch (_) {
      if (!mounted) return;
      mostrarToast(
        context,
        tipo: TipoToast.erro,
        titulo: 'Não foi possível verificar os agendamentos futuros',
        mensagem: 'Tente de novo em instantes.',
      );
      return;
    }

    if (!mounted) return;
    final quantidade = reservasFuturas == 1
        ? '1 agendamento futuro'
        : '$reservasFuturas agendamentos futuros';
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover quadra?'),
        content: Text(
          reservasFuturas == 0
              ? 'A quadra será removida das listas. O histórico de '
                    'agendamentos será preservado. Deseja continuar?'
              : 'Esta quadra tem $quantidade. Ela será removida das listas, '
                    'mas os agendamentos serão preservados. Deseja continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            key: const ValueKey('confirmar-remocao-quadra'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmou != true) return;

    try {
      await repositorio.remover(id: quadra.id);
    } catch (erro) {
      if (!mounted) return;
      mostrarToast(
        context,
        tipo: TipoToast.erro,
        titulo: 'Não foi possível remover a quadra',
        mensagem: erro is QuadraSemAcessoException
            ? erro.mensagem
            : 'Tente de novo em instantes.',
      );
      return;
    }

    // Se foi a última quadra, o atalho "Gerenciar Quadras" some do cabeçalho.
    CadastroDeQuadras.atual.atualizar();
    if (!mounted) return;
    setState(_carregar);
    mostrarToast(
      context,
      titulo: 'Quadra removida com sucesso',
      mensagem: 'O histórico de agendamentos foi preservado.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: FutureBuilder<List<Quadra>>(
        future: _quadras,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView(message: 'Carregando quadras...');
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Não foi possível carregar as quadras.',
              onRetry: () => setState(_carregar),
            );
          }
          final quadras = snapshot.data ?? const <Quadra>[];
          if (quadras.isEmpty) return const _PrimeiroAnuncio();
          return _lista(context, quadras);
        },
      ),
    );
  }

  Widget _lista(BuildContext context, List<Quadra> quadras) {
    final text = Theme.of(context).textTheme;
    final publicadas = quadras.where((q) => q.ativa).length;
    final desativadas = quadras.length - publicadas;
    final contagem = [
      publicadas == 1 ? '1 quadra publicada' : '$publicadas quadras publicadas',
      if (desativadas > 0)
        desativadas == 1 ? '1 desativada' : '$desativadas desativadas',
    ].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina(
          titulo: 'Minhas quadras',
          subtitulo:
              'Gerencie os anúncios e os horários disponíveis para os '
              'jogadores.',
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Text(
                contagem,
                key: const Key('contagem-quadras'),
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              FilledButton(
                key: const ValueKey('nova-quadra'),
                style: estiloPrincipalCompacto,
                onPressed: () => context.go(AppRoutes.proprietarioQuadraNova),
                child: const Text('Anunciar minha quadra'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            final colunas = constraints.maxWidth >= 760 ? 2 : 1;
            final largura =
                (constraints.maxWidth - AppSpacing.lg * (colunas - 1)) /
                colunas;
            return Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.lg,
              children: [
                for (final quadra in quadras)
                  SizedBox(
                    width: largura,
                    child: CartaoMinhaQuadra(
                      quadra: quadra,
                      onEditar: () =>
                          context.go(AppRoutes.editarQuadra(quadra.id)),
                      onAlterarSituacao: () =>
                          quadra.ativa ? _desativar(quadra) : _ativar(quadra),
                      onExcluir: () => _confirmarRemocao(quadra),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Estado vazio: o proprietário ainda não anunciou nenhuma quadra (P22).
class _PrimeiroAnuncio extends StatelessWidget {
  const _PrimeiroAnuncio();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TituloPagina(
          titulo: 'Vamos colocar sua quadra em jogo?',
          subtitulo:
              'Anuncie seu espaço e acompanhe as reservas pelo seu '
              'perfil.',
        ),
        const SizedBox(height: AppSpacing.lg),
        CartaoContorno(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.sports_tennis,
                size: 32,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Você ainda não anunciou uma quadra',
                style: text.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Crie seu primeiro anúncio para disponibilizar horários aos '
                'jogadores.',
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey('nova-quadra'),
                style: estiloPrincipalCompacto,
                onPressed: () => context.go(AppRoutes.proprietarioQuadraNova),
                child: const Text('Anunciar minha quadra'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Desativar esta quadra?" (Figma P16). Devolve `true` se a pessoa
/// confirmar.
Future<bool> confirmarDesativacao(BuildContext context, String nome) async {
  final confirmou = await mostrarModalAnimado<bool>(
    context,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return Dialog(
        key: const Key('confirmar-desativacao'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Desativar esta quadra?',
                  style: text.headlineMedium?.copyWith(fontSize: 28),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '$nome deixará de aparecer para novas reservas. O histórico '
                  'das locações continuará disponível nos relatórios.',
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: [
                    OutlinedButton(
                      key: const Key('manter-publicada'),
                      style: estiloContornoMedio,
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Manter publicada'),
                    ),
                    FilledButton(
                      key: const Key('confirmar-desativar'),
                      style: estiloPrincipalCompacto,
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Desativar quadra'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return confirmou ?? false;
}

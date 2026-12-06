import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../quadras/domain/quadra.dart' show semAcentos;

/// Uma opção do [SeletorPesquisavel]: o [valor] guardado e o [rotulo] na tela.
class OpcaoSeletor<T> {
  const OpcaoSeletor(this.valor, this.rotulo);

  final T valor;
  final String rotulo;
}

/// Seletor com busca (Figma "Input w select"): um campo com o item escolhido
/// e uma seta; ao abrir, um painel da mesma largura, logo abaixo, com
/// "Buscar por nome" no topo e as opções embaixo, cada uma com o indicador
/// quadrado à esquerda. A busca ignora maiúsculas e acentos e acha trechos
/// do nome. Escolha única: tocar numa opção fecha o painel.
class SeletorPesquisavel<T> extends StatefulWidget {
  const SeletorPesquisavel({
    super.key,
    required this.opcoes,
    required this.valor,
    required this.onChanged,
    this.dica = 'Selecione',
    this.dicaBusca = 'Buscar por nome',
    this.semResultado = 'Nenhuma opção encontrada',
  });

  final List<OpcaoSeletor<T>> opcoes;
  final T valor;
  final ValueChanged<T> onChanged;

  /// Texto do campo quando o valor não está entre as opções.
  final String dica;
  final String dicaBusca;
  final String semResultado;

  /// Altura do campo de busca e de cada opção (Figma: 44).
  static const alturaLinha = 44.0;

  /// Opções visíveis antes de rolar.
  static const linhasVisiveis = 5;

  @override
  State<SeletorPesquisavel<T>> createState() => _SeletorPesquisavelState<T>();
}

class _SeletorPesquisavelState<T> extends State<SeletorPesquisavel<T>> {
  final _painel = OverlayPortalController();
  final _ligacao = LayerLink();
  final _busca = TextEditingController();
  final _focoBusca = FocusNode();
  final _grupo = Object();

  double _largura = 0;

  bool get _aberto => _painel.isShowing;

  @override
  void dispose() {
    _busca.dispose();
    _focoBusca.dispose();
    super.dispose();
  }

  void _abrir() {
    _busca.clear();
    setState(_painel.show);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _aberto) _focoBusca.requestFocus();
    });
  }

  void _fechar() {
    if (!_aberto) return;
    setState(_painel.hide);
  }

  void _escolher(T valor) {
    _fechar();
    widget.onChanged(valor);
  }

  List<OpcaoSeletor<T>> get _filtradas {
    final termo = semAcentos(_busca.text.trim());
    if (termo.isEmpty) return widget.opcoes;
    return [
      for (final opcao in widget.opcoes)
        if (semAcentos(opcao.rotulo).contains(termo)) opcao,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final escolhida = widget.opcoes
        .where((o) => o.valor == widget.valor)
        .firstOrNull;

    final campo = InkWell(
      key: const Key('seletor-campo'),
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      onTap: _aberto ? _fechar : _abrir,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: _aberto ? AppColors.primary : AppColors.divider,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                escolhida?.rotulo ?? widget.dica,
                key: const Key('seletor-valor'),
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge?.copyWith(
                  color: escolhida == null
                      ? AppColors.textHint
                      : AppColors.textPrimary,
                ),
              ),
            ),
            Icon(
              _aberto ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
              color: AppColors.primary,
            ),
          ],
        ),
      ),
    );

    return TapRegion(
      groupId: _grupo,
      onTapOutside: (_) => _fechar(),
      child: CompositedTransformTarget(
        link: _ligacao,
        child: OverlayPortal(
          controller: _painel,
          overlayChildBuilder: (context) => CompositedTransformFollower(
            link: _ligacao,
            targetAnchor: Alignment.bottomLeft,
            offset: const Offset(0, AppSpacing.xs),
            child: Align(
              alignment: Alignment.topLeft,
              child: TapRegion(
                groupId: _grupo,
                child: SizedBox(width: _largura, child: _conteudoPainel()),
              ),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _largura = constraints.maxWidth;
              return campo;
            },
          ),
        ),
      ),
    );
  }

  Widget _conteudoPainel() {
    final text = Theme.of(context).textTheme;
    return Material(
      key: const Key('seletor-painel'),
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: StatefulBuilder(
          builder: (context, atualizar) {
            final opcoes = _filtradas;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: SeletorPesquisavel.alturaLinha,
                  child: TextField(
                    key: const Key('seletor-busca'),
                    controller: _busca,
                    focusNode: _focoBusca,
                    onChanged: (_) => atualizar(() {}),
                    textAlignVertical: TextAlignVertical.center,
                    decoration: InputDecoration(
                      hintText: widget.dicaBusca,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      suffixIcon: const Icon(Icons.search),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (opcoes.isEmpty)
                  SizedBox(
                    height: SeletorPesquisavel.alturaLinha,
                    child: Center(
                      child: Text(
                        widget.semResultado,
                        key: const Key('seletor-sem-resultado'),
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxHeight:
                          SeletorPesquisavel.alturaLinha *
                          SeletorPesquisavel.linhasVisiveis,
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [for (final opcao in opcoes) _linha(opcao)],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _linha(OpcaoSeletor<T> opcao) {
    final marcada = opcao.valor == widget.valor;
    return Semantics(
      selected: marcada,
      button: true,
      child: InkWell(
        key: ValueKey('seletor-opcao:${opcao.rotulo}'),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        onTap: () => _escolher(opcao.valor),
        child: SizedBox(
          height: SeletorPesquisavel.alturaLinha,
          child: Row(
            children: [
              const SizedBox(width: AppSpacing.md),
              // Indicador quadrado do Figma: marcado na opção atual.
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: marcada ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: marcada ? AppColors.primary : AppColors.divider,
                  ),
                ),
                child: marcada
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  opcao.rotulo,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

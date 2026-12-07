import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/animacao_modal.dart';
import 'busca_local.dart';
import 'filtros_data.dart';

/// Busca escolhida no modal: nome, cidade ou estado e data (opcional).
typedef BuscaQuadras = ({String texto, String local, DateTime? data});

/// Abre o "Modal de busca" do Figma logo abaixo do topo: cidade ou estado,
/// nome do estabelecimento, "Usar minha localização", data, atalhos
/// Hoje/Amanhã e o botão Buscar.
///
/// Devolve `null` se a pessoa fechar sem buscar.
Future<BuscaQuadras?> mostrarModalBusca(
  BuildContext context, {
  required DateTime hoje,
}) {
  return mostrarModalAnimado<BuscaQuadras>(
    context,
    entrada: EntradaModal.topo,
    barrierLabel: 'Fechar busca',
    barrierColor: Colors.black26,
    builder: (context) => _ModalBusca(hoje: hoje),
  );
}

class _ModalBusca extends StatefulWidget {
  const _ModalBusca({required this.hoje});

  final DateTime hoje;

  @override
  State<_ModalBusca> createState() => _ModalBuscaState();
}

class _ModalBuscaState extends State<_ModalBusca> {
  final _texto = TextEditingController();
  final _local = TextEditingController();
  final _focoLocal = FocusNode();
  DateTime? _data;

  @override
  void dispose() {
    _texto.dispose();
    _local.dispose();
    _focoLocal.dispose();
    super.dispose();
  }

  void _buscar() => Navigator.of(context)
      .pop((texto: _texto.text.trim(), local: _local.text.trim(), data: _data));

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final estreito = largura < Breakpoints.desktop;

    final botao = FilledButton.icon(
      key: const Key('buscar-modal'),
      onPressed: _buscar,
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      icon: const Icon(Icons.search, size: 18),
      label: const Text('Buscar'),
    );
    final campoData = CampoData(
      chave: const Key('data-modal'),
      data: _data,
      hoje: widget.hoje,
      largura: estreito ? double.infinity : 180,
      onData: (data) => setState(() => _data = data),
    );
    final campoLocal = CampoLocal(
      key: const Key('local-modal'),
      controller: _local,
      focusNode: _focoLocal,
      onSubmitted: (_) => _buscar(),
    );
    final campoNome = TextField(
      key: const Key('busca-modal'),
      controller: _texto,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _buscar(),
      decoration: const InputDecoration(
        hintText: 'Buscar por nome',
        suffixIcon: Icon(Icons.search, size: 20),
      ),
    );
    final atalhos = AtalhosData(
      hoje: widget.hoje,
      data: _data,
      expandir: true,
      onData: (data) => setState(() => _data = data),
    );

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        // Logo abaixo do topo (72 px), como no Figma.
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          72 + AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 675),
          child: Material(
            key: const Key('modal-busca'),
            color: AppColors.background,
            elevation: 8,
            shadowColor: Colors.black26,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (estreito) ...[
                    campoLocal,
                    const SizedBox(height: AppSpacing.sm),
                    campoNome,
                  ] else
                    Row(
                      children: [
                        Expanded(flex: 281, child: campoLocal),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(flex: 338, child: campoNome),
                      ],
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  // No modal, a cidade só preenche o campo; a busca vai com "Buscar".
                  LinkUsarLocalizacao(
                    campoLocal: _focoLocal,
                    controller: _local,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (estreito) ...[
                    atalhos,
                    const SizedBox(height: AppSpacing.sm),
                    campoData,
                    const SizedBox(height: AppSpacing.sm),
                    botao,
                  ] else
                    Row(
                      children: [
                        campoData,
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: atalhos),
                        const SizedBox(width: AppSpacing.sm),
                        botao,
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

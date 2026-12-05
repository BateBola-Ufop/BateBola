import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../data/quadras_repositorio.dart';
import '../../domain/quadra.dart';
import '../widgets/editor_janelas.dart';
import '../widgets/quadra_carregada.dart';

/// "Disponibilidade da quadra" (T23; Figma P11): dias e horários de
/// funcionamento de uma quadra já publicada.
class DisponibilidadePage extends StatelessWidget {
  const DisponibilidadePage({super.key, required this.quadraId});

  final String quadraId;

  @override
  Widget build(BuildContext context) {
    return QuadraCarregada(
      quadraId: quadraId,
      builder: (context, quadra) => _Editor(quadra: quadra),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor({required this.quadra});

  final Quadra quadra;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final List<(int, int)?> _janelas = janelasDaQuadra(widget.quadra);
  String? _erro;
  bool _salvando = false;

  Future<void> _salvar() async {
    final erro = validarJanelas(_janelas);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await QuadrasRepositorio.atual.editar(
        id: widget.quadra.id,
        nome: widget.quadra.nome,
        descricao: widget.quadra.descricao,
        janelas: janelasDoEditor(_janelas),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = 'Não foi possível salvar os horários. Tente de novo.';
      });
      return;
    }
    if (!mounted) return;
    context.go(AppRoutes.resultadoDaQuadra(widget.quadra.id, 'salva'));
  }

  @override
  Widget build(BuildContext context) {
    final erro = _erro;
    final fechados = [
      for (final dia in ordemDosDias)
        if (_janelas[dia] == null) diasDaSemana[dia],
    ];

    final editor = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EditorJanelas(
          janelas: _janelas,
          onChanged: (dia, faixa) => setState(() {
            _janelas[dia] = faixa;
            _erro = null;
          }),
        ),
        if (fechados.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          CaixaInfo(
            titulo: fechados.length == 7
                ? 'Todos os dias fechados'
                : '${fechados.join(', ')} · fechado',
            texto: 'Nenhum horário disponível para reserva nesse dia.',
          ),
        ],
        if (erro != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            erro,
            key: const Key('erro-horarios'),
            style: const TextStyle(color: AppColors.required),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            TextButton(
              key: const Key('voltar'),
              onPressed: _salvando
                  ? null
                  : () => context.go(AppRoutes.proprietarioQuadras),
              child: const Text('Voltar'),
            ),
            FilledButton(
              key: const Key('salvar-horarios'),
              style: estiloPrincipalCompacto,
              onPressed: _salvando ? null : _salvar,
              child: Text(_salvando ? 'Salvando...' : 'Salvar horários'),
            ),
          ],
        ),
      ],
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TituloPagina(
            titulo: 'Disponibilidade da quadra',
            subtitulo: widget.quadra.nome,
          ),
          const SizedBox(height: AppSpacing.lg),
          DuasColunas(
            flexEsquerda: 2,
            flexDireita: 1,
            larguraMinima: 960,
            esquerda: editor,
            direita: const Column(
              children: [
                CaixaInfo(
                  titulo: 'Reservas de 1 hora',
                  texto:
                      'Disponibilize apenas horários inteiros dentro do '
                      'período de funcionamento.',
                ),
                SizedBox(height: AppSpacing.md),
                CaixaInfo(
                  titulo: 'Reservas já realizadas',
                  texto:
                      'Confira os agendamentos existentes antes de reduzir os '
                      'horários de funcionamento. Reservas feitas não são '
                      'canceladas.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

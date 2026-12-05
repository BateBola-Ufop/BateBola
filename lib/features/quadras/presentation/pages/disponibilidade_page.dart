import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/utils/datas.dart';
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
  late Future<List<DateTime>> _datasBloqueadas;
  bool _alterandoBloqueio = false;

  @override
  void initState() {
    super.initState();
    _carregarDatasBloqueadas();
  }

  void _carregarDatasBloqueadas() {
    _datasBloqueadas = QuadrasRepositorio.atual.datasBloqueadas(
      widget.quadra.id,
    );
  }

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

  Future<void> _bloquearData() async {
    final hoje = hojeEmBrasilia();
    final data = await showDatePicker(
      context: context,
      initialDate: hoje,
      firstDate: hoje,
      lastDate: DateTime(2100),
      helpText: 'Selecione a data para bloquear',
      cancelText: 'Cancelar',
      confirmText: 'Continuar',
    );
    if (data == null || !mounted) return;

    final List<DateTime> jaBloqueada;
    try {
      jaBloqueada = await _datasBloqueadas;
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível verificar as datas bloqueadas.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    if (jaBloqueada.any(
      (existente) =>
          existente.year == data.year &&
          existente.month == data.month &&
          existente.day == data.day,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Essa data já está bloqueada.')),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bloquear esta data?'),
        content: const Text(
          'A quadra não aparecerá para novas reservas nessa data. '
          'As reservas já realizadas serão mantidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmar-bloqueio-data'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bloquear data'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _alterandoBloqueio = true);
    try {
      await QuadrasRepositorio.atual.bloquearData(
        quadraId: widget.quadra.id,
        data: data,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _alterandoBloqueio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível bloquear a data.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _alterandoBloqueio = false;
      _carregarDatasBloqueadas();
    });
  }

  Future<void> _desbloquearData(DateTime data) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Liberar esta data?'),
        content: const Text(
          'Novas reservas voltarão a ser permitidas. '
          'As reservas já realizadas serão mantidas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: Key('confirmar-liberacao-data:${Datas.iso(data)}'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Liberar data'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _alterandoBloqueio = true);
    try {
      await QuadrasRepositorio.atual.desbloquearData(
        quadraId: widget.quadra.id,
        data: data,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _alterandoBloqueio = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível liberar a data.')),
      );
      return;
    }
    if (!mounted) return;
    setState(() {
      _alterandoBloqueio = false;
      _carregarDatasBloqueadas();
    });
  }

  Widget _gerenciarDatasBloqueadas() {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            Text('Datas bloqueadas', style: text.titleLarge),
            OutlinedButton.icon(
              key: const Key('bloquear-data'),
              onPressed: _alterandoBloqueio ? null : _bloquearData,
              icon: const Icon(Icons.event_busy),
              label: const Text('Bloquear uma data'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'As reservas existentes são mantidas; o bloqueio impede apenas '
          'novas reservas.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.sm),
        FutureBuilder<List<DateTime>>(
          future: _datasBloqueadas,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text(
                'Não foi possível carregar as datas bloqueadas.',
              );
            }
            if (!snapshot.hasData) {
              return const LinearProgressIndicator();
            }
            if (snapshot.data!.isEmpty) {
              return const Text('Nenhuma data bloqueada.');
            }
            return Column(
              children: [
                for (final data in snapshot.data!)
                  ListTile(
                    key: ValueKey('data-bloqueada:${Datas.iso(data)}'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_busy),
                    title: Text(Datas.diaPorExtensoComAno(data)),
                    trailing: IconButton(
                      key: Key('liberar-data:${Datas.iso(data)}'),
                      tooltip: 'Liberar data',
                      onPressed: _alterandoBloqueio
                          ? null
                          : () => _desbloquearData(data),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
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
          const SizedBox(height: AppSpacing.xl),
          _gerenciarDatasBloqueadas(),
        ],
      ),
    );
  }
}

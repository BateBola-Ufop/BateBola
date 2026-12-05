import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamento_repositorio.dart';
import '../../domain/reserva.dart';

/// Horários livres de uma quadra em uma data.
class HorariosPage extends StatefulWidget {
  const HorariosPage({super.key, required this.quadraId, this.dataInicial});

  final String quadraId;

  /// Data mostrada ao abrir. Padrão: o primeiro dia com horários livres.
  final DateTime? dataInicial;

  @override
  State<HorariosPage> createState() => _HorariosPageState();
}

class _HorariosPageState extends State<HorariosPage> {
  AgendamentoRepositorio get _repositorio => AgendamentoRepositorio.atual;

  /// Quadra e data inicial; resolvidos uma vez ao abrir a página.
  late Future<(Quadra?, DateTime)> _abertura;
  Quadra? _quadra;
  DateTime? _data;
  Future<List<int>>? _horarios;

  @override
  void initState() {
    super.initState();
    _abertura = _abrir();
  }

  Future<(Quadra?, DateTime)> _abrir() async {
    final hoje = _repositorio.hoje();
    final quadra = await _repositorio.buscarQuadra(widget.quadraId);
    // A data pode vir da URL: fora do período de agendamento, é ignorada.
    final pedida = widget.dataInicial;
    final ultimo = hoje.add(
      const Duration(days: AgendamentoRepositorio.horizonteDias),
    );
    final valida =
        pedida != null && !pedida.isBefore(hoje) && !pedida.isAfter(ultimo);
    final data =
        (valida ? pedida : null) ??
        (quadra == null
            ? hoje
            : await _repositorio.primeiroDiaComHorarios(quadra, hoje));
    _quadra = quadra;
    _data = data;
    _horarios = null;
    return (quadra, data);
  }

  void _carregar() {
    final quadra = _quadra;
    final data = _data;
    if (quadra == null || data == null) {
      _horarios = null;
      return;
    }
    _horarios = _repositorio.buscarHorariosLivres(quadra, data);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Quadra?, DateTime)>(
      future: _abertura,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const PageBody(
            child: LoadingView(message: 'Carregando horários...'),
          );
        }
        if (snapshot.hasError) {
          return PageBody(
            child: ErrorView(
              message: 'Não foi possível carregar a quadra.',
              onRetry: () => setState(() => _abertura = _abrir()),
            ),
          );
        }
        final quadra = _quadra;
        if (quadra == null) {
          return EmptyView(
            message: 'Quadra não encontrada.',
            icon: Icons.search_off,
            action: AppSecondaryButton(
              label: 'Ver quadras',
              onPressed: () => context.go(AppRoutes.quadras),
            ),
          );
        }
        // A busca dos horários começa aqui, com o FutureBuilder já pronto para
        // receber um possível erro.
        if (_horarios == null) _carregar();
        return _conteudo(context, quadra, _data!);
      },
    );
  }

  Widget _conteudo(BuildContext context, Quadra quadra, DateTime data) {
    final text = Theme.of(context).textTheme;
    final hoje = _repositorio.hoje();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.quadras),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar às quadras'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            quadra.nome,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (quadra.descricao.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(quadra.descricao, style: text.bodyLarge),
          ],
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: 320,
            child: AppDateField(
              value: data,
              isRequired: false,
              firstDate: hoje,
              lastDate: hoje.add(
                const Duration(days: AgendamentoRepositorio.horizonteDias),
              ),
              onChanged: (novaData) => setState(() {
                _data = novaData;
                _carregar();
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Horários livres',
            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cada horário dura 1 hora. Dá para agendar até '
            '${AgendamentoRepositorio.horizonteDias} dias à frente.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          FutureBuilder<List<int>>(
            future: _horarios,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando horários...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar os horários.',
                  onRetry: () => setState(_carregar),
                );
              }

              final horarios = snapshot.data ?? const <int>[];
              if (horarios.isEmpty) {
                return Text(
                  'Não há horários livres nesta data. Escolha outra data.',
                  style: text.bodyLarge,
                );
              }

              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final hora in horarios)
                    _HorarioButton(
                      hora: hora,
                      onPressed: () => context.go(
                        AppRoutes.reserva,
                        extra: HorarioEscolhido(
                          quadra: quadra,
                          data: data,
                          hora: hora,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HorarioButton extends StatelessWidget {
  const _HorarioButton({required this.hora, required this.onPressed});

  final int hora;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: ValueKey('hora-$hora'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
      child: Text(rotuloInicio(hora)),
    );
  }
}

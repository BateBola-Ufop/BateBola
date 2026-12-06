import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamentos_proprietario.dart';
import '../widgets/filtro_quadra.dart';
import '../widgets/tabela_reservas.dart';

/// "Agendamentos" (T31, RF10; Figma P12 e P17): as reservas de um dia, com
/// filtro por data e por quadra.
class AgendamentosPage extends StatefulWidget {
  const AgendamentosPage({super.key, this.dataInicial});

  /// Data mostrada ao abrir. Padrão: hoje, no horário de Brasília.
  final DateTime? dataInicial;

  @override
  State<AgendamentosPage> createState() => _AgendamentosPageState();
}

class _AgendamentosPageState extends State<AgendamentosPage> {
  AgendamentosProprietario get _dados => AgendamentosProprietario.atual;

  final DateTime _hoje = hojeEmBrasilia();
  late final DateTime _dataPadrao = widget.dataInicial ?? _hoje;

  /// Filtros escolhidos nos campos (valem ao tocar em "Aplicar filtros").
  late DateTime _dataEscolhida = _dataPadrao;
  String? _quadraEscolhida;

  /// Filtros da lista mostrada.
  late DateTime _data = _dataPadrao;
  String? _quadraId;

  /// Muda a cada "Limpar", para os campos voltarem ao valor padrão.
  int _limpezas = 0;

  late final Future<List<Quadra>> _quadras = _dados.buscarQuadras();
  late Future<List<Reserva>> _reservas;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    _reservas = _dados.buscarReservas(
      de: _data,
      ate: _data,
      quadraId: _quadraId,
    );
  }

  void _aplicar() => setState(() {
    _data = _dataEscolhida;
    _quadraId = _quadraEscolhida;
    _carregar();
  });

  void _limpar() => setState(() {
    _dataEscolhida = _data = _dataPadrao;
    _quadraEscolhida = _quadraId = null;
    _limpezas++;
    _carregar();
  });

  @override
  Widget build(BuildContext context) {
    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Agendamentos',
            subtitulo:
                'Acompanhe quem reservou cada quadra e organize os próximos '
                'jogos.',
          ),
          const SizedBox(height: AppSpacing.lg),
          _filtros(),
          const SizedBox(height: AppSpacing.lg),
          FutureBuilder<List<Reserva>>(
            future: _reservas,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando agendamentos...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar os agendamentos.',
                  onRetry: () => setState(_carregar),
                );
              }
              return _resultado(context, snapshot.data ?? const []);
            },
          ),
        ],
      ),
    );
  }

  Widget _filtros() {
    return KeyedSubtree(
      key: ValueKey('filtros-$_limpezas'),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 280,
            child: AppDateField(
              key: const Key('filtro-data'),
              value: _dataEscolhida,
              firstDate: DateTime(_hoje.year - 1, _hoje.month, _hoje.day),
              lastDate: DateTime(_hoje.year + 1, _hoje.month, _hoje.day),
              onChanged: (data) => setState(() => _dataEscolhida = data),
            ),
          ),
          // Figma: seletor de 352 px, com busca por nome.
          SizedBox(
            width: 352,
            child: FiltroQuadra(
              pesquisavel: true,
              quadras: _quadras,
              valor: _quadraEscolhida,
              onChanged: (id) => setState(() => _quadraEscolhida = id),
            ),
          ),
          FilledButton(
            key: const Key('aplicar-filtros'),
            style: estiloPrincipalCompacto,
            onPressed: _aplicar,
            child: const Text('Aplicar filtros'),
          ),
          TextButton(
            key: const Key('limpar-filtros'),
            onPressed: _limpar,
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
  }

  Widget _resultado(BuildContext context, List<Reserva> reservas) {
    final text = Theme.of(context).textTheme;

    if (reservas.isEmpty) {
      return CartaoContorno(
        key: const Key('sem-reservas'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nenhuma reserva encontrada',
              style: text.headlineMedium?.copyWith(fontSize: 28),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Não há reservas para a data e a quadra selecionadas. Tente '
              'outra data ou limpe os filtros.',
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(
              style: estiloContornoMedio,
              onPressed: _limpar,
              child: const Text('Limpar filtros'),
            ),
          ],
        ),
      );
    }

    final quantidade = reservas.length == 1
        ? '1 reserva encontrada'
        : '${reservas.length} reservas encontradas';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$quantidade · ${Datas.dataPorExtenso(_data)}',
          key: const Key('contagem-reservas'),
          style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        TabelaReservas(
          reservas: reservas,
          onAbrir: (reserva) => context.push(
            AppRoutes.detalhesDoAgendamento(reserva.id),
            extra: reserva,
          ),
        ),
      ],
    );
  }
}

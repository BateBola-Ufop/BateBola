import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arquivo/baixar_arquivo.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../painel/data/agendamentos_proprietario.dart';
import '../../../painel/presentation/widgets/tabela_reservas.dart';
import '../../domain/relatorio_csv.dart';

/// Relatório de locações por período, com os clientes e o total
/// (T32, RF11, CT08).
class RelatorioPage extends StatefulWidget {
  const RelatorioPage({super.key, this.deInicial, this.ateInicial});

  /// Período mostrado ao abrir. Padrão: o mês atual inteiro.
  final DateTime? deInicial;
  final DateTime? ateInicial;

  @override
  State<RelatorioPage> createState() => _RelatorioPageState();
}

class _RelatorioPageState extends State<RelatorioPage> {
  final DateTime _hoje = hojeEmBrasilia();
  late DateTime _de = widget.deInicial ?? DateTime(_hoje.year, _hoje.month);
  late DateTime _ate =
      widget.ateInicial ?? DateTime(_hoje.year, _hoje.month + 1, 0);

  String? _erroPeriodo;
  Future<List<Reserva>>? _reservas;

  /// Período da última geração: é o que vai no nome do CSV, mesmo que
  /// as datas tenham sido trocadas depois sem gerar de novo.
  late DateTime _deGerado = _de;
  late DateTime _ateGerado = _ate;

  @override
  void initState() {
    super.initState();
    _gerar();
  }

  void _gerar() {
    if (_ate.isBefore(_de)) {
      _erroPeriodo = 'A data final deve ser igual ou depois da inicial.';
      _reservas = null;
      return;
    }
    _erroPeriodo = null;
    _deGerado = _de;
    _ateGerado = _ate;
    _reservas = AgendamentosProprietario.atual.buscarReservas(
      de: _de,
      ate: _ate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final primeira = DateTime(_hoje.year - 1, _hoje.month, _hoje.day);
    final ultima = DateTime(_hoje.year + 1, _hoje.month, _hoje.day);
    final erro = _erroPeriodo;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Relatório de locações',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Informe o período para ver as locações e os clientes.',
            style: text.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 220,
                child: AppDateField(
                  key: const Key('periodo-de'),
                  label: 'De',
                  value: _de,
                  isRequired: false,
                  firstDate: primeira,
                  lastDate: ultima,
                  onChanged: (data) => setState(() => _de = data),
                ),
              ),
              SizedBox(
                width: 220,
                child: AppDateField(
                  key: const Key('periodo-ate'),
                  label: 'Até',
                  value: _ate,
                  isRequired: false,
                  firstDate: primeira,
                  lastDate: ultima,
                  onChanged: (data) => setState(() => _ate = data),
                ),
              ),
              SizedBox(
                width: 200,
                child: AppPrimaryButton(
                  label: 'Gerar relatório',
                  onPressed: () => setState(_gerar),
                ),
              ),
            ],
          ),
          if (erro != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(erro, style: const TextStyle(color: AppColors.required)),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (_reservas != null)
            FutureBuilder<List<Reserva>>(
              future: _reservas,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView(message: 'Gerando relatório...');
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Não foi possível gerar o relatório.',
                    onRetry: () => setState(_gerar),
                  );
                }
                return _Resultado(
                  reservas: snapshot.data ?? const [],
                  onBaixar: (reservas) => baixarArquivo(
                    nome: nomeArquivoRelatorio(_deGerado, _ateGerado),
                    bytes: relatorioCsvBytes(reservas),
                    tipo: 'text/csv;charset=utf-8',
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({required this.reservas, required this.onBaixar});

  final List<Reserva> reservas;
  final void Function(List<Reserva> reservas) onBaixar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final porQuadra = <String, int>{};
    for (final reserva in reservas) {
      final nome = reserva.horario.quadra.nome;
      porQuadra[nome] = (porQuadra[nome] ?? 0) + 1;
    }
    final nomes = porQuadra.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Total: ${reservas.length} '
          '${reservas.length == 1 ? 'locação' : 'locações'} no período',
          key: const Key('total-relatorio'),
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (nomes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            [for (final nome in nomes) '$nome: ${porQuadra[nome]}'].join(' · '),
            style: text.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: 200,
            child: AppSecondaryButton(
              key: const Key('baixar-csv'),
              label: 'Baixar CSV',
              onPressed: () => onBaixar(reservas),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TabelaReservas(
            reservas: reservas,
            onAbrir: (reserva) => context.push(
              AppRoutes.detalhesDoAgendamento(reserva.id),
              extra: reserva,
            ),
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.sm),
          Text('Nenhuma locação neste período.', style: text.bodyLarge),
        ],
      ],
    );
  }
}

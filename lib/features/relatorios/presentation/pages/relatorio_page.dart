import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/arquivo/baixar_arquivo.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../painel/data/agendamentos_proprietario.dart';
import '../../../painel/presentation/widgets/filtro_quadra.dart';
import '../../../painel/presentation/widgets/tabela_reservas.dart';
import '../../../quadras/domain/quadra.dart';
import '../../domain/relatorio_csv.dart';

/// "Relatório de locações" (T32, RF11, CT08; Figma P14 e P23): as reservas
/// de um período, com resumo, clientes, total e o CSV.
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
  String? _quadraId;

  late final Future<List<Quadra>> _quadras = AgendamentosProprietario.atual
      .buscarQuadras();

  String? _erroPeriodo;
  Future<List<Reserva>>? _reservas;

  /// Período da última geração: é o que vai no nome do CSV e no resumo,
  /// mesmo que as datas tenham sido trocadas depois sem gerar de novo.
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
      quadraId: _quadraId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final primeira = DateTime(_hoje.year - 1, _hoje.month, _hoje.day);
    final ultima = DateTime(_hoje.year + 1, _hoje.month, _hoje.day);
    final erro = _erroPeriodo;

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Relatório de locações',
            subtitulo:
                'Consulte as reservas de um período e identifique os '
                'respectivos clientes.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 280,
                child: AppDateField(
                  key: const Key('periodo-de'),
                  label: 'Data inicial',
                  value: _de,
                  firstDate: primeira,
                  lastDate: ultima,
                  onChanged: (data) => setState(() => _de = data),
                ),
              ),
              SizedBox(
                width: 280,
                child: AppDateField(
                  key: const Key('periodo-ate'),
                  label: 'Data final',
                  value: _ate,
                  firstDate: primeira,
                  lastDate: ultima,
                  onChanged: (data) => setState(() => _ate = data),
                ),
              ),
              SizedBox(
                width: 280,
                child: FiltroQuadra(
                  quadras: _quadras,
                  valor: _quadraId,
                  onChanged: (id) => setState(() => _quadraId = id),
                ),
              ),
              FilledButton(
                key: const Key('gerar-relatorio'),
                style: estiloPrincipalCompacto,
                onPressed: () => setState(_gerar),
                child: const Text('Gerar relatório'),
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
                  de: _deGerado,
                  ate: _ateGerado,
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
  const _Resultado({
    required this.reservas,
    required this.de,
    required this.ate,
    required this.onBaixar,
  });

  final List<Reserva> reservas;
  final DateTime de;
  final DateTime ate;
  final void Function(List<Reserva> reservas) onBaixar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    if (reservas.isEmpty) {
      return const CaixaInfo(
        key: Key('sem-locacoes'),
        titulo: 'Nenhuma locação neste período.',
        texto:
            'Altere as datas ou selecione outra quadra para consultar as '
            'reservas.',
      );
    }

    final porQuadra = <String, int>{};
    for (final reserva in reservas) {
      final nome = reserva.horario.quadra.nome;
      porQuadra[nome] = (porQuadra[nome] ?? 0) + 1;
    }
    final nomes = porQuadra.keys.toList()..sort();
    final total = reservas.length;
    final locacoes = total == 1 ? '1 locação' : '$total locações';
    final horas = total == 1 ? '1 hora reservada' : '$total horas reservadas';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final colunas = constraints.maxWidth >= 760 ? 3 : 1;
            final largura =
                (constraints.maxWidth - AppSpacing.lg * (colunas - 1)) /
                colunas;
            final caixas = [
              CaixaInfo(titulo: locacoes, texto: Datas.periodo(de, ate)),
              CaixaInfo(
                titulo: horas,
                texto: 'Cada locação corresponde a 1 hora',
              ),
              CaixaInfo(
                titulo: nomes.length == 1
                    ? '1 quadra utilizada'
                    : '${nomes.length} quadras utilizadas',
                texto: [for (final nome in nomes) '$nome: ${porQuadra[nome]}']
                    .join(' · '),
              ),
            ];
            return Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.md,
              children: [
                for (final caixa in caixas)
                  SizedBox(width: largura, child: caixa),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        TabelaReservas(
          reservas: reservas,
          onAbrir: (reserva) => context.push(
            AppRoutes.detalhesDoAgendamento(reserva.id),
            extra: reserva,
          ),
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
                'Total do período: $locacoes · $horas',
                key: const Key('total-relatorio'),
                style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              OutlinedButton.icon(
                key: const Key('baixar-csv'),
                style: estiloContornoMedio,
                onPressed: () => onBaixar(reservas),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Baixar CSV'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

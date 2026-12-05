import 'dart:math' as math;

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
import '../../../../core/widgets/paginacao.dart';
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

  /// Locações por página da tabela.
  static const porPagina = 10;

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

  /// Página da tabela (começa em 0); volta para a primeira a cada geração.
  int _pagina = 0;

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
    _pagina = 0;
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton(
                    key: const Key('gerar-relatorio'),
                    style: estiloPrincipalCompacto,
                    onPressed: () => setState(_gerar),
                    child: const Text('Gerar relatório'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _botaoBaixar(),
                ],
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
                  pagina: _pagina,
                  onPagina: (pagina) => setState(() => _pagina = pagina),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Botão de baixar o CSV ao lado de "Gerar relatório": só o ícone, ativo
  /// quando o relatório gerado tem locações. O CSV leva todas as locações do
  /// período, não só as da página mostrada.
  Widget _botaoBaixar() {
    return FutureBuilder<List<Reserva>>(
      future: _reservas,
      builder: (context, snapshot) {
        final reservas = snapshot.data ?? const <Reserva>[];
        final pronto =
            _reservas != null &&
            snapshot.connectionState == ConnectionState.done &&
            reservas.isNotEmpty;
        return Tooltip(
          message: 'Baixar CSV',
          child: OutlinedButton(
            key: const Key('baixar-csv'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
            ),
            onPressed: pronto
                ? () => baixarArquivo(
                    nome: nomeArquivoRelatorio(_deGerado, _ateGerado),
                    bytes: relatorioCsvBytes(reservas),
                    tipo: 'text/csv;charset=utf-8',
                  )
                : null,
            child: const Icon(
              Icons.download_outlined,
              size: 20,
              semanticLabel: 'Baixar CSV',
            ),
          ),
        );
      },
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({
    required this.reservas,
    required this.de,
    required this.ate,
    required this.pagina,
    required this.onPagina,
  });

  final List<Reserva> reservas;
  final DateTime de;
  final DateTime ate;
  final int pagina;
  final ValueChanged<int> onPagina;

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

    const porPagina = RelatorioPage.porPagina;
    final paginas = (total / porPagina).ceil();
    final atual = math.min(pagina, paginas - 1);
    final inicio = atual * porPagina;
    final fim = math.min(inicio + porPagina, total);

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
          reservas: reservas.sublist(inicio, fim),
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
              if (paginas > 1)
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      'Mostrando ${inicio + 1}–$fim de $total',
                      key: const Key('mostrando-relatorio'),
                      style: text.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Paginacao(
                      pagina: atual,
                      total: paginas,
                      onPagina: onPagina,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

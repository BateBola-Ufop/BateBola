import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../painel/data/agendamentos_proprietario.dart';
import '../../../painel/presentation/widgets/filtro_quadra.dart';
import '../../../quadras/domain/quadra.dart';
import '../../domain/resumo_locacoes.dart';

/// "Visão geral" do proprietário (Figma P15): números do ano e reservas por
/// mês, para todas as quadras ou uma delas.
class VisaoGeralPage extends StatefulWidget {
  const VisaoGeralPage({super.key, this.anoInicial});

  /// Ano mostrado ao abrir. Padrão: o ano atual.
  final int? anoInicial;

  @override
  State<VisaoGeralPage> createState() => _VisaoGeralPageState();
}

class _VisaoGeralPageState extends State<VisaoGeralPage> {
  final DateTime _hoje = hojeEmBrasilia();
  late int _ano = widget.anoInicial ?? _hoje.year;
  String? _quadraId;

  late final Future<List<Quadra>> _quadras = AgendamentosProprietario.atual
      .buscarQuadras();
  late Future<(List<Reserva>, List<Quadra>)> _dados;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    final ano = _ano;
    final quadraId = _quadraId;
    _dados = () async {
      final reservas = await AgendamentosProprietario.atual.buscarReservas(
        de: DateTime(ano),
        ate: DateTime(ano, 12, 31),
        quadraId: quadraId,
      );
      final quadras = [
        for (final quadra in await _quadras)
          if (quadraId == null || quadra.id == quadraId) quadra,
      ];
      return (reservas, quadras);
    }();
  }

  @override
  Widget build(BuildContext context) {
    final anos = {_hoje.year - 1, _hoje.year, _hoje.year + 1, _ano}.toList()
      ..sort();

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TituloPagina(
            titulo: 'Gerenciar Quadras',
            subtitulo:
                'Veja como suas quadras estão sendo utilizadas e acompanhe as '
                'reservas.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(width: 280, child: _campoAno(anos)),
              SizedBox(
                width: 360,
                child: FiltroQuadra(
                  quadras: _quadras,
                  valor: _quadraId,
                  onChanged: (id) => setState(() => _quadraId = id),
                ),
              ),
              OutlinedButton(
                key: const Key('atualizar'),
                style: estiloContornoMedio,
                onPressed: () => setState(_carregar),
                child: const Text('Atualizar'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FutureBuilder<(List<Reserva>, List<Quadra>)>(
            future: _dados,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LoadingView(message: 'Carregando números...');
              }
              if (snapshot.hasError) {
                return ErrorView(
                  message: 'Não foi possível carregar a visão geral.',
                  onRetry: () => setState(_carregar),
                );
              }
              final (reservas, quadras) = snapshot.data!;
              return _Painel(
                ano: _ano,
                resumo: ResumoLocacoes(reservas),
                quadras: quadras,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _campoAno(List<int> anos) {
    final estilo = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Período',
            style: estilo,
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: AppColors.required),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<int>(
          key: const Key('filtro-ano'),
          initialValue: _ano,
          isExpanded: true,
          items: [
            for (final ano in anos)
              DropdownMenuItem(value: ano, child: Text('$ano')),
          ],
          onChanged: (ano) => setState(() => _ano = ano ?? _ano),
        ),
      ],
    );
  }
}

class _Painel extends StatelessWidget {
  const _Painel({
    required this.ano,
    required this.resumo,
    required this.quadras,
  });

  final int ano;
  final ResumoLocacoes resumo;
  final List<Quadra> quadras;

  @override
  Widget build(BuildContext context) {
    final publicadas = quadras.where((q) => q.ativa).length;
    final disponiveis = horasDisponiveisNoAno(quadras, ano);
    final taxa = disponiveis == 0
        ? '–'
        : '${(resumo.total * 100 / disponiveis).round()}%';

    final numeros = [
      _Numero(
        key: const Key('numero-reservas'),
        rotulo: 'Reservas no ano',
        valor: '${resumo.total}',
        detalhe: 'reservas realizadas',
      ),
      _Numero(
        key: const Key('numero-horas'),
        rotulo: 'Horas reservadas',
        valor: '${resumo.total} h',
        detalhe: 'em períodos de 1 hora',
      ),
      _Numero(
        key: const Key('numero-quadras'),
        rotulo: 'Quadras publicadas',
        valor: '$publicadas',
        detalhe: 'disponíveis para reserva',
      ),
      _Numero(
        key: const Key('numero-ocupacao'),
        rotulo: 'Taxa de ocupação',
        valor: taxa,
        detalhe: 'das horas disponibilizadas',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final colunas = constraints.maxWidth >= 900
                ? 4
                : (constraints.maxWidth >= 480 ? 2 : 1);
            final largura =
                (constraints.maxWidth - AppSpacing.md * (colunas - 1)) /
                colunas;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (final numero in numeros)
                  SizedBox(width: largura, child: numero),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        CartaoContorno(
          child: _GraficoMensal(ano: ano, porMes: resumo.porMes),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            FilledButton(
              key: const Key('ver-agendamentos'),
              style: estiloPrincipalCompacto,
              onPressed: () => context.go(AppRoutes.proprietarioAgendamentos),
              child: const Text('Ver agendamentos'),
            ),
            OutlinedButton(
              key: const Key('abrir-relatorio'),
              style: estiloContornoMedio,
              onPressed: () => context.go(AppRoutes.proprietarioRelatorios),
              child: const Text('Abrir relatório'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.detalhe,
  });

  final String rotulo;
  final String valor;
  final String detalhe;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CartaoContorno(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: text.bodyLarge?.copyWith(fontSize: 18)),
          const SizedBox(height: AppSpacing.md),
          Text(
            valor,
            style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            detalhe,
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// "Reservas por mês": barras de janeiro a dezembro com linhas de grade,
/// sem pacote de gráfico.
class _GraficoMensal extends StatelessWidget {
  const _GraficoMensal({required this.ano, required this.porMes});

  final int ano;
  final Map<int, int> porMes;

  static const _altura = 180.0;

  /// Passo do eixo: 1, 2, 5, 10, 20, 50... de modo que 4 passos cubram o
  /// maior mês.
  int get _passo {
    final maior = porMes.values.fold(0, (a, b) => a > b ? a : b);
    var passo = 1;
    for (var base = 1; ; base *= 10) {
      for (final fator in const [1, 2, 5]) {
        passo = base * fator;
        if (passo * 4 >= maior) return passo;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final eixo = text.bodyMedium?.copyWith(color: AppColors.textSecondary);
    final passo = _passo;
    final topo = passo * 4;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reservas por mês', style: text.titleLarge),
                  Text(
                    'Quantidade de reservas · $ano',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryHover,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('Reservas', style: text.bodySmall),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          height: _altura + 10 + 28,
          child: Stack(
            children: [
              // Valor e linha de grade de cada passo, de cima (topo) a baixo (0).
              for (var i = 0; i <= 4; i++)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 10 + _altura * i / 4 - 10,
                  height: 20,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text('${topo - passo * i}', style: eixo),
                      ),
                      Expanded(
                        child: Container(height: 1, color: AppColors.divider),
                      ),
                    ],
                  ),
                ),
              Positioned(
                left: 32,
                right: 0,
                top: 0,
                bottom: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var mes = 1; mes <= 12; mes++)
                      Expanded(child: _barra(context, mes, topo)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _barra(BuildContext context, int mes, int topo) {
    final quantidade = porMes[mes] ?? 0;
    final rotulo = Theme.of(context).textTheme.bodyMedium;
    return Column(
      children: [
        SizedBox(
          height: _altura + 10,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Tooltip(
              message:
                  '${Datas.mesCurto(mes)}: $quantidade '
                  '${quantidade == 1 ? 'reserva' : 'reservas'}',
              child: Container(
                key: ValueKey('barra-mes-$mes'),
                width: 32,
                height: _altura * quantidade / topo,
                decoration: const BoxDecoration(
                  color: AppColors.primaryHover,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        // Em tela estreita o rótulo encolhe em vez de quebrar a linha.
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(Datas.mesCurto(mes), style: rotulo, maxLines: 1),
        ),
      ],
    );
  }
}

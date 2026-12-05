import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_footer.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamento_repositorio.dart';
import '../widgets/quadra_card.dart';

/// Porta de entrada do cliente (Figma "Home pública"): saudação, busca por
/// nome, escolha da data e a grade de quadras ativas, com paginação.
class ListaQuadrasPage extends StatefulWidget {
  const ListaQuadrasPage({
    super.key,
    this.buscaInicial = '',
    this.painel,
    this.quadraSelecionada,
  });

  /// Texto vindo da busca do topo (`/quadras?busca=...`).
  final String buscaInicial;

  /// Painel da reserva (horários, responsável, resumo...). No desktop fica à
  /// direita da lista, como no Figma; no celular aparece sozinho.
  final Widget? painel;

  /// Quadra aberta no painel, marcada na lista.
  final String? quadraSelecionada;

  /// Largura do conteúdo a partir da qual lista e painel ficam lado a lado.
  static const larguraLadoALado = 960.0;

  /// Quadras por página.
  static const porPagina = 8;

  @override
  State<ListaQuadrasPage> createState() => _ListaQuadrasPageState();
}

class _ListaQuadrasPageState extends State<ListaQuadrasPage> {
  AgendamentoRepositorio get _repositorio => AgendamentoRepositorio.atual;

  late Future<List<Quadra>> _quadras;

  /// Última lista carregada: a lista ao lado do painel é recriada a cada
  /// etapa da reserva e assim não pisca enquanto recarrega.
  static List<Quadra>? _ultimas;
  late final TextEditingController _busca = TextEditingController(
    text: widget.buscaInicial,
  );
  late String _filtro = widget.buscaInicial;

  /// Data escolhida; `null` deixa a tela de horários abrir no primeiro dia
  /// com horário livre.
  DateTime? _data;
  int _pagina = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  /// Topo do painel, para rolar até ele quando a etapa muda.
  final _chavePainel = GlobalKey();

  @override
  void didUpdateWidget(ListaQuadrasPage antiga) {
    super.didUpdateWidget(antiga);
    // O roteador reaproveita esta página entre as etapas (a lista e os filtros
    // continuam); só a etapa do painel muda. Mostra o topo da nova etapa.
    final painel = widget.painel;
    if (painel != null &&
        !Widget.canUpdate(antiga.painel ?? const SizedBox(), painel)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final contexto = _chavePainel.currentContext;
        if (contexto == null) return;
        Scrollable.ensureVisible(
          contexto,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
      });
    }
    if (antiga.buscaInicial != widget.buscaInicial) {
      _busca.text = widget.buscaInicial;
      _filtro = widget.buscaInicial;
      _pagina = 0;
    }
  }

  void _carregar() {
    _quadras = _repositorio.buscarQuadrasAtivas().then((quadras) {
      _ultimas = quadras;
      return quadras;
    });
  }

  void _buscar() => setState(() {
    _filtro = _busca.text.trim();
    _pagina = 0;
  });

  void _escolherData(DateTime? data) => setState(() => _data = data);

  List<Quadra> _filtrar(List<Quadra> quadras) {
    final termo = _semAcento(_filtro.toLowerCase());
    if (termo.isEmpty) return quadras;
    return [
      for (final q in quadras)
        if (_semAcento('${q.nome} ${q.descricao}'.toLowerCase())
            .contains(termo))
          q,
    ];
  }

  void _abrirHorarios(Quadra quadra) =>
      context.go(AppRoutes.horariosDaQuadra(quadra.id, data: _data));

  @override
  Widget build(BuildContext context) {
    final largura = MediaQuery.sizeOf(context).width;
    final desktop = largura >= Breakpoints.desktop;

    final painel = widget.painel;

    return PageBody(
      footer: const AppFooter(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ladoALado =
              constraints.maxWidth >= ListaQuadrasPage.larguraLadoALado;
          if (painel != null && !ladoALado) {
            return _CartaoPainel(painel, key: _chavePainel);
          }

          final lista = _lista(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ..._cabecalho(context, desktop),
              const SizedBox(height: AppSpacing.xl),
              if (painel == null)
                lista
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 647, child: lista),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      flex: 693,
                      child: _CartaoPainel(painel, key: _chavePainel),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _cabecalho(BuildContext context, bool desktop) {
    final text = Theme.of(context).textTheme;
    return [
      Text(
        'Hoje é um ótimo dia para jogar tênis!',
        style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w400),
      ),
      Text(
        'Reserve uma quadra',
        style: desktop
            ? AppTypography.pageTitle
            : AppTypography.pageTitle.copyWith(fontSize: 32, height: 1.3),
      ),
      const SizedBox(height: AppSpacing.lg),
      _BarraFiltros(
        busca: _busca,
        data: _data,
        hoje: _repositorio.hoje(),
        desktop: desktop,
        onBuscar: _buscar,
        onData: _escolherData,
      ),
    ];
  }

  Widget _lista(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<Quadra>>(
      future: _quadras,
      initialData: widget.painel == null ? null : _ultimas,
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const LoadingView(message: 'Carregando quadras...');
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: 'Não foi possível carregar as quadras.',
            onRetry: () => setState(_carregar),
          );
        }

        final todas = snapshot.data ?? const <Quadra>[];
        if (todas.isEmpty) {
          return const EmptyView(
            message: 'Nenhuma quadra disponível no momento',
          );
        }

        final quadras = _filtrar(todas);
        if (quadras.isEmpty) {
          return EmptyView(
            message: 'Nenhuma quadra encontrada para "$_filtro"',
            icon: Icons.search_off,
          );
        }

        final paginas = (quadras.length / ListaQuadrasPage.porPagina).ceil();
        final pagina = math.min(_pagina, paginas - 1);
        final inicio = pagina * ListaQuadrasPage.porPagina;
        final visiveis = quadras.sublist(
          inicio,
          math.min(inicio + ListaQuadrasPage.porPagina, quadras.length),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _rotuloResultados(visiveis.length, quadras.length),
              key: const Key('resultados'),
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Grade(
              children: [
                for (final quadra in visiveis)
                  QuadraCard(
                    quadra: quadra,
                    linkCompartilhar: linkDaQuadra(quadra.id),
                    selecionada: quadra.id == widget.quadraSelecionada,
                    onVerHorarios: () => _abrirHorarios(quadra),
                  ),
              ],
            ),
            if (paginas > 1) ...[
              const SizedBox(height: AppSpacing.lg),
              Center(
                child: _Paginacao(
                  pagina: pagina,
                  total: paginas,
                  onPagina: (p) => setState(() => _pagina = p),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Moldura do painel da reserva (Figma: cartão branco de borda clara).
class _CartaoPainel extends StatelessWidget {
  const _CartaoPainel(this.painel, {super.key});

  final Widget painel;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('painel'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: painel,
    );
  }
}

String _rotuloResultados(int mostrando, int total) => total == 1
    ? '1 resultado'
    : mostrando == total
    ? '$total resultados'
    : '$mostrando de $total resultados';

String _semAcento(String s) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const para = 'aaaaaeeeeiiiiooooouuuuc';
  final buffer = StringBuffer();
  for (final c in s.split('')) {
    final i = de.indexOf(c);
    buffer.write(i < 0 ? c : para[i]);
  }
  return buffer.toString();
}

/// Busca por nome, data, atalhos Hoje/Amanhã/depois e o botão Buscar.
class _BarraFiltros extends StatelessWidget {
  const _BarraFiltros({
    required this.busca,
    required this.data,
    required this.hoje,
    required this.desktop,
    required this.onBuscar,
    required this.onData,
  });

  final TextEditingController busca;
  final DateTime? data;
  final DateTime hoje;
  final bool desktop;
  final VoidCallback onBuscar;
  final ValueChanged<DateTime?> onData;

  Future<void> _abrirCalendario(BuildContext context) async {
    final ultimo = hoje.add(
      const Duration(days: AgendamentoRepositorio.horizonteDias),
    );
    var inicial = data ?? hoje;
    if (inicial.isBefore(hoje)) inicial = hoje;
    if (inicial.isAfter(ultimo)) inicial = ultimo;
    final escolhida = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: hoje,
      lastDate: ultimo,
    );
    if (escolhida != null) onData(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    final campoBusca = TextField(
      key: const Key('busca-quadras'),
      controller: busca,
      textInputAction: TextInputAction.search,
      onChanged: (_) => onBuscar(),
      onSubmitted: (_) => onBuscar(),
      decoration: const InputDecoration(
        hintText: 'Buscar quadra por nome...',
        suffixIcon: Icon(Icons.search, size: 20),
      ),
    );

    final campoData = SizedBox(
      width: desktop ? 150 : double.infinity,
      child: InkWell(
        key: const Key('data-quadras'),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        onTap: () => _abrirCalendario(context),
        child: InputDecorator(
          isEmpty: data == null,
          decoration: const InputDecoration(
            hintText: 'Data',
            suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
          ),
          child: Text(
            Formatters.date(data),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ),
    );

    final atalhos = _AtalhosData(
      hoje: hoje,
      data: data,
      onData: onData,
      expandir: !desktop,
    );

    final botao = FilledButton.icon(
      key: const Key('buscar'),
      onPressed: onBuscar,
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

    if (desktop) {
      return Row(
        children: [
          Expanded(child: campoBusca),
          const SizedBox(width: AppSpacing.sm),
          campoData,
          const SizedBox(width: AppSpacing.sm),
          atalhos,
          const SizedBox(width: AppSpacing.sm),
          botao,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        campoBusca,
        const SizedBox(height: AppSpacing.sm),
        atalhos,
        const SizedBox(height: AppSpacing.sm),
        campoData,
        const SizedBox(height: AppSpacing.sm),
        botao,
      ],
    );
  }
}

/// Grupo "Hoje | Amanhã | Sáb 05/12" do Figma.
class _AtalhosData extends StatelessWidget {
  const _AtalhosData({
    required this.hoje,
    required this.data,
    required this.onData,
    this.expandir = false,
  });

  final DateTime hoje;
  final DateTime? data;
  final ValueChanged<DateTime?> onData;

  /// Ocupa a largura toda, com as opções divididas por igual (celular).
  final bool expandir;

  static const _dias = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

  @override
  Widget build(BuildContext context) {
    final depois = hoje.add(const Duration(days: 2));
    final opcoes = <(String, DateTime)>[
      ('Hoje', hoje),
      ('Amanhã', hoje.add(const Duration(days: 1))),
      (
        '${_dias[depois.weekday % 7]} ${Formatters.date(depois).substring(0, 5)}',
        depois,
      ),
    ];
    final text = Theme.of(context).textTheme.labelLarge;

    return Container(
      height: 44,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: expandir ? MainAxisSize.max : MainAxisSize.min,
        children: [
          for (final (rotulo, dia) in opcoes)
            _Atalho(
              expandir: expandir,
              rotulo: rotulo,
              selecionado: data != null && DateUtils.isSameDay(data, dia),
              style: text,
              onTap: () => onData(
                data != null && DateUtils.isSameDay(data, dia) ? null : dia,
              ),
            ),
        ],
      ),
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho({
    required this.rotulo,
    required this.selecionado,
    required this.style,
    required this.onTap,
    this.expandir = false,
  });

  final bool expandir;
  final String rotulo;
  final bool selecionado;
  final TextStyle? style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final atalho = Semantics(
      selected: selecionado,
      button: true,
      child: Material(
        color: selecionado ? AppColors.primaryDark : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          key: ValueKey('atalho:$rotulo'),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.smd,
              vertical: AppSpacing.sm,
            ),
            child: Text(
              rotulo,
              textAlign: TextAlign.center,
              style: style?.copyWith(
                color: selecionado ? AppColors.onPrimary : AppColors.textHint,
                fontWeight: selecionado ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
    return expandir ? Expanded(child: atalho) : atalho;
  }
}

/// Grade responsiva: 4 colunas no desktop largo, até 1 no celular.
class _Grade extends StatelessWidget {
  const _Grade({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final colunas = w >= 1000
            ? 4
            : w >= 720
            ? 3
            : w >= 480
            ? 2
            : 1;
        const espaco = AppSpacing.md;
        final larguraCartao = (w - espaco * (colunas - 1)) / colunas;
        return Wrap(
          spacing: espaco,
          runSpacing: espaco,
          children: [
            for (final c in children) SizedBox(width: larguraCartao, child: c),
          ],
        );
      },
    );
  }
}

/// Paginação do Figma: setas e números, com a página atual em azul.
class _Paginacao extends StatelessWidget {
  const _Paginacao({
    required this.pagina,
    required this.total,
    required this.onPagina,
  });

  final int pagina;
  final int total;
  final ValueChanged<int> onPagina;

  /// Páginas mostradas: primeira, última e vizinhas da atual; `null` = "...".
  List<int?> _itens() {
    final itens = <int?>[];
    for (var i = 0; i < total; i++) {
      final perto = (i - pagina).abs() <= 1;
      if (i == 0 || i == total - 1 || perto) {
        itens.add(i);
      } else if (itens.isNotEmpty && itens.last != null) {
        itens.add(null);
      }
    }
    return itens;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme.bodySmall;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      children: [
        IconButton(
          key: const Key('pagina-anterior'),
          tooltip: 'Página anterior',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.keyboard_arrow_left),
          onPressed: pagina > 0 ? () => onPagina(pagina - 1) : null,
        ),
        for (final i in _itens())
          if (i == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('...', style: text),
            )
          else
            Material(
              color: i == pagina ? AppColors.primary : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                side: i == pagina
                    ? BorderSide.none
                    : const BorderSide(color: AppColors.border),
              ),
              child: InkWell(
                key: ValueKey('pagina:${i + 1}'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                onTap: () => onPagina(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: text?.copyWith(
                      color: i == pagina
                          ? AppColors.onPrimary
                          : AppColors.textPrimary,
                      fontWeight: i == pagina
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
        IconButton(
          key: const Key('pagina-seguinte'),
          tooltip: 'Próxima página',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.keyboard_arrow_right),
          onPressed: pagina < total - 1 ? () => onPagina(pagina + 1) : null,
        ),
      ],
    );
  }
}

import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../../core/layout/estado_topo.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_footer.dart';
import '../../../../core/widgets/paginacao.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamento_repositorio.dart';
import '../widgets/busca_local.dart';
import '../widgets/filtros_data.dart';
import '../widgets/quadra_animada_home.dart';
import '../widgets/quadra_card.dart';
import '../widgets/secoes_home.dart';

/// Porta de entrada do cliente (Figma "Home pública"): saudação, busca por
/// nome, escolha da data e a grade de quadras ativas, com paginação.
///
/// Com [modoBusca], é a tela de busca (Figma): o mesmo conteúdo com o
/// cabeçalho à esquerda, sem a quadra animada e sem as seções da home.
class ListaQuadrasPage extends StatefulWidget {
  const ListaQuadrasPage({
    super.key,
    this.buscaInicial = '',
    this.localInicial = '',
    this.dataInicial,
    this.painel,
    this.quadraSelecionada,
    this.modoBusca = false,
  });

  /// Texto vindo da busca do topo (`/busca?busca=...`).
  final String buscaInicial;

  /// Cidade ou estado vindo da busca do topo (`/busca?local=...`).
  final String localInicial;

  /// Tela de busca (`/busca`), em vez da home.
  final bool modoBusca;

  /// Data vinda da busca do topo (`/busca?data=aaaa-mm-dd`); fora do
  /// período de agendamento, é ignorada.
  final DateTime? dataInicial;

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
  int _idCarregamento = 0;

  /// Última lista carregada: a lista ao lado do painel é recriada a cada
  /// etapa da reserva e assim não pisca enquanto recarrega.
  static List<Quadra>? _ultimas;
  late final TextEditingController _busca = TextEditingController(
    text: widget.buscaInicial,
  );
  late String _filtro = widget.buscaInicial;
  late final TextEditingController _local = TextEditingController(
    text: widget.localInicial,
  );
  late String _filtroLocal = widget.localInicial;
  final _focoLocal = FocusNode();

  /// Data escolhida; `null` deixa a tela de horários abrir no primeiro dia
  /// com horário livre.
  late DateTime? _data = _dataValida(widget.dataInicial);
  int _pagina = 0;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _busca.dispose();
    _local.dispose();
    _focoLocal.dispose();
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
    if (antiga.dataInicial != widget.dataInicial) {
      _data = _dataValida(widget.dataInicial);
      _pagina = 0;
      _ultimas = null;
      _carregar();
    }
    if (antiga.buscaInicial != widget.buscaInicial) {
      _busca.text = widget.buscaInicial;
      _filtro = widget.buscaInicial;
      _pagina = 0;
    }
    if (antiga.localInicial != widget.localInicial) {
      _local.text = widget.localInicial;
      _filtroLocal = widget.localInicial;
      _pagina = 0;
    }
  }

  DateTime? _dataValida(DateTime? data) {
    if (data == null) return null;
    final hoje = _repositorio.hoje();
    final ultimo = hoje.add(
      const Duration(days: AgendamentoRepositorio.horizonteDias),
    );
    return data.isBefore(hoje) || data.isAfter(ultimo) ? null : data;
  }

  void _carregar() {
    final idCarregamento = ++_idCarregamento;
    _quadras = _repositorio.buscarQuadrasAtivas(data: _data).then((quadras) {
      if (idCarregamento == _idCarregamento) _ultimas = quadras;
      return quadras;
    });
  }

  void _buscar() => setState(() {
    _filtro = _busca.text.trim();
    _filtroLocal = _local.text.trim();
    _pagina = 0;
  });

  /// "Buscar" (ou Enter) leva à tela de busca com os filtros escolhidos.
  void _confirmarBusca() {
    _buscar();
    context.go(
      AppRoutes.quadrasComBusca(_filtro, local: _filtroLocal, data: _data),
    );
  }

  void _escolherData(DateTime? data) {
    final novaData = _dataValida(data);
    if (novaData == _data) return;
    setState(() {
      _data = novaData;
      _pagina = 0;
      _ultimas = null;
      _carregar();
    });
  }

  /// Nome (da quadra ou do espaço, ou a descrição) e cidade/estado.
  List<Quadra> _filtrar(List<Quadra> quadras) {
    final termo = semAcentos(_filtro.trim());
    return [
      for (final q in quadras)
        if (semAcentos('${q.nome} ${q.nomeEspaco} ${q.descricao}')
                .contains(termo) &&
            q.ficaEm(_filtroLocal))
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
      // Na abertura, as seções "Sobre", "Passos" e a chamada final (Figma)
      // vêm antes do rodapé; o fundo azul da chamada emenda com ele.
      footer: painel == null && !widget.modoBusca
          ? const Column(children: [SecoesHome(), AppFooter()])
          : const AppFooter(),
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
    final abertura = widget.painel == null && !widget.modoBusca;
    final alinhamento = abertura ? TextAlign.center : TextAlign.start;
    final saudacao = Text(
      'Hoje é um ótimo dia para jogar tênis!',
      textAlign: alinhamento,
      style: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w400,
        height: abertura ? 22 / 20 : null,
      ),
    );
    final titulo = Text(
      'Reserve uma quadra',
      textAlign: alinhamento,
      style: desktop
          ? AppTypography.pageTitle
          : AppTypography.pageTitle.copyWith(fontSize: 32, height: 1.3),
    );

    return [
      if (abertura)
        RepaintBoundary(
          child: QuadraAnimadaHome(
            cabecalho: Column(
              mainAxisSize: MainAxisSize.min,
              children: [saudacao, titulo],
            ),
          ),
        )
      else ...[
        saudacao,
        titulo,
      ],
      const SizedBox(height: AppSpacing.lg),
      // Enquanto os filtros aparecem, a busca do topo fica oculta; ela volta
      // quando eles saem totalmente de vista (rolagem abaixo do cabeçalho).
      ObservadorNaRolagem(
        valor: EstadoTopo.filtrosVisiveis,
        calcular: (topo, base, altura) => base > 0 && topo < altura,
        child: _BarraFiltros(
          busca: _busca,
          local: _local,
          focoLocal: _focoLocal,
          data: _data,
          hoje: _repositorio.hoje(),
          desktop: desktop,
          onBuscar: _buscar,
          onConfirmar: _confirmarBusca,
          onData: _escolherData,
        ),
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
                child: Paginacao(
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

/// Busca do Figma ("Frame 8"): cidade ou estado, nome, data, atalhos
/// Hoje/Amanhã/depois, o botão Buscar e "Usar minha localização".
class _BarraFiltros extends StatelessWidget {
  const _BarraFiltros({
    required this.busca,
    required this.local,
    required this.focoLocal,
    required this.data,
    required this.hoje,
    required this.desktop,
    required this.onBuscar,
    required this.onConfirmar,
    required this.onData,
  });

  final TextEditingController busca;
  final TextEditingController local;
  final FocusNode focoLocal;
  final DateTime? data;
  final DateTime hoje;
  final bool desktop;

  /// Filtra a lista enquanto digita.
  final VoidCallback onBuscar;

  /// Botão "Buscar" e Enter: abre a tela de busca.
  final VoidCallback onConfirmar;
  final ValueChanged<DateTime?> onData;

  @override
  Widget build(BuildContext context) {
    final campoBusca = TextField(
      key: const Key('busca-quadras'),
      controller: busca,
      textInputAction: TextInputAction.search,
      onChanged: (_) => onBuscar(),
      onSubmitted: (_) => onConfirmar(),
      decoration: const InputDecoration(
        hintText: 'Buscar por nome',
        suffixIcon: Icon(Icons.search, size: 20),
      ),
    );

    final campoLocal = CampoLocal(
      key: const Key('busca-local'),
      controller: local,
      focusNode: focoLocal,
      onChanged: (_) => onBuscar(),
      onSubmitted: (_) => onConfirmar(),
    );
    final usarLocalizacao = LinkUsarLocalizacao(
      campoLocal: focoLocal,
      controller: local,
      onLocal: onBuscar,
    );

    final campoData = CampoData(
      data: data,
      hoje: hoje,
      largura: desktop ? 150 : double.infinity,
      onData: onData,
    );

    final atalhos = AtalhosData(
      hoje: hoje,
      data: data,
      onData: onData,
      expandir: !desktop,
    );

    final botao = FilledButton.icon(
      key: const Key('buscar'),
      onPressed: onConfirmar,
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: campoLocal),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: campoBusca),
              const SizedBox(width: AppSpacing.sm),
              campoData,
              const SizedBox(width: AppSpacing.sm),
              atalhos,
              const SizedBox(width: AppSpacing.sm),
              botao,
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          usarLocalizacao,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        campoLocal,
        const SizedBox(height: AppSpacing.xs),
        usarLocalizacao,
        const SizedBox(height: AppSpacing.sm),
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

import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/calendario_suspenso.dart';
import '../../../../core/widgets/foto_quadra.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../quadras/domain/quadra.dart';
import '../../data/agendamento_repositorio.dart';
import '../../domain/reserva.dart';
import '../widgets/quadra_card.dart';

/// Painel da quadra (Figma "06 · Quadra — horário selecionado"): foto, nome,
/// faixa de dias, horários livres e o botão "Reservar quadra".
///
/// Fica ao lado da lista de quadras no desktop e sozinho no celular.
class HorariosPage extends StatefulWidget {
  const HorariosPage({
    super.key,
    required this.quadraId,
    this.dataInicial,
    this.horaInicial,
  });

  final String quadraId;

  /// Data mostrada ao abrir. Padrão: o primeiro dia com horários livres.
  final DateTime? dataInicial;

  /// Horário já marcado ao abrir (ao voltar do resumo para editar o horário).
  final int? horaInicial;

  @override
  State<HorariosPage> createState() => _HorariosPageState();
}

class _HorariosPageState extends State<HorariosPage> {
  AgendamentoRepositorio get _repositorio => AgendamentoRepositorio.atual;

  /// Quadra e data inicial; resolvidos uma vez ao abrir a página.
  late Future<(Quadra?, DateTime)> _abertura;
  Quadra? _quadra;
  DateTime? _data;
  int? _hora;
  Future<List<int>>? _horarios;

  @override
  void initState() {
    super.initState();
    _abertura = _abrir();
  }

  DateTime get _hoje => _repositorio.hoje();

  DateTime get _ultimoDia =>
      _hoje.add(const Duration(days: AgendamentoRepositorio.horizonteDias));

  Future<(Quadra?, DateTime)> _abrir() async {
    final hoje = _hoje;
    final quadra = await _repositorio.buscarQuadra(widget.quadraId);
    // A data pode vir da URL: fora do período de agendamento, é ignorada.
    final pedida = widget.dataInicial;
    final valida =
        pedida != null && !pedida.isBefore(hoje) && !pedida.isAfter(_ultimoDia);
    final data =
        (valida ? pedida : null) ??
        (quadra == null
            ? hoje
            : await _repositorio.primeiroDiaComHorarios(quadra, hoje));
    _quadra = quadra;
    _data = data;
    _hora = valida ? widget.horaInicial : null;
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

  void _escolherData(DateTime data) => setState(() {
    _data = data;
    _hora = null;
    _carregar();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Quadra?, DateTime)>(
      future: _abertura,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingView(message: 'Carregando horários...');
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: 'Não foi possível carregar a quadra.',
            onRetry: () => setState(() => _abertura = _abrir()),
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          child: AspectRatio(
            aspectRatio: 16 / 7,
            child: FotoDaQuadra(url: quadra.fotoUrl),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quadra.nome, style: text.titleLarge),
                  if (quadra.descricao.isNotEmpty)
                    Text(quadra.descricao, style: text.bodyLarge),
                  if (quadra.endereco.completo.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      key: const Key('endereco-painel'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            quadra.endereco.completo,
                            style: text.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              key: const Key('compartilhar-painel'),
              tooltip: 'Copiar link da quadra',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.share_outlined, size: 20),
              color: AppColors.textSecondary,
              onPressed: () =>
                  copiarLinkQuadra(context, linkDaQuadra(quadra.id)),
            ),
            IconButton(
              key: const Key('fechar-painel'),
              tooltip: 'Fechar',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 20),
              color: AppColors.textSecondary,
              onPressed: () => context.go(AppRoutes.quadras),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            const Icon(Icons.schedule, size: 18, color: AppColors.textHint),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Horários de 1 hora, até '
                '${AgendamentoRepositorio.horizonteDias} dias à frente',
                style: text.bodyMedium?.copyWith(color: AppColors.textHint),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Reservar quadra', style: text.titleLarge),
        const SizedBox(height: AppSpacing.md),
        _FaixaDias(
          data: data,
          primeiro: _hoje,
          ultimo: _ultimoDia,
          onData: _escolherData,
        ),
        const SizedBox(height: AppSpacing.lg),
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
            final hora = horarios.contains(_hora) ? _hora : null;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (horarios.isEmpty)
                  Text(
                    'Não há horários livres nesta data. Escolha outra data.',
                    style: text.bodyLarge,
                  )
                else
                  _GradeHorarios(
                    horarios: horarios,
                    selecionada: hora,
                    onHora: (h) => setState(() => _hora = h),
                  ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  key: const Key('reservar'),
                  onPressed: hora == null
                      ? null
                      : () => context.go(
                          AppRoutes.reserva,
                          extra: HorarioEscolhido(
                            quadra: quadra,
                            data: data,
                            hora: hora,
                          ),
                        ),
                  child: Text(
                    hora == null ? 'Escolha um horário' : 'Reservar quadra',
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Mês com setas e a faixa de dias do Figma ("Dezembro de 2026", Dom 29...).
class _FaixaDias extends StatefulWidget {
  const _FaixaDias({
    required this.data,
    required this.primeiro,
    required this.ultimo,
    required this.onData,
  });

  final DateTime data;
  final DateTime primeiro;
  final DateTime ultimo;
  final ValueChanged<DateTime> onData;

  @override
  State<_FaixaDias> createState() => _FaixaDiasState();
}

class _FaixaDiasState extends State<_FaixaDias> {
  /// Primeiro dia mostrado na faixa.
  late DateTime _inicio = widget.primeiro;

  /// Quantos dias cabem na faixa (calculado no último build).
  int _visiveis = 10;

  /// Pede para a faixa mostrar o dia escolhido no próximo build. Vale ao
  /// abrir e quando o dia muda (toque num dia ou no calendário); as setas não
  /// mexem nele, para a faixa poder andar sem voltar para o dia escolhido.
  bool _irParaEscolhido = true;

  @override
  void didUpdateWidget(_FaixaDias antigo) {
    super.didUpdateWidget(antigo);
    if (!DateUtils.isSameDay(antigo.data, widget.data)) {
      _irParaEscolhido = true;
    }
  }

  DateTime _somar(DateTime dia, int dias) =>
      DateTime(dia.year, dia.month, dia.day + dias);

  /// Maior início possível, para a faixa não passar do último dia.
  DateTime get _inicioMaximo {
    final maximo = _somar(widget.ultimo, 1 - _visiveis);
    return maximo.isBefore(widget.primeiro) ? widget.primeiro : maximo;
  }

  DateTime _limitar(DateTime inicio) {
    if (inicio.isBefore(widget.primeiro)) return widget.primeiro;
    if (inicio.isAfter(_inicioMaximo)) return _inicioMaximo;
    return inicio;
  }

  /// Mantém o dia escolhido dentro da faixa.
  void _mostrarEscolhido() {
    final data = widget.data;
    final fim = _somar(_inicio, _visiveis - 1);
    if (data.isBefore(_inicio) || data.isAfter(fim)) _inicio = _limitar(data);
  }

  /// Calendário do Figma, aberto logo abaixo do botão do mês ([ancora]).
  Future<void> _abrirCalendario(BuildContext ancora) async {
    final escolhida = await mostrarCalendario(
      ancora,
      selecionada: widget.data,
      primeiro: widget.primeiro,
      ultimo: widget.ultimo,
    );
    if (escolhida != null) widget.onData(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final visiveis = math.max(
          5,
          math.min(10, (constraints.maxWidth / 52).floor()),
        );
        if (visiveis != _visiveis) {
          // A largura mudou: a faixa continua dentro do período.
          _visiveis = visiveis;
          _inicio = _limitar(_inicio);
        }
        if (_irParaEscolhido) {
          _irParaEscolhido = false;
          _mostrarEscolhido();
        }
        final podeVoltar = _inicio.isAfter(widget.primeiro);
        final podeAvancar = _inicio.isBefore(_inicioMaximo);

        return Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('dias-anteriores'),
                  tooltip: 'Dias anteriores',
                  color: AppColors.primaryDark,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: podeVoltar
                      ? () => setState(
                          () => _inicio = _limitar(_somar(_inicio, -_visiveis)),
                        )
                      : null,
                ),
                Expanded(
                  child: Center(
                    child: Builder(
                      builder: (ancora) => TextButton.icon(
                        key: const Key('mes-calendario'),
                        onPressed: () => _abrirCalendario(ancora),
                        iconAlignment: IconAlignment.end,
                        icon: const Icon(Icons.keyboard_arrow_down, size: 20),
                        label: Text(Datas.mesAno(widget.data)),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          textStyle: text.titleMedium,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('dias-seguintes'),
                  tooltip: 'Próximos dias',
                  color: AppColors.primaryDark,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: podeAvancar
                      ? () => setState(
                          () => _inicio = _limitar(_somar(_inicio, _visiveis)),
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (var i = 0; i < _visiveis; i++)
                  Expanded(
                    child: _Dia(
                      dia: _somar(_inicio, i),
                      selecionado: DateUtils.isSameDay(
                        _somar(_inicio, i),
                        widget.data,
                      ),
                      habilitado: !_somar(_inicio, i).isAfter(widget.ultimo),
                      onTap: () => widget.onData(_somar(_inicio, i)),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Dia extends StatelessWidget {
  const _Dia({
    required this.dia,
    required this.selecionado,
    required this.habilitado,
    required this.onTap,
  });

  final DateTime dia;
  final bool selecionado;
  final bool habilitado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cor = habilitado ? AppColors.textPrimary : AppColors.textHint;

    return Semantics(
      button: true,
      selected: selecionado,
      label: Datas.diaPorExtenso(dia),
      excludeSemantics: true,
      child: InkWell(
        key: ValueKey('dia:${Datas.iso(dia)}'),
        onTap: habilitado ? onTap : null,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              Text(
                Datas.diaSemanaCurto(dia),
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selecionado
                      ? AppColors.ball.withValues(alpha: 0.35)
                      : null,
                ),
                child: Text(
                  dia.day.toString().padLeft(2, '0'),
                  style: text.titleMedium?.copyWith(
                    color: cor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horários livres em grade, como no Figma (o marcado fica azul-claro).
class _GradeHorarios extends StatelessWidget {
  const _GradeHorarios({
    required this.horarios,
    required this.selecionada,
    required this.onHora,
  });

  final List<int> horarios;
  final int? selecionada;
  final ValueChanged<int> onHora;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = AppSpacing.sm;
        final colunas = math.max(
          3,
          ((constraints.maxWidth + espaco) / (80 + espaco)).floor(),
        );
        final largura =
            (constraints.maxWidth - espaco * (colunas - 1)) / colunas;
        return Wrap(
          spacing: espaco,
          runSpacing: espaco,
          children: [
            for (final hora in horarios)
              SizedBox(
                width: largura,
                child: _HorarioButton(
                  hora: hora,
                  selecionado: hora == selecionada,
                  onPressed: () => onHora(hora),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HorarioButton extends StatelessWidget {
  const _HorarioButton({
    required this.hora,
    required this.selecionado,
    required this.onPressed,
  });

  final int hora;
  final bool selecionado;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selecionado,
      child: OutlinedButton(
        key: ValueKey('hora-$hora'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: EdgeInsets.zero,
          backgroundColor: selecionado ? AppColors.primaryLight : null,
          foregroundColor: selecionado
              ? AppColors.onPrimaryLight
              : AppColors.textPrimary,
          side: BorderSide(
            color: selecionado ? AppColors.primary : AppColors.divider,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          textStyle: Theme.of(context).textTheme.bodyMedium,
        ),
        child: Text(rotuloInicio(hora)),
      ),
    );
  }
}

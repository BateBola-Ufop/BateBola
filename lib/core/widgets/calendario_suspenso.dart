import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/datas.dart';

/// Tamanho do calendário do Figma ("Calendar_responsive").
const larguraCalendario = 312.0;
const _alturaMaximaCalendario = 330.0;

/// Abre o calendário do Figma logo abaixo de [ancora] (o campo de data ou o
/// botão que o abriu), sem escurecer a tela. Se não houver espaço embaixo,
/// abre em cima. Fecha ao tocar fora ou com Esc.
///
/// Só os dias entre [primeiro] e [ultimo] podem ser escolhidos. Devolve o dia
/// escolhido, ou `null` se a pessoa fechar sem escolher.
Future<DateTime?> mostrarCalendario(
  BuildContext ancora, {
  required DateTime? selecionada,
  required DateTime primeiro,
  required DateTime ultimo,
}) {
  final caixa = ancora.findRenderObject() as RenderBox?;
  // A janela abre no navegador principal (que ocupa a tela toda), então a
  // posição do campo é medida em relação a ele, não ao navegador das telas.
  final navegador = Navigator.of(ancora, rootNavigator: true);
  final base = navegador.context.findRenderObject() as RenderBox?;
  final Rect alvo;
  if (caixa != null && caixa.hasSize && base != null) {
    final topoEsquerdo = caixa.localToGlobal(Offset.zero, ancestor: base);
    alvo = topoEsquerdo & caixa.size;
  } else {
    alvo = Rect.zero;
  }

  return showGeneralDialog<DateTime>(
    context: ancora,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(ancora).modalBarrierDismissLabel,
    // Sem fundo escuro: a tela continua visível, como no Figma.
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (contexto, _, _) => CustomSingleChildLayout(
      delegate: _PosicaoCalendario(alvo),
      child: CalendarioMes(
        selecionada: selecionada,
        primeiro: primeiro,
        ultimo: ultimo,
        onDia: (dia) => Navigator.of(contexto).pop(dia),
      ),
    ),
    transitionBuilder: (contexto, animacao, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: animacao, curve: Curves.easeOut),
      child: child,
    ),
  );
}

/// Põe o calendário embaixo do alvo, alinhado à esquerda dele, sem sair da
/// tela; sem espaço embaixo, vai para cima.
class _PosicaoCalendario extends SingleChildLayoutDelegate {
  const _PosicaoCalendario(this.alvo);

  final Rect alvo;

  static const _margem = AppSpacing.sm;
  static const _distancia = AppSpacing.xs;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.loose(
        Size(
          math.min(larguraCalendario, constraints.maxWidth - _margem * 2),
          constraints.maxHeight - _margem * 2,
        ),
      );

  @override
  Offset getPositionForChild(Size tela, Size calendario) {
    final esquerda = alvo.left
        .clamp(
          _margem,
          math.max(_margem, tela.width - calendario.width - _margem),
        )
        .toDouble();
    final embaixo = alvo.bottom + _distancia;
    final cabeEmbaixo = embaixo + calendario.height <= tela.height - _margem;
    final emCima = alvo.top - _distancia - calendario.height;
    final topo = cabeEmbaixo || emCima < _margem
        ? math.min(embaixo, tela.height - calendario.height - _margem)
        : emCima;
    return Offset(esquerda, math.max(_margem, topo));
  }

  @override
  bool shouldRelayout(_PosicaoCalendario antigo) => antigo.alvo != alvo;
}

/// Calendário de um mês do Figma: setas e "Maio de 2025" no topo, as letras
/// dos dias da semana (domingo primeiro) e os dias. O dia escolhido fica com
/// fundo azul claro; os dias fora do período ou de outro mês ficam em cinza.
class CalendarioMes extends StatefulWidget {
  const CalendarioMes({
    super.key,
    required this.selecionada,
    required this.primeiro,
    required this.ultimo,
    required this.onDia,
  });

  final DateTime? selecionada;
  final DateTime primeiro;
  final DateTime ultimo;
  final ValueChanged<DateTime> onDia;

  @override
  State<CalendarioMes> createState() => _CalendarioMesState();
}

class _CalendarioMesState extends State<CalendarioMes> {
  late DateTime _mes = _mesDe(_inicial());

  static const _letras = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  DateTime _inicial() {
    final escolhida = widget.selecionada;
    if (escolhida == null || escolhida.isBefore(widget.primeiro)) {
      return widget.primeiro;
    }
    if (escolhida.isAfter(widget.ultimo)) return widget.ultimo;
    return escolhida;
  }

  static DateTime _mesDe(DateTime dia) => DateTime(dia.year, dia.month);
  static DateTime _dia(DateTime dia) => DateTime(dia.year, dia.month, dia.day);

  bool get _temAnterior => _mes.isAfter(_mesDe(widget.primeiro));
  bool get _temSeguinte => _mes.isBefore(_mesDe(widget.ultimo));

  void _andar(int meses) =>
      setState(() => _mes = DateTime(_mes.year, _mes.month + meses));

  bool _podeEscolher(DateTime dia) =>
      !dia.isBefore(_dia(widget.primeiro)) && !dia.isAfter(_dia(widget.ultimo));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // Semanas do mês, de domingo a sábado, com os dias vizinhos nas pontas.
    final inicio = DateTime(_mes.year, _mes.month, 1 - _mes.weekday % 7);
    final diasNoMes = DateUtils.getDaysInMonth(_mes.year, _mes.month);
    final semanas = ((_mes.weekday % 7 + diasNoMes) / 7).ceil();

    Widget seta({
      required Key chave,
      required IconData icone,
      required String dica,
      required bool ativa,
      required int meses,
    }) => IconButton(
      key: chave,
      tooltip: dica,
      onPressed: ativa ? () => _andar(meses) : null,
      icon: Icon(icone, size: 18),
      color: AppColors.primaryDark,
      style: IconButton.styleFrom(
        minimumSize: const Size(32, 32),
        fixedSize: const Size(32, 32),
        padding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: _alturaMaximaCalendario),
      child: Material(
        key: const Key('calendario'),
        color: AppColors.background,
        elevation: 4,
        shadowColor: Colors.black26,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.divider),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.smd),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  seta(
                    chave: const Key('calendario-anterior'),
                    icone: Icons.keyboard_arrow_left,
                    dica: 'Mês anterior',
                    ativa: _temAnterior,
                    meses: -1,
                  ),
                  Expanded(
                    child: Text(
                      Datas.mesAno(_mes),
                      key: const Key('calendario-mes'),
                      textAlign: TextAlign.center,
                      style: text.labelMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  seta(
                    chave: const Key('calendario-seguinte'),
                    icone: Icons.keyboard_arrow_right,
                    dica: 'Próximo mês',
                    ativa: _temSeguinte,
                    meses: 1,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.smd),
              Row(
                children: [
                  for (final letra in _letras)
                    Expanded(
                      child: Text(
                        letra,
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              for (var semana = 0; semana < semanas; semana++)
                Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(
                        child: _celula(
                          context,
                          DateTime(
                            inicio.year,
                            inicio.month,
                            inicio.day + semana * 7 + i,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _celula(BuildContext context, DateTime dia) {
    final text = Theme.of(context).textTheme;
    final doMes = dia.month == _mes.month;
    final ativo = doMes && _podeEscolher(dia);
    final escolhido =
        widget.selecionada != null &&
        DateUtils.isSameDay(dia, widget.selecionada) &&
        doMes;
    final rotulo = dia.day.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: escolhido ? AppColors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          key: ValueKey(
            'calendario-dia:${dia.year}-'
            '${dia.month.toString().padLeft(2, '0')}-'
            '${dia.day.toString().padLeft(2, '0')}',
          ),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: ativo ? () => widget.onDia(dia) : null,
          child: SizedBox(
            height: 34,
            child: Center(
              child: Text(
                rotulo,
                semanticsLabel: Datas.dataPorExtenso(dia),
                style: text.bodyMedium?.copyWith(
                  color: ativo
                      ? (escolhido
                            ? AppColors.primaryDark
                            : AppColors.textPrimary)
                      : AppColors.textHint,
                  fontWeight: escolhido ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

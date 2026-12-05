import 'package:material_ui/material_ui.dart';

import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/data_hora.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_date_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../../painel/data/agendamentos_proprietario.dart';
import '../../domain/resumo_locacoes.dart';

const _diasCurtos = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];

/// Visão geral do proprietário: números do período e locações por dia da
/// semana (tela "Visão geral" do Figma).
class VisaoGeralPage extends StatefulWidget {
  const VisaoGeralPage({super.key, this.deInicial, this.ateInicial});

  /// Período mostrado ao abrir. Padrão: o mês atual inteiro.
  final DateTime? deInicial;
  final DateTime? ateInicial;

  @override
  State<VisaoGeralPage> createState() => _VisaoGeralPageState();
}

class _VisaoGeralPageState extends State<VisaoGeralPage> {
  final DateTime _hoje = hojeEmBrasilia();
  late DateTime _de = widget.deInicial ?? DateTime(_hoje.year, _hoje.month);
  late DateTime _ate =
      widget.ateInicial ?? DateTime(_hoje.year, _hoje.month + 1, 0);

  String? _erroPeriodo;
  Future<List<Reserva>>? _reservas;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  void _carregar() {
    if (_ate.isBefore(_de)) {
      _erroPeriodo = 'A data final deve ser igual ou depois da inicial.';
      _reservas = null;
      return;
    }
    _erroPeriodo = null;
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
            'Visão geral',
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Como estão as locações no período.', style: text.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 220,
                child: AppDateField(
                  key: const Key('visao-de'),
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
                  key: const Key('visao-ate'),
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
                  label: 'Atualizar',
                  onPressed: () => setState(_carregar),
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
                  return const LoadingView(message: 'Carregando números...');
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Não foi possível carregar a visão geral.',
                    onRetry: () => setState(_carregar),
                  );
                }
                return _Painel(
                  resumo: ResumoLocacoes(snapshot.data ?? const []),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _Painel extends StatelessWidget {
  const _Painel({required this.resumo});

  final ResumoLocacoes resumo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hora = resumo.horaMaisProcurada;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            _Numero(
              key: const Key('numero-locacoes'),
              rotulo: 'Locações',
              valor: '${resumo.total}',
            ),
            _Numero(
              key: const Key('numero-clientes'),
              rotulo: 'Clientes',
              valor: '${resumo.clientes}',
            ),
            _Numero(
              key: const Key('numero-horario'),
              rotulo: 'Horário mais procurado',
              valor: hora == null ? '–' : rotuloInicio(hora),
            ),
            _Numero(
              key: const Key('numero-quadra'),
              rotulo: 'Quadra mais reservada',
              valor: resumo.quadraMaisReservada ?? '–',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Locações por dia da semana',
          style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.md),
        if (resumo.total == 0)
          Text('Nenhuma locação neste período.', style: text.bodyLarge)
        else
          _Grafico(porDia: resumo.porDiaDaSemana),
      ],
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({super.key, required this.rotulo, required this.valor});

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: 220,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: text.bodyMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            valor,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// Barras simples, sem pacote de gráfico: altura proporcional ao maior dia.
class _Grafico extends StatelessWidget {
  const _Grafico({required this.porDia});

  final Map<int, int> porDia;

  static const _alturaMaxima = 160.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final maior = porDia.values.fold(0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: _alturaMaxima + 56,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var dia = 0; dia < 7; dia++)
            SizedBox(
              width: 56,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    '${porDia[dia] ?? 0}',
                    key: ValueKey('barra-$dia'),
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    width: 32,
                    height: maior == 0
                        ? 0
                        : _alturaMaxima * (porDia[dia] ?? 0) / maior,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(_diasCurtos[dia], style: text.bodySmall),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../domain/quadra.dart';

const diasDaSemana = [
  'Domingo',
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
];

/// Ordem dos dias na tela (Figma): segunda a sábado e, por último, domingo.
const ordemDosDias = [1, 2, 3, 4, 5, 6, 0];

/// Horário usado ao abrir um dia sem outro dia aberto para copiar.
const faixaPadrao = (8, 18);

String rotuloHora(int hora) => '${hora.toString().padLeft(2, '0')}:00';

/// Um dia da semana no editor: se a quadra abre e os horários desse dia. Os
/// horários ficam guardados mesmo com o dia desmarcado, para voltar a eles.
typedef DiaFuncionamento = ({bool aberto, int inicio, int fim});

/// Os 7 dias desmarcados, com o horário padrão (0 = domingo até 6 = sábado).
List<DiaFuncionamento> diasFechados() => List.generate(
  7,
  (_) => (aberto: false, inicio: faixaPadrao.$1, fim: faixaPadrao.$2),
);

/// Os dias da quadra no formato do editor; dias fechados ficam com o
/// horário padrão.
List<DiaFuncionamento> diasDaQuadra(Quadra quadra) {
  final dias = diasFechados();
  for (final janela in quadra.janelas) {
    dias[janela.diaSemana] = (
      aberto: true,
      inicio: janela.horaInicio,
      fim: janela.horaFim,
    );
  }
  return dias;
}

/// Só os horários dos dias marcados (`null` nos desmarcados).
List<(int, int)?> faixasDosDias(List<DiaFuncionamento> dias) => [
  for (final dia in dias) dia.aberto ? (dia.inicio, dia.fim) : null,
];

/// Horário de funcionamento por dia da semana (T23; Figma "Anúncio —
/// funcionamento" e "Disponibilidade da quadra"): uma linha por dia, com o
/// checkbox ao lado do nome e os campos Abertura e Fechamento na mesma linha.
/// Dia marcado: horários editáveis e obrigatórios. Desmarcado: os campos
/// continuam visíveis, desabilitados.
///
/// "Selecionar todos os dias", no topo, marca ou desmarca de uma vez os dias
/// da lista (só muda quais dias abrem; cada dia mantém seus horários) e fica
/// marcado quando todos eles estão marcados.
///
/// O domingo fechado aparece num bloco à parte ("Domingo · fechado"), fora da
/// seleção em grupo, com a opção de abrir a quadra também aos domingos.
class EditorJanelas extends StatefulWidget {
  const EditorJanelas({super.key, required this.dias, required this.onChanged});

  final List<DiaFuncionamento> dias;
  final void Function(int dia, DiaFuncionamento valor) onChanged;

  static const domingo = 0;

  @override
  State<EditorJanelas> createState() => _EditorJanelasState();
}

class _EditorJanelasState extends State<EditorJanelas> {
  /// O domingo entra na lista quando a quadra abre aos domingos (ou quando o
  /// proprietário escolhe abrir); desmarcado depois, continua na lista.
  late bool _domingoNaLista = widget.dias[EditorJanelas.domingo].aberto;

  List<DiaFuncionamento> get _dias => widget.dias;

  /// Dias da lista, na ordem da tela.
  List<int> get _selecionaveis => [
    for (final dia in ordemDosDias)
      if (dia != EditorJanelas.domingo || _domingoNaLista) dia,
  ];

  bool get _todosMarcados => _selecionaveis.every((dia) => _dias[dia].aberto);

  void _marcar(int dia, bool aberto) {
    final atual = _dias[dia];
    if (atual.aberto == aberto) return;
    widget.onChanged(dia, (
      aberto: aberto,
      inicio: atual.inicio,
      fim: atual.fim,
    ));
  }

  void _alternarTodos() {
    final marcar = !_todosMarcados;
    for (final dia in _selecionaveis) {
      _marcar(dia, marcar);
    }
  }

  void _abrirDomingo() {
    setState(() => _domingoNaLista = true);
    _marcar(EditorJanelas.domingo, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CartaoContorno(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                key: const Key('todos-os-dias'),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                onTap: _alternarTodos,
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Checkbox(
                        value: _todosMarcados,
                        onChanged: (_) => _alternarTodos(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Semantics(
                        checked: _todosMarcados,
                        child: Text(
                          'Selecionar todos os dias',
                          style: text.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final dia in _selecionaveis) _linha(context, dia),
            ],
          ),
        ),
        if (!_domingoNaLista) ...[
          const SizedBox(height: AppSpacing.lg),
          CaixaInfo(
            key: const Key('domingo-fechado'),
            titulo: 'Domingo · fechado',
            texto:
                'Os horários desse dia não serão oferecidos aos jogadores. '
                'Você pode mudar isso depois.',
            acao: TextButton(
              key: const Key('abrir-domingo'),
              onPressed: _abrirDomingo,
              child: const Text('Abrir também aos domingos'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _linha(BuildContext context, int dia) {
    final text = Theme.of(context).textTheme;
    final valor = _dias[dia];
    final aberto = valor.aberto;

    final nome = InkWell(
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      onTap: () => _marcar(dia, !aberto),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            key: ValueKey('dia-$dia'),
            value: aberto,
            semanticLabel: diasDaSemana[dia],
            onChanged: (marcado) => _marcar(dia, marcado ?? false),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            diasDaSemana[dia],
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
    final horarios = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _seletorHora(
          context,
          rotulo: 'Abertura',
          chave: ValueKey('inicio-$dia'),
          valor: valor.inicio,
          habilitado: aberto,
          onChanged: (hora) => widget.onChanged(dia, (
            aberto: true,
            inicio: hora,
            fim: valor.fim,
          )),
        ),
        const SizedBox(width: AppSpacing.sm),
        _seletorHora(
          context,
          rotulo: 'Fechamento',
          chave: ValueKey('fim-$dia'),
          valor: valor.fim,
          habilitado: aberto,
          onChanged: (hora) => widget.onChanged(dia, (
            aberto: true,
            inicio: valor.inicio,
            fim: hora,
          )),
        ),
      ],
    );

    return Padding(
      key: ValueKey('linha-dia-$dia'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 440) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                nome,
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xxl),
                  child: horarios,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(
                child: Align(alignment: Alignment.centerLeft, child: nome),
              ),
              horarios,
            ],
          );
        },
      ),
    );
  }

  Widget _seletorHora(
    BuildContext context, {
    required String rotulo,
    required Key chave,
    required int valor,
    required bool habilitado,
    required ValueChanged<int> onChanged,
  }) {
    final estilo = Theme.of(context).textTheme.bodySmall
        ?.copyWith(fontWeight: FontWeight.w600);
    final bordaAtiva = Theme.of(context).inputDecorationTheme.enabledBorder
        ?.copyWith(borderSide: const BorderSide(color: AppColors.primary));

    return SizedBox(
      width: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: rotulo,
              style: estilo,
              children: [
                // Obrigatório só com o dia marcado.
                if (habilitado)
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(color: AppColors.required),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          DropdownButtonFormField<int>(
            key: chave,
            initialValue: valor,
            isExpanded: true,
            // Dia marcado: contorno azul, como no Figma.
            decoration: InputDecoration(
              enabledBorder: habilitado ? bordaAtiva : null,
            ),
            items: [
              for (var hora = 0; hora <= 23; hora++)
                DropdownMenuItem(value: hora, child: Text(rotuloHora(hora))),
            ],
            onChanged: habilitado
                ? (hora) => hora == null ? null : onChanged(hora)
                : null,
          ),
        ],
      ),
    );
  }
}

/// Resumo do funcionamento, por exemplo "Segunda a sábado · 08h às 18h".
/// Dias com horários diferentes aparecem separados.
String resumoFuncionamento(List<(int, int)?> janelas) {
  final grupos = <((int, int), List<int>)>[];
  for (final dia in ordemDosDias) {
    final faixa = janelas[dia];
    if (faixa == null) continue;
    final ultimo = grupos.isEmpty ? null : grupos.last;
    final continua =
        ultimo != null &&
        ultimo.$1 == faixa &&
        ordemDosDias.indexOf(ultimo.$2.last) + 1 == ordemDosDias.indexOf(dia);
    if (continua) {
      ultimo.$2.add(dia);
    } else {
      grupos.add((faixa, [dia]));
    }
  }
  if (grupos.isEmpty) return 'Sem horários de funcionamento';

  String nomeCurto(int dia) =>
      diasDaSemana[dia].replaceAll('-feira', '').toLowerCase();
  String hora(int h) => '${h.toString().padLeft(2, '0')}h';

  final partes = [
    for (final (faixa, dias) in grupos)
      '${dias.length == 1 ? nomeCurto(dias.first) : '${nomeCurto(dias.first)} a ${nomeCurto(dias.last)}'}'
          ' · ${hora(faixa.$1)} às ${hora(faixa.$2)}',
  ];
  final texto = partes.join('; ');
  return '${texto[0].toUpperCase()}${texto.substring(1)}';
}

/// As janelas da quadra no formato do editor (um item por dia da semana).
List<(int, int)?> janelasDaQuadra(Quadra quadra) {
  final lista = List<(int, int)?>.filled(7, null);
  for (final janela in quadra.janelas) {
    lista[janela.diaSemana] = (janela.horaInicio, janela.horaFim);
  }
  return lista;
}

/// As janelas do editor no formato da quadra (só os dias abertos).
List<JanelaFuncionamento> janelasDoEditor(List<(int, int)?> janelas) => [
  for (var dia = 0; dia < 7; dia++)
    if (janelas[dia] case final faixa?)
      JanelaFuncionamento(
        diaSemana: dia,
        horaInicio: faixa.$1,
        horaFim: faixa.$2,
      ),
];

/// Mensagem de erro se algum dia fechar antes de abrir; `null` se estiver ok.
String? validarJanelas(List<(int, int)?> janelas) {
  for (final dia in ordemDosDias) {
    final faixa = janelas[dia];
    if (faixa != null && faixa.$2 <= faixa.$1) {
      return '${diasDaSemana[dia]}: o fechamento deve ser depois da abertura.';
    }
  }
  return null;
}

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

/// Horário de funcionamento por dia da semana (T23; Figma "Anúncio —
/// funcionamento" e "Disponibilidade da quadra"): uma linha por dia, com
/// "Aberto"/"Fechado" e os horários de abertura e fechamento.
///
/// Em cima das linhas ficam os atalhos para não precisar mexer dia por dia:
/// "Todos os dias" abre (ou fecha) a semana inteira e "Repetir horário"
/// copia o horário do primeiro dia aberto para os outros dias abertos.
///
/// `janelas[dia]` é `null` quando a quadra não funciona naquele dia
/// (0 = domingo até 6 = sábado).
class EditorJanelas extends StatelessWidget {
  const EditorJanelas({
    super.key,
    required this.janelas,
    required this.onChanged,
  });

  final List<(int horaInicio, int horaFim)?> janelas;
  final void Function(int dia, (int, int)? faixa) onChanged;

  /// Primeiro dia aberto na ordem da tela; é o modelo dos atalhos.
  int? get _diaModelo {
    for (final dia in ordemDosDias) {
      if (janelas[dia] != null) return dia;
    }
    return null;
  }

  (int, int) get _faixaModelo {
    final dia = _diaModelo;
    return dia == null ? faixaPadrao : janelas[dia]!;
  }

  bool get _todosAbertos => janelas.every((faixa) => faixa != null);
  bool get _nenhumAberto => janelas.every((faixa) => faixa == null);

  /// Abre todos os dias fechados com o horário do modelo ou, se todos já
  /// estiverem abertos, fecha a semana.
  void _alternarTodos() {
    if (_todosAbertos) {
      for (var dia = 0; dia < 7; dia++) {
        onChanged(dia, null);
      }
      return;
    }
    final modelo = _faixaModelo;
    for (var dia = 0; dia < 7; dia++) {
      if (janelas[dia] == null) onChanged(dia, modelo);
    }
  }

  /// Copia o horário do primeiro dia aberto para os outros dias abertos.
  void _repetirHorario() {
    final modelo = _faixaModelo;
    for (var dia = 0; dia < 7; dia++) {
      if (janelas[dia] != null && janelas[dia] != modelo) {
        onChanged(dia, modelo);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CartaoContorno(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _atalhos(context),
          const Divider(height: AppSpacing.lg),
          for (final dia in ordemDosDias) _linha(context, dia),
        ],
      ),
    );
  }

  Widget _atalhos(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final modelo = _diaModelo;
    final faixa = _faixaModelo;
    final diferentes =
        modelo != null &&
        janelas.any((outra) => outra != null && outra != faixa);

    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        InkWell(
          key: const Key('todos-os-dias'),
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: _alternarTodos,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Checkbox(
                tristate: true,
                value: _todosAbertos ? true : (_nenhumAberto ? false : null),
                onChanged: (_) => _alternarTodos(),
              ),
              Text('Todos os dias', style: text.titleMedium),
            ],
          ),
        ),
        TextButton.icon(
          key: const Key('repetir-horario'),
          onPressed: diferentes ? _repetirHorario : null,
          icon: const Icon(Icons.content_copy_outlined, size: 18),
          label: Text(
            modelo == null
                ? 'Repetir horário em todos os dias'
                : 'Usar ${rotuloHora(faixa.$1)}–${rotuloHora(faixa.$2)} '
                      'em todos os dias abertos',
          ),
        ),
      ],
    );
  }

  Widget _linha(BuildContext context, int dia) {
    final text = Theme.of(context).textTheme;
    final faixa = janelas[dia];
    final aberto = faixa != null;

    final nome = SizedBox(
      width: 150,
      child: Text(diasDaSemana[dia], style: text.titleMedium),
    );
    final chave = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: diasDaSemana[dia],
          child: Switch(
            key: ValueKey('dia-$dia'),
            value: aberto,
            onChanged: (ligado) => onChanged(dia, ligado ? _faixaModelo : null),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 64,
          child: Text(
            aberto ? 'Aberto' : 'Fechado',
            style: text.bodyMedium?.copyWith(
              color: aberto ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
    final horarios = faixa == null
        ? const SizedBox.shrink()
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _seletorHora(
                context,
                rotulo: 'Abertura',
                chave: ValueKey('inicio-$dia'),
                valor: faixa.$1,
                onChanged: (hora) => onChanged(dia, (hora, faixa.$2)),
              ),
              const SizedBox(width: AppSpacing.sm),
              _seletorHora(
                context,
                rotulo: 'Fechamento',
                chave: ValueKey('fim-$dia'),
                valor: faixa.$2,
                onChanged: (hora) => onChanged(dia, (faixa.$1, hora)),
              ),
            ],
          );

    return Padding(
      key: ValueKey('linha-dia-$dia'),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 560) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: nome),
                    chave,
                  ],
                ),
                if (aberto) ...[
                  const SizedBox(height: AppSpacing.xs),
                  horarios,
                ],
              ],
            );
          }
          return Row(
            children: [
              nome,
              const Spacer(),
              chave,
              const SizedBox(width: AppSpacing.md),
              SizedBox(width: 248, child: horarios),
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
    required ValueChanged<int> onChanged,
  }) {
    final estilo = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontWeight: FontWeight.w600);

    return SizedBox(
      width: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: rotulo,
              style: estilo,
              children: const [
                TextSpan(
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
            items: [
              for (var hora = 0; hora <= 23; hora++)
                DropdownMenuItem(value: hora, child: Text(rotuloHora(hora))),
            ],
            onChanged: (hora) => hora == null ? null : onChanged(hora),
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

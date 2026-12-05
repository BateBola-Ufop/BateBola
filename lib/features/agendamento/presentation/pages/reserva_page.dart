import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_phone_field.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/state_views.dart';
import '../../data/agendamento_repositorio.dart';
import '../../data/reservas_do_aparelho.dart';
import '../../domain/agendamento_erro.dart';
import '../../domain/reserva.dart';
import '../widgets/caixa_destaque.dart';
import '../widgets/erro_reserva.dart';
import '../widgets/etapas_reserva.dart';

/// Etapas "Adicionar responsável" e "Resumo da reserva" do Figma (07, 08 e
/// 09), no painel ao lado da lista de quadras.
///
/// O cliente informa nome completo e telefone, revisa e conclui. Não há
/// e-mail nem verificação por WhatsApp: a reserva é só com nome e telefone
/// (R5).
class ReservaPage extends StatefulWidget {
  const ReservaPage({super.key, required this.horario});

  /// Horário escolhido. É nulo se a página for aberta direto pelo endereço.
  final HorarioEscolhido? horario;

  @override
  State<ReservaPage> createState() => _ReservaPageState();
}

class _ReservaPageState extends State<ReservaPage> {
  final _formKey = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();

  /// `true` na etapa de resumo.
  bool _revisando = false;
  bool _enviando = false;

  @override
  void dispose() {
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  void _editarHorario(HorarioEscolhido horario) => context.go(
    AppRoutes.horariosDaQuadra(
      horario.quadra.id,
      data: horario.data,
      hora: horario.hora,
    ),
  );

  void _escolherOutro(HorarioEscolhido horario) => context.go(
    AppRoutes.horariosDaQuadra(horario.quadra.id, data: horario.data),
  );

  /// Troca entre formulário e resumo e mostra o topo da nova etapa.
  void _trocarEtapa({required bool revisando}) {
    setState(() => _revisando = revisando);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  void _revisar() {
    if (!_formKey.currentState!.validate()) return;
    _trocarEtapa(revisando: true);
  }

  Future<void> _concluir(HorarioEscolhido horario) async {
    setState(() => _enviando = true);

    AgendamentoException erro;
    try {
      final reserva = await AgendamentoRepositorio.atual.agendar(
        horario: horario,
        nome: _nome.text,
        telefone: _telefone.text,
      );
      ReservasDoAparelho.salvar(reserva);
      if (!mounted) return;
      context.go(AppRoutes.confirmacao, extra: reserva);
      return;
    } on AgendamentoException catch (e) {
      erro = e;
    } catch (_) {
      // Falha de rede ou erro inesperado do banco.
      erro = const AgendamentoException(
        CodigoErroAgendamento.semConexao,
        'Não foi possível concluir a reserva. Verifique a conexão e tente '
        'de novo.',
      );
    }

    if (!mounted) return;
    setState(() => _enviando = false);
    final acao = await mostrarErroReserva(context, erro);
    if (!mounted) return;
    switch (acao) {
      case AcaoErroReserva.escolherOutro:
        _escolherOutro(horario);
      case AcaoErroReserva.editarDados:
        _trocarEtapa(revisando: false);
      case AcaoErroReserva.tentarDeNovo:
        await _concluir(horario);
      case AcaoErroReserva.nada:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final horario = widget.horario;

    if (horario == null) {
      return EmptyView(
        message: 'Escolha um horário antes de reservar.',
        icon: Icons.event_busy,
        action: AppSecondaryButton(
          label: 'Ver quadras',
          onPressed: () => context.go(AppRoutes.quadras),
        ),
      );
    }

    return _revisando
        ? _resumo(context, horario)
        : _formulario(context, horario);
  }

  Widget _formulario(BuildContext context, HorarioEscolhido horario) {
    final text = Theme.of(context).textTheme;
    final quadra = horario.quadra;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EtapasReserva(
            etapas: [
              ('Quadra e horário', () => _editarHorario(horario)),
              ('Adicionar responsável', null),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(quadra.nome, style: text.titleLarge),
          if (quadra.descricao.isNotEmpty)
            Text(quadra.descricao, style: text.bodyLarge),
          const SizedBox(height: AppSpacing.lg),
          Text('Adicionar responsável', style: text.titleLarge),
          const SizedBox(height: AppSpacing.md),
          CaixaDestaque(
            titulo: 'Seu horário',
            texto: '${textoHorario(horario)} · ${quadra.nome}',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: 'Nome completo',
            hint: 'Digite seu nome',
            controller: _nome,
            validator: Validators.nomeCompleto,
          ),
          const SizedBox(height: AppSpacing.md),
          AppPhoneField(
            label: 'Telefone de contato',
            controller: _telefone,
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('revisar'),
            onPressed: _revisar,
            child: const Text('Revisar reserva'),
          ),
        ],
      ),
    );
  }

  Widget _resumo(BuildContext context, HorarioEscolhido horario) {
    final text = Theme.of(context).textTheme;
    final quadra = horario.quadra;
    final telefone = Formatters.phone(Validators.onlyDigits(_telefone.text));
    void editarResponsavel() => _trocarEtapa(revisando: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EtapasReserva(
          etapas: [
            ('Quadra e horário', () => _editarHorario(horario)),
            ('Responsável', editarResponsavel),
            ('Resumo', null),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Resumo da reserva', style: text.headlineMedium),
        const SizedBox(height: AppSpacing.md),
        Text(quadra.nome, style: text.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(textoHorario(horario), style: text.bodyMedium),
        if (quadra.descricao.isNotEmpty)
          Text(quadra.descricao, style: text.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        CaixaDestaque(
          titulo: 'Responsável',
          texto: '${_nome.text.trim()} · $telefone',
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            OutlinedButton(
              key: const Key('editar-horario'),
              style: estiloContornoCompacto,
              onPressed: _enviando ? null : () => _editarHorario(horario),
              child: const Text('Editar horário'),
            ),
            OutlinedButton(
              key: const Key('editar-responsavel'),
              style: estiloContornoCompacto,
              onPressed: _enviando ? null : editarResponsavel,
              child: const Text('Editar responsável'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          key: const Key('concluir'),
          onPressed: _enviando ? null : () => _concluir(horario),
          child: Text(_enviando ? 'Enviando...' : 'Concluir reserva'),
        ),
      ],
    );
  }
}

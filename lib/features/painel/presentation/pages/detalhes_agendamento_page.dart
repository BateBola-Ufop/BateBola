import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/layout/page_body.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/datas.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/painel_widgets.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../agendamento/domain/reserva.dart';
import '../../data/agendamentos_proprietario.dart';

/// Detalhes de um agendamento: quadra, data, horário e contato do cliente
/// (tela "Detalhes do agendamento" do Figma).
class DetalhesAgendamentoPage extends StatefulWidget {
  const DetalhesAgendamentoPage({
    super.key,
    required this.reservaId,
    this.reserva,
  });

  final String reservaId;

  /// Reserva já carregada pela lista. Sem ela (link direto ou recarga da
  /// página), a tela busca pelo id.
  final Reserva? reserva;

  @override
  State<DetalhesAgendamentoPage> createState() =>
      _DetalhesAgendamentoPageState();
}

class _DetalhesAgendamentoPageState extends State<DetalhesAgendamentoPage> {
  late Future<Reserva?> _reserva = _carregar();

  Future<Reserva?> _carregar() async =>
      widget.reserva ??
      await AgendamentosProprietario.atual.buscarReserva(widget.reservaId);

  void _voltar() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.proprietarioAgendamentos);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Reserva?>(
      future: _reserva,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const PageBody(
            child: LoadingView(message: 'Carregando agendamento...'),
          );
        }
        if (snapshot.hasError) {
          return PageBody(
            child: ErrorView(
              message: 'Não foi possível carregar o agendamento.',
              onRetry: () => setState(() => _reserva = _carregar()),
            ),
          );
        }
        final reserva = snapshot.data;
        if (reserva == null) {
          return EmptyView(
            message: 'Agendamento não encontrado.',
            icon: Icons.search_off,
            action: AppSecondaryButton(
              label: 'Voltar aos agendamentos',
              onPressed: () => context.go(AppRoutes.proprietarioAgendamentos),
            ),
          );
        }
        return _detalhes(context, reserva);
      },
    );
  }

  Widget _detalhes(BuildContext context, Reserva reserva) {
    final horario = reserva.horario;
    final espaco = horario.quadra.nomeEspaco;

    final dadosDaReserva = CartaoContorno(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EtiquetaSituacao(texto: 'Confirmada'),
          const SizedBox(height: AppSpacing.md),
          RotuloValor(rotulo: 'Quadra', valor: horario.quadra.nome),
          RotuloValor(
            rotulo: 'Data',
            valor: Datas.diaPorExtensoComAno(horario.data),
          ),
          RotuloValor(
            rotulo: 'Horário',
            valor: Datas.faixaHorasDetalhe(horario.hora),
          ),
          if (espaco.isNotEmpty) RotuloValor(rotulo: 'Espaço', valor: espaco),
        ],
      ),
    );

    final cliente = CartaoContorno(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RotuloValor(rotulo: 'Nome completo', valor: reserva.nomeCliente),
          RotuloValor(
            rotulo: 'Telefone para contato',
            valor: Formatters.phone(reserva.telefone),
          ),
          const CaixaInfo(
            titulo: 'Dados do cliente',
            texto:
                'Use o contato para tratar de assuntos relacionados à '
                'reserva.',
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('whatsapp'),
            style: estiloContornoMedio,
            onPressed: () => launchUrl(
              Uri.https('wa.me', '/55${reserva.telefone}'),
              webOnlyWindowName: '_blank',
            ),
            icon: const Icon(Icons.chat_outlined, size: 18),
            label: const Text('Conversar no WhatsApp'),
          ),
        ],
      ),
    );

    return PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            key: const Key('voltar-agendamentos'),
            onPressed: _voltar,
            child: const Text('Voltar'),
          ),
          const SizedBox(height: AppSpacing.md),
          const TituloPagina(
            titulo: 'Detalhes do agendamento',
            subtitulo: 'Confira os dados da reserva e do responsável.',
          ),
          const SizedBox(height: AppSpacing.lg),
          DuasColunas(esquerda: dadosDaReserva, direita: cliente),
        ],
      ),
    );
  }
}

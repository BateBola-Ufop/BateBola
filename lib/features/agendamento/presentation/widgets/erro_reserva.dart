import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_alert_box.dart';
import '../../domain/agendamento_erro.dart';

/// O que fazer depois do aviso de erro da reserva.
enum AcaoErroReserva { escolherOutro, editarDados, tentarDeNovo, nada }

/// Mostra o erro da reserva no "Alert Box" do Figma, com a mensagem do banco e
/// o próximo passo que faz sentido para cada regra violada.
Future<AcaoErroReserva> mostrarErroReserva(
  BuildContext context,
  AgendamentoException erro,
) async {
  final codigo = erro.codigo;

  final titulo = switch (codigo) {
    CodigoErroAgendamento.limiteDiario => 'Limite diário atingido',
    CodigoErroAgendamento.horarioOcupado => 'Horário indisponível',
    CodigoErroAgendamento.quadraBloqueadaData =>
      'Quadra indisponível nesta data',
    CodigoErroAgendamento.dadosObrigatorios => 'Confira seus dados',
    _ => 'Não foi possível reservar',
  };
  final (rotulo, acao) = switch (codigo) {
    CodigoErroAgendamento.dadosObrigatorios => (
      'Editar responsável',
      AcaoErroReserva.editarDados,
    ),
    CodigoErroAgendamento.semConexao => (
      'Tentar novamente',
      AcaoErroReserva.tentarDeNovo,
    ),
    CodigoErroAgendamento.limiteDiario => (
      'Escolher outra data',
      AcaoErroReserva.escolherOutro,
    ),
    _ => ('Escolher outro horário', AcaoErroReserva.escolherOutro),
  };

  final principal = await mostrarAlerta(
    context,
    titulo: titulo,
    mensagem: erro.mensagem,
    rotuloPrincipal: rotulo,
    icone: Icons.error_outline,
    erro: true,
  );
  return principal ? acao : AcaoErroReserva.nada;
}

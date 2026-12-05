/// Todas as URLs do app. Ao criar uma tela nova, registre a rota aqui primeiro
/// e atualize docs/rotas.md.
class AppRoutes {
  AppRoutes._();

  // Cliente (sem login)
  static const inicio = '/';
  static const quadras = '/quadras';
  static const horarios = '/quadras/:quadraId/horarios';
  static const reserva = '/reserva';
  static const confirmacao = '/confirmacao';

  // Proprietário
  static const proprietarioEntrar = '/proprietario/entrar';
  static const proprietarioQuadras = '/proprietario/quadras';
  static const proprietarioQuadraNova = '/proprietario/quadras/nova';
  static const proprietarioQuadraEditar =
      '/proprietario/quadras/:quadraId/editar';
  static const proprietarioVisaoGeral = '/proprietario/visao-geral';
  static const proprietarioAgendamentos = '/proprietario/agendamentos';
  static const proprietarioAgendamento =
      '/proprietario/agendamentos/:reservaId';
  static const proprietarioRelatorios = '/proprietario/relatorios';

  /// Endereço dos horários de uma quadra (preenche o :quadraId).
  static String horariosDaQuadra(String quadraId) =>
      '/quadras/$quadraId/horarios';

  /// Endereço dos detalhes de um agendamento (preenche o :reservaId).
  static String detalhesDoAgendamento(String reservaId) =>
      '/proprietario/agendamentos/$reservaId';

  /// Endereço para editar uma quadra (preenche o :quadraId).
  static String editarQuadra(String quadraId) =>
      '/proprietario/quadras/$quadraId/editar';
}

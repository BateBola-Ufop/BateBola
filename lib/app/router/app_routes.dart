/// Todas as URLs do app. Ao criar uma tela nova, registre a rota aqui primeiro
/// e atualize docs/rotas.md.
class AppRoutes {
  AppRoutes._();

  // Cliente (sem login)
  static const inicio = '/';
  static const quadras = '/quadras';

  /// Tela de busca (Figma): resultados da busca do topo, em qualquer área.
  static const busca = '/busca';
  static const horarios = '/quadras/:quadraId/horarios';
  static const reserva = '/reserva';
  static const confirmacao = '/confirmacao';

  /// Endereço antigo da tela "Minhas reservas", que virou parte do "Meu
  /// perfil"; só redireciona para [perfil], para links antigos.
  static const minhasReservas = '/minhas-reservas';
  static const faleConosco = '/fale-conosco';
  static const perfil = '/perfil';
  static const convite = '/convite/:codigo';

  // Proprietário
  static const proprietarioEntrar = '/proprietario/entrar';
  static const proprietarioCadastro = '/proprietario/cadastro';
  static const proprietarioQuadras = '/proprietario/quadras';
  static const proprietarioQuadraNova = '/proprietario/quadras/nova';
  static const proprietarioQuadraEditar =
      '/proprietario/quadras/:quadraId/editar';

  /// Endereço antigo do início do anúncio; só redireciona para o cadastro.
  static const proprietarioAnunciar = '/proprietario/anunciar';

  /// Resultado de uma ação na quadra (Figma: "Quadra publicada", "Alterações
  /// salvas", "Quadra desativada"); ver [ResultadoQuadra].
  static const proprietarioQuadraResultado =
      '/proprietario/quadras/:quadraId/:resultado';
  static const proprietarioVisaoGeral = '/proprietario/visao-geral';
  static const proprietarioAgendamentos = '/proprietario/agendamentos';
  static const proprietarioAgendamento =
      '/proprietario/agendamentos/:reservaId';
  static const proprietarioRelatorios = '/proprietario/relatorios';

  /// Endereço da tela de busca já filtrada: texto, cidade ou estado e, se
  /// houver, a data (`/busca?busca=...&local=...&data=aaaa-mm-dd`). Sem
  /// filtros, a busca mostra todas as quadras.
  static String quadrasComBusca(
    String busca, {
    String local = '',
    DateTime? data,
  }) {
    final query = {
      if (busca.isNotEmpty) 'busca': busca,
      if (local.isNotEmpty) 'local': local,
      if (data != null) 'data': _isoData(data),
    };
    return query.isEmpty
        ? AppRoutes.busca
        : Uri(path: AppRoutes.busca, queryParameters: query).toString();
  }

  static String _isoData(DateTime data) {
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '${data.year}-$mes-$dia';
  }

  /// Endereço dos horários de uma quadra (preenche o :quadraId). Com [data],
  /// a tela abre nesse dia (`?data=aaaa-mm-dd`); com [hora], esse horário já
  /// vem marcado (`&hora=9`).
  static String horariosDaQuadra(String quadraId, {DateTime? data, int? hora}) {
    final caminho = '/quadras/$quadraId/horarios';
    if (data == null) return caminho;
    final marcada = hora == null ? '' : '&hora=$hora';
    return '$caminho?data=${_isoData(data)}$marcada';
  }

  /// Lê o `?hora=` da tela de horários; inválida vira `null`.
  static int? lerHora(String? valor) {
    final hora = int.tryParse(valor ?? '');
    return hora != null && hora >= 0 && hora < 24 ? hora : null;
  }

  /// Lê o `?data=aaaa-mm-dd` da tela de horários; inválida vira `null`.
  static DateTime? lerData(String? valor) {
    if (valor == null) return null;
    final data = DateTime.tryParse(valor);
    return data == null ? null : DateTime(data.year, data.month, data.day);
  }

  /// Link completo de uma rota do app, para compartilhar (sem a query da
  /// página atual).
  static String linkPublico(String rota) {
    final base = Uri.base;
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: base.path,
      fragment: rota,
    ).toString();
  }

  /// Endereço do convite de uma reserva (preenche o :codigo).
  static String conviteDaReserva(String codigo) => '/convite/$codigo';

  /// Endereço dos detalhes de um agendamento (preenche o :reservaId).
  static String detalhesDoAgendamento(String reservaId) =>
      '/proprietario/agendamentos/$reservaId';

  /// Endereço para editar uma quadra (preenche o :quadraId).
  static String editarQuadra(String quadraId) =>
      '/proprietario/quadras/$quadraId/editar';

  /// Endereço da tela de resultado de uma ação na quadra.
  static String resultadoDaQuadra(String quadraId, String resultado) =>
      '/proprietario/quadras/$quadraId/$resultado';
}

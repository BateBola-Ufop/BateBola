import 'reserva.dart';

/// Quantos amigos cabem num convite: com o responsável, 4 jogadores (uma
/// partida de duplas). O banco usa o mesmo número (`entrar_no_convite`).
const maxConvidados = 3;

/// O que o link `/convite/<codigo>` mostra. Os nomes são só o primeiro nome:
/// o link circula em grupos e não deve expor nome completo nem telefone.
class Convite {
  const Convite({
    required this.codigo,
    required this.quadraNome,
    required this.nomeEspaco,
    required this.data,
    required this.hora,
    required this.responsavel,
    required this.convidados,
    required this.vagas,
    required this.encerrado,
  });

  final String codigo;
  final String quadraNome;
  final String nomeEspaco;
  final DateTime data;
  final int hora;

  /// Primeiro nome de quem reservou.
  final String responsavel;

  /// Primeiro nome de quem já confirmou, na ordem em que confirmou.
  final List<String> convidados;

  /// Lugares que ainda sobram.
  final int vagas;

  /// O jogo já começou ou já passou: não aceita mais confirmações.
  final bool encerrado;

  bool get lotado => vagas <= 0;
}

/// Primeiro nome, para mostrar no convite.
String primeiroNome(String nome) => nome.trim().split(RegExp(r'\s+')).first;

/// O jogo de [reserva] já começou na hora [agora]?
bool jogoComecou(Reserva reserva, DateTime agora) {
  final h = reserva.horario;
  return !DateTime(
    h.data.year,
    h.data.month,
    h.data.day,
    h.hora,
  ).isAfter(agora);
}

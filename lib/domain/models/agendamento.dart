class Agendamento {
  const Agendamento({
    required this.id,
    required this.quadraId,
    this.quadraNome,
    required this.data,
    required this.horaInicio,
    required this.horaFim,
    required this.nomeCliente,
    required this.telefoneCliente,
    this.createdAt,
  });

  final String id;
  final String quadraId;
  final String? quadraNome; // vem do join quadras(nome)
  final DateTime data;
  final int horaInicio;
  final int horaFim;
  final String nomeCliente;
  final String telefoneCliente;
  final DateTime? createdAt;

  // Espera o resultado de: .select('*, quadras(nome)')
  factory Agendamento.fromJson(Map<String, dynamic> json) {
    final inicio = json['hora_inicio'] as int;
    final quadra = json['quadras'] as Map<String, dynamic>?;
    return Agendamento(
      id: json['id'] as String,
      quadraId: json['quadra_id'] as String,
      quadraNome: quadra?['nome'] as String?,
      data: DateTime.parse(json['data'] as String),
      horaInicio: inicio,
      horaFim: json['hora_fim'] as int? ?? inicio + 1,
      nomeCliente: json['nome_cliente'] as String,
      telefoneCliente: json['telefone_cliente'] as String,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.parse(json['created_at'] as String),
    );
  }
}
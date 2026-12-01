class Quadra {
  const Quadra({
    required this.id,
    required this.nome,
    this.descricao,
    this.ativa = true,
    this.excluidaEm,
  });

  final String id;
  final String nome;
  final String? descricao;
  final bool ativa;
  final DateTime? excluidaEm;

  bool get removida => excluidaEm != null;
  bool get agendavel => ativa && !removida;

  factory Quadra.fromJson(Map<String, dynamic> json) => Quadra(
        id: json['id'] as String,
        nome: json['nome'] as String,
        descricao: json['descricao'] as String?,
        ativa: json['ativa'] as bool? ?? true,
        excluidaEm: json['excluida_em'] == null
            ? null
            : DateTime.parse(json['excluida_em'] as String),
      );

  Map<String, dynamic> toJson() =>
      {'nome': nome, 'descricao': descricao, 'ativa': ativa};
}
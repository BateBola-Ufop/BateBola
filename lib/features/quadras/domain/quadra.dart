/// Quadra de tênis cadastrada pelo proprietário.
class Quadra {
  const Quadra({
    required this.id,
    required this.nome,
    required this.descricao,
    this.ativa = true,
  });

  final String id;
  final String nome;
  final String descricao;

  /// Quadras desativadas não aparecem para o cliente.
  final bool ativa;
}

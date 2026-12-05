/// Data e hora atuais no horário de Brasília (America/Sao_Paulo).
///
/// O fuso é UTC-3 e o Brasil não tem horário de verão desde 2019. Nas regras e
/// nas telas, use esta função em vez de `DateTime.now()`, para a hora não
/// depender do fuso do computador de quem acessa. O parâmetro [agora] existe só
/// para os testes.
DateTime agoraEmBrasilia({DateTime? agora}) {
  final brasilia = (agora ?? DateTime.now()).toUtc().subtract(
    const Duration(hours: 3),
  );
  return DateTime(
    brasilia.year,
    brasilia.month,
    brasilia.day,
    brasilia.hour,
    brasilia.minute,
    brasilia.second,
  );
}

/// Data de hoje no horário de Brasília, sem a hora.
DateTime hojeEmBrasilia({DateTime? agora}) {
  final brasilia = agoraEmBrasilia(agora: agora);
  return DateTime(brasilia.year, brasilia.month, brasilia.day);
}

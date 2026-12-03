# Dados simulados do front-end

Enquanto a camada de acesso aos dados (T58) não existe, as telas do cliente usam
`lib/features/agendamento/data/dados_simulados.dart`. Ele imita o banco
(`docs/db/schema_bate_bola.md` e `docs/db/seed_v1.md`), para a troca ser só
substituir esta classe.

## O que é simulado

- **Quadras do seed**: Quadra 1 (saibro, coberta) e Quadra 3 (rápida,
  descoberta). A Quadra 4, desativada, só existe para mostrar que ela não
  aparece ao cliente.
- **Janelas de funcionamento** (`disponibilidades`): segunda a sexta, 8h às 18h;
  a Quadra 1 também abre aos sábados, 8h às 12h.
- **Reservas do seed**, com as datas contadas a partir da segunda-feira da semana
  atual, como no banco (7 reservas, entre elas as dos cenários CT01, CT04, CT05
  e CT08).
- **Regras do banco**, com os mesmos códigos de erro: `DADOS_OBRIGATORIOS`,
  `QUADRA_INDISPONIVEL`, `FORA_DA_DISPONIBILIDADE`, `HORARIO_PASSADO`,
  `HORIZONTE_EXCEDIDO` (30 dias), `LIMITE_DIARIO` (2 por dia por telefone) e
  `HORARIO_OCUPADO`.

## Pontos de troca (`TODO(back-end)`)

| Método simulado | Equivale a | Task |
| --- | --- | --- |
| `buscarHorariosLivres` | função `horarios_disponiveis` | T57 |
| `agendar` | função `agendar_horario` | T58 |
| `buscarQuadrasAtivas` | leitura de `quadras` (só as ativas) | T58 |

Os erros do banco chegam em `PostgrestException.details`. Use
`CodigoErroAgendamento.doBanco(details)` para convertê-los e lance
`AgendamentoException` com a mensagem do banco: as telas já tratam esse tipo.

## Nos testes

`DadosSimulados.agora` troca o relógio, `atraso` zera a espera,
`simularFalha` força o erro de busca e `reiniciar()` volta ao estado inicial.
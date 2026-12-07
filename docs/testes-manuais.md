
# Registro de testes manuais

Este arquivo é o roteiro para registrar evidências reais dos testes.

## Dados da execução

| Campo | Informação |
| :--- | :--- |
| URL publicada | https://batebola-ufop.github.io/BateBola/ |
| Data da execução | 6/12/2026 |
| Participantes | Eduarda Gomes Camilo - Guilherme Ferreira Freitas - Jasmin Andrade Cordeiro -Vitor Angelo - João Pedro |
| Navegadores | Chrome - Edge - duckduckgo |


## Cenários CT01–CT13

| ID | Pré-condições | Passos | Resultado esperado | Resultado obtido | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **CT01** | Existir uma reserva registrada | Consultar os horários/data da quadra | O horário reservado não aparece como livre | O horário não aparece para ser registrado | ✅ Passou |
| **CT02** | Quadra e horário disponíveis | Informar nome e telefone e confirmar | Mostrar confirmação e ocupar o horário | O sistema mostra a confirmação e o horário deixa de estar disponível | ✅ Passou |
| **CT03** | Quadra e horário disponíveis | Tentar reservar sem telefone | Recusar a reserva | O sistema mostra um aviso de campo obrigatório | ✅ Passou |
| **CT04** | Reservas existentes no telefone usado | Tentar o terceiro horário no mesmo dia e depois reservar outro dia | Recusar o terceiro horário do dia; permitir no outro dia | O sistema avisa que a quantidade máxima de 2 reservas foi atingido | ✅ Passou |
| **CT05** | Dois clientes disputando o mesmo horário | Enviar as duas reservas quase simultaneamente | Apenas a primeira reserva é registrada | O sistema só registra o primeiro horário requisitado | ✅ Passou |
| **CT06** | Conta existente do proprietário | Tentar login com senha correta e depois com senha errada | Entrar com senha correta; mostrar erro com senha incorreta | O sistema só permite o login com as credenciais corretas; em caso de incorreto, o sistema avisa | ✅ Passou |
| **CT07** | Proprietário cadastra quadra e funcionamento | Consultar a quadra como cliente | Quadra nova aparece com somente os horários previstos | Só aparece os horários para marcar nas datas especificadas pelo proprietário | ✅ Passou |
| **CT08** | Existirem reservas dentro e fora do período | Gerar relatório com período escolhido | Mostrar somente as reservas do período e o total | O site permite visualizar e baixar os relatórios dos dias especificados | ✅ Passou |
| **CT09** | E-mail ainda não usado | Criar uma conta de proprietário e repetir com o mesmo e-mail | Criar conta e abrir painel; recusar e-mail repetido | O site exibe um erro "Já existe uma conta com este e-mail. Entre com ela ou use outro e-mail." | ✅ Passou |
| **CT10** | Existirem dois proprietários e suas quadras | Alternar os proprietários e consultar como cliente | Cada proprietário vê só suas próprias quadras e reservas; cliente vê todas | Cada proprietário só pode ver informações relacionadas às suas quadras e o cliente pode ver de todas as quadras | ✅ Passou |
| **CT11** | Existir uma reserva registrada | Abrir Minhas reservas no mesmo aparelho e em outro pelo telefone | Mostrar a reserva no aparelho; no outro, listar apenas hoje em diante pelo telefone | O armazenamento local/cache funciona em visão do armazenamento remoto | ✅ Passou |
| **CT12** | Existir uma reserva futura e um link de convite | Confirmar presença; repetir o telefone; completar três amigos; abrir jogo já iniciado | Confirmar uma vez por pessoa; recusar telefone repetido, quarta vaga e jogo iniciado | | Não executado |
| **CT13** | Convidado confirmou presença em jogo futuro | Buscar pelo próprio telefone em Minhas reservas | Mostrar o jogo, quem reservou e o link dos participantes; jogo passado não aparece | | Não executado |

## Teste de compatibilidade

| Navegador | Celular | Computador | Resultado |
| :--- | :--- | :--- | :--- | :--- |
| Chrome | ✅ Passou | ✅ Passou | "Interface responsiva sem quebras de layout; fluxos de reserva, consultas e painel do proprietário funcionaram normalmente." |
| Edge | ✅ Passou| ✅ Passou | "Interface responsiva sem quebras de layout; fluxos de reserva, consultas e painel do proprietário funcionaram normalmente." |
| Duckduckgo | ✅ Passou | ✅ Passou | "Interface responsiva sem quebras de layout; fluxos de reserva, consultas e painel do proprietário funcionaram normalmente." |

## Teste de usabilidade

| Participante | Conseguiu concluir sem ajuda? | Tempo | Observações |
| :--- | :--- | :--- | :--- |
| João (Cliente) | Sim | 1m 15s | Navegação muito fluida; escolheu a quadra, preencheu os dados sem nenhuma duvida |

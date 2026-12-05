# Estrutura Analítica do Projeto (EAP)

7 entregas e 26 pacotes de trabalho. Cada entrega virou um épico no GitHub, e os pacotes foram divididos em 65 tasks de até 2 dias (ver [cronograma](cronograma.md)).

```mermaid
flowchart TD
    P["<b>BateBola</b><br/>Sistema de agendamento de quadras de tênis"]

    P --> E1["<b>1. Gerenciamento do projeto</b>"]
    P --> E2["<b>2. Projeto do sistema</b>"]
    P --> E3["<b>3. Módulo do proprietário</b>"]
    P --> E4["<b>4. Módulo do cliente</b>"]
    P --> E5["<b>5. Consultas e relatórios</b>"]
    P --> E6["<b>6. Testes e qualidade</b>"]
    P --> E7["<b>7. Encerramento</b>"]

    E1 --> W1["1.1 Kickoff e premissas<br/>1.2 Documento de visão<br/>1.3 Documento de requisitos<br/>1.4 EAP<br/>1.5 Cronograma<br/>1.6 Planilha de custos<br/>1.7 Plano de riscos<br/>1.8 Plano de qualidade<br/>1.9 Organização do GitHub e replanejamento"]
    E2 --> W2["2.1 Fluxos, guia visual e protótipo das telas<br/>2.2 Modelagem do banco de dados<br/>2.3 Configuração do ambiente<br/>(Flutter, Supabase, CI e publicação)"]
    E3 --> W3["3.1 Login<br/>3.2 Cadastro e gerenciamento de quadras<br/>3.3 Horários de funcionamento"]
    E4 --> W4["4.1 Consulta de quadras<br/>4.2 Consulta de horários<br/>4.3 Reserva de 1 hora<br/>4.4 Regra de 2 horários por dia"]
    E5 --> W5["5.1 Consulta de agendamentos<br/>5.2 Relatório por período"]
    E6 --> W6["6.1 Testes automatizados e funcionais<br/>6.2 Correção de defeitos<br/>6.3 Publicação"]
    E7 --> W7["7.1 Relatório final<br/>7.2 Revisão e .zip"]

    classDef raiz fill:#1b5e20,color:#fff,stroke:#1b5e20
    classDef entrega fill:#e8f5e9,stroke:#2e7d32,color:#1b1b1b
    classDef pacote fill:#fff,stroke:#9e9e9e,color:#1b1b1b,text-align:left
    class P raiz
    class E1,E2,E3,E4,E5,E6,E7 entrega
    class W1,W2,W3,W4,W5,W6,W7 pacote
```

## Entregas, épicos e requisitos

| Entrega | Pacotes | Épico no GitHub | Requisitos |
| --- | --- | --- | --- |
| 1. Gerenciamento do projeto | 9 | [#7](https://github.com/BateBola-Ufop/BateBola/issues/7) (com a 7) | Artefatos do enunciado |
| 2. Projeto do sistema | 3 | [#2](https://github.com/BateBola-Ufop/BateBola/issues/2) e [#1](https://github.com/BateBola-Ufop/BateBola/issues/1) (ambiente) | RNF01–RNF11 |
| 3. Módulo do proprietário | 3 | [#3](https://github.com/BateBola-Ufop/BateBola/issues/3) | RF07–RF09 |
| 4. Módulo do cliente | 4 | [#4](https://github.com/BateBola-Ufop/BateBola/issues/4) | RF01–RF06 |
| 5. Consultas e relatórios | 2 | [#5](https://github.com/BateBola-Ufop/BateBola/issues/5) | RF10, RF11 |
| 6. Testes e qualidade | 3 | [#6](https://github.com/BateBola-Ufop/BateBola/issues/6) | CT01–CT08 |
| 7. Encerramento | 2 | [#7](https://github.com/BateBola-Ufop/BateBola/issues/7) | Entrega no Moodle |

O GitHub desenha o diagrama acima. Para o relatório em PDF, abra este arquivo no GitHub e salve a imagem do diagrama, ou cole o bloco `mermaid` em [mermaid.live](https://mermaid.live) e exporte em PNG.

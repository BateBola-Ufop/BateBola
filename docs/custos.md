# Custos

Resumo da Planilha de Custos entregue no Moodle. Valores em reais; estimativa bottom-up a partir das horas do cronograma, com exatidão de cerca de ±25%.

## Total estimado

| Item | Valor (R$) |
| --- | --- |
| Subtotal | 33.870,23 |
| Reserva de contingência (10%) | 3.387,02 |
| **Total do projeto** | **37.257,25** |

## Recursos humanos

Custo/hora = salário-hora de mercado × 1,7 (encargos e benefícios). Salários consultados em 06/10/2026 (Guia Salarial 2026 da Robert Half e Mercado de TI).

| Papel no plano | Horas | Custo/hora (R$) | Custo planejado (R$) |
| --- | --- | --- | --- |
| Gerente de Projeto | 60 | 162,78 | 9.766,80 |
| Analista de Requisitos | 44 | 83,73 | 3.684,12 |
| Desenvolvedor Flutter (2 pessoas) | 160 | 99,88 | 15.980,80 |
| Designer UI/UX | 20 | 59,50 | 1.190,00 |
| Testador (QA) | 20 | 85,43 | 1.708,60 |

## Ferramentas, infraestrutura e outros

| Item | Quantidade | Custo planejado (R$) |
| --- | --- | --- |
| Figma (plano pago) | 1 | 259,91 |
| Assinatura de assistente de IA | 4 assinaturas-mês | 440,00 |
| Supabase (reserva caso passe da cota gratuita) | 2 meses | 100,00 |
| Domínio .com.br | 1 ano | 40,00 |
| Teste com usuários (incentivo) | 5 pessoas | 150,00 |
| Comunicação (internet) | 10 pessoa-mês | 500,00 |
| Material para a apresentação | 1 | 50,00 |
| Flutter, VS Code, GitHub, GanttProject, GitHub Pages, dispositivos de teste | – | 0,00 |

## Controle (valor agregado)

| Fase da EAP | PV planejado (R$) |
| --- | --- |
| 1. Gerenciamento do projeto | 11.562,16 |
| 2. Projeto do sistema | 2.550,08 |
| 3. Módulo do proprietário | 4.794,24 |
| 4. Módulo do cliente | 3.995,20 |
| 5. Consultas e relatórios | 1.997,60 |
| 6. Testes e qualidade | 3.821,80 |
| 7. Encerramento | 3.609,24 |
| Infraestrutura, equipamentos e outros | 1.539,91 |

O EV (valor agregado) e o AC (custo real) de cada fase são preenchidos na planilha. O campo **Horas reais** do quadro do projeto é a fonte do AC: horas reais × custo/hora do papel.

## Revisão de 04/12 com os papéis atuais

Os papéis do plano (Analista de Requisitos, Testador) são anteriores à divisão atual da equipe (ver [`equipe.md`](equipe.md)). Depois do replanejamento de 24/11, o trabalho restante virou 65 tasks no quadro do projeto, somando **244 h** estimadas. Aplicando o mesmo custo/hora a cada papel atual (os devs usam o valor do Desenvolvedor Flutter):

| Papel atual | Pessoa | Horas no quadro | Custo/hora (R$) | Custo (R$) |
| --- | --- | --- | --- | --- |
| Product Manager | Jasmin | 44 | 162,78 | 7.162,32 |
| Dev geral (integração e qualidade) | João Pedro | 52 | 99,88 | 5.193,76 |
| Dev front-end | Vitor | 52 | 99,88 | 5.193,76 |
| Dev banco de dados / back-end | Guilherme | 38 | 99,88 | 3.795,44 |
| UI/UX Designer | Eduarda | 43 | 59,50 | 2.558,50 |
| Correção de defeitos (T39, todos os devs) | – | 12 | 99,88 | 1.198,56 |
| Plano B da apresentação (T41) | Eduarda | 3 | 59,50 | 178,50 |
| **Total do quadro** | | **244** | | **25.280,84** |

**Horas por função, plano × quadro:**

| Função | Plano original (h) | Quadro (h) | Leitura |
| --- | --- | --- | --- |
| Gerência (Gerente de Projeto + Analista) | 104 | 44 | O planejamento até o M1 já tinha sido feito; o quadro só tem o que restava |
| Desenvolvimento (2 devs no plano, 3 hoje) | 160 | 154 | Praticamente igual, dividido entre mais pessoas |
| Design | 20 | 46 | Fluxos, guia visual, protótipo e testes com usuários pesaram mais que o previsto |
| Testes (QA) | 20 | – | Dividido entre o Dev geral (automatizados) e a Designer (manuais e com usuários) |

A estimativa de ferramentas e infraestrutura (R$ 1.539,91) não mudou. Falta confirmar com o grupo quais desses gastos aconteceram de fato (Supabase e GitHub Pages seguem no plano gratuito).

**Falta para fechar o controle:** o campo **Horas reais** do quadro está vazio. Com ele preenchido, o AC de cada fase sai de horas reais × custo/hora, e dá para calcular CPI e SPI para o relatório final (T46).

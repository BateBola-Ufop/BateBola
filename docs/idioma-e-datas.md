# Idioma e datas

O app é todo em português do Brasil (RNF11) e usa o horário de Brasília
(America/Sao_Paulo, decisão #9).

## Como está configurado

- `lib/app/app.dart`: `locale` pt-BR e `GlobalMaterialLocalizations.delegates`
  (do `material_ui`, que já traz as traduções; não é preciso
  `flutter_localizations`). O seletor de data, os botões e as dicas dos widgets
  aparecem em português.
- `lib/main.dart`: carrega os dados de datas em português e define
  `Intl.defaultLocale`.

## Regras para as telas

- Mostre datas com `Formatters.date` (02/12/2026) ou `Formatters.dateLong`
  (quarta-feira, 2 de dezembro de 2026), de `lib/core/utils/formatters.dart`.
  Não monte datas na mão.
- Para saber o dia de hoje, use `hojeEmBrasilia()` (`lib/core/utils/data_hora.dart`),
  nunca `DateTime.now()` direto. Assim o "hoje" não muda conforme o fuso do
  computador de quem acessa.
- O horário de uma reserva é data + hora inteira (decisão #7), então não há
  conversão de fuso para guardar.
- Textos da interface sempre em português (Definition of Done).

## Limitação

`hojeEmBrasilia()` assume UTC-3 fixo, que vale desde que o Brasil acabou com o
horário de verão (2019). Se a regra mudar, ajuste essa função.
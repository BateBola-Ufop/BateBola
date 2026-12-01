# Componentes comuns (front-end)

Ficam em `lib/core/widgets/` e valem para todas as telas. Antes de criar um
widget novo, veja se já existe um aqui. Cores e espaçamentos vêm de
`lib/core/theme/` (nunca use valores soltos nas telas).

| Componente | Arquivo | Uso |
| --- | --- | --- |
| `AppPrimaryButton`, `AppSecondaryButton` | `app_buttons.dart` | Botões da tela |
| `AppTextField` | `app_text_field.dart` | Campo de texto com rótulo e asterisco de obrigatório |
| `AppPhoneField` | `app_phone_field.dart` | Celular com DDD, máscara `(00) 00000-0000` |
| `AppDateField` | `app_date_field.dart` | Campo que abre o seletor de data, em português (exibe dd/MM/aaaa) |
| `LoadingView` | `state_views.dart` | Estado de carregamento |
| `ErrorView` | `state_views.dart` | Estado de erro, com botão "Tentar novamente" (`onRetry`) |
| `EmptyView` | `state_views.dart` | Estado vazio, com ação opcional |
| `PageBody` | `lib/core/layout/page_body.dart` | Corpo de página com largura máxima e rolagem |

## Validadores e formatação

- `Validators.required`, `Validators.phone` e `Validators.onlyDigits` em `lib/core/utils/validators.dart`.
- Para guardar o telefone padronizado, use `Validators.onlyDigits(controller.text)`.
- `Formatters.date` e `Formatters.dateLong` em `lib/core/utils/formatters.dart`.
- `hojeEmBrasilia()` em `lib/core/utils/data_hora.dart`. Veja `docs/idioma-e-datas.md`.
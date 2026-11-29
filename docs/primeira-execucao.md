# Primeira execução (Windows)

Passo a passo para quem nunca rodou o BateBola na própria máquina. O resumo está no [README](../README.md#-como-rodar).

> Os comandos são para o **PowerShell** ou para o terminal do VS Code.
> Sempre que o guia fala em "pasta do projeto", é a pasta que tem o `pubspec.yaml`.

---

## 1. Instalar as ferramentas (só uma vez)

| Ferramenta | Para quê | Como instalar |
| --- | --- | --- |
| Git | Clonar e enviar código | [git-scm.com](https://git-scm.com/download/win) |
| VS Code | Editor | [code.visualstudio.com](https://code.visualstudio.com) |
| Extensão **Flutter**, da Dart Code | Rodar e depurar pelo editor | Aba Extensões do VS Code. Ela instala a extensão Dart junto |
| Flutter SDK | Compilar a aplicação | Veja o passo abaixo |
| Google Chrome | Abrir a aplicação | [google.com/chrome](https://www.google.com/chrome) |
| Node.js (opcional) | Supabase CLI. Só quem mexe no banco precisa | [nodejs.org](https://nodejs.org) |

### Instalar o Flutter pelo VS Code

1. No VS Code, pressione `Ctrl+Shift+P` e escolha **Flutter: New Project**.
2. Clique em **Download SDK** e escolha uma pasta sem espaços nem acentos, por exemplo `C:\src`.
3. Aceite **Add SDK to PATH**.
4. **Feche e abra o terminal de novo** e confira:

```powershell
flutter doctor
```

Para este projeto, basta aparecer `[√]` nas linhas abaixo:

```
[√] Flutter
[√] Chrome - develop for the web
```

Confira também a versão com `flutter --version`. O grupo usa o **Flutter 3.50.1** (Dart 3.14); com uma versão mais antiga, o projeto não compila (ele usa o pacote `material_ui`). Para atualizar:

```powershell
flutter upgrade
```

O `[X]` em **Android toolchain** e em **Visual Studio** pode ser ignorado. Eles servem para gerar aplicativo de celular e de Windows, que este projeto não usa.

---

## 2. Clonar o repositório

```powershell
git clone https://github.com/JasminCordeiro/BateBola.git
cd BateBola
```

---

## 3. Rodar a aplicação

Entre na pasta do projeto, a que tem o `pubspec.yaml`, e baixe as dependências:

```powershell
flutter pub get
```

Depois rode:

```powershell
flutter run -d chrome
```

- A primeira execução demora, porque baixa o Web SDK e compila tudo.
- O Flutter **abre sozinho uma janela nova do Chrome**, com um perfil separado (sem as suas abas e extensões). A aplicação está nessa janela, em `localhost:<porta>`. A porta muda a cada execução.
- Os endereços `ws://127.0.0.1:...` e `.../devtools/...` que aparecem no terminal **não são a aplicação**. São o depurador e o DevTools.

### Teclas do terminal enquanto a aplicação roda

| Tecla | O que faz |
| --- | --- |
| `r` | Hot reload: aplica a mudança no código sem perder o estado da tela |
| `R` | Hot restart: reinicia a aplicação do zero |
| `q` | Encerra |

### URL fixa (opcional)

Para abrir no seu Chrome normal, ou em outro navegador, sempre no mesmo endereço:

```powershell
flutter run -d web-server --web-port 8080
```

Depois abra <http://localhost:8080>. Nesse modo, depois de apertar `r` no terminal, recarregue a página no navegador.

---

## 4. Conectar ao Supabase

Quando a aplicação já estiver usando o banco (a partir da T04), ela precisa da URL e da chave pública do Supabase. Elas **não ficam no repositório**: são passadas na hora de rodar.

```powershell
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://SEU-PROJETO.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=SUA_ANON_KEY
```

- No PowerShell, a quebra de linha usa a crase (`` ` ``), e não a barra invertida (`\`).
- Peça a URL e a chave `anon` ao responsável pelo banco ou copie do painel do Supabase, em **Project Settings → API**.
- Nunca use a chave `service_role` na aplicação.

---

## 5. Antes de abrir um pull request

Rode na pasta do projeto:

```powershell
flutter analyze
```

```powershell
dart format .
```

```powershell
flutter test
```

O `flutter analyze` precisa terminar com `No issues found!`, e os testes precisam passar. Esses são os mesmos critérios da [Definition of Done](../CONTRIBUTING.md).

---

## 6. Testar o pull request de outra pessoa

Troque `80` pelo número do PR. Com o [GitHub CLI](https://cli.github.com) instalado:

```powershell
gh pr checkout 80
```

Sem o GitHub CLI:

```powershell
git fetch origin pull/80/head:pr-80
git switch pr-80
```

Depois rode os passos da seção 3.

O `flutter pub get` pode alterar o `pubspec.lock` e alguns arquivos `generated_plugin*`. Para voltar para a sua branch sem levar essas mudanças:

```powershell
git restore .
git switch main
```

> O `git restore .` apaga **todas** as mudanças não commitadas. Confira antes com `git status`.

---

## 7. Problemas comuns

| Mensagem | Causa | Solução |
| --- | --- | --- |
| `Expected to find project root in current working directory` | O terminal não está na pasta do projeto | `cd` até a pasta que tem o `pubspec.yaml` |
| `flutter` não é reconhecido como comando | O terminal foi aberto antes de o Flutter entrar no PATH | Feche e abra o terminal, ou o VS Code |
| `No supported devices connected` / Chrome não aparece | O Flutter não achou o Chrome | Instale o Chrome, ou aponte a variável `CHROME_EXECUTABLE` para o `chrome.exe` |
| Página em branco depois de uma mudança | O hot reload não pegou a alteração | Aperte `R` no terminal ou `Ctrl+F5` no navegador |
| `Failed to bind web development server` | A porta 8080 já está em uso | Use outra porta: `--web-port 8081` |
| `[X] Android toolchain` / `[X] Visual Studio` | Não precisamos deles | Pode ignorar |

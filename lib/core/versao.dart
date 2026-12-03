/// Versão da aplicação, mostrada no rodapé para saber o que está publicado.
///
/// O workflow de publicação (`deploy.yml`) passa os valores no build:
/// `APP_VERSION` vem do `version:` do pubspec.yaml e `APP_COMMIT` é o commit
/// publicado. Rodando na máquina, sem os `--dart-define`, aparece "dev".
const versaoApp = String.fromEnvironment('APP_VERSION', defaultValue: 'dev');

const commitApp = String.fromEnvironment('APP_COMMIT');

/// Texto do rodapé, por exemplo "Versão 1.0.0 (a1b2c3d)".
String rotuloVersao({String versao = versaoApp, String commit = commitApp}) =>
    commit.isEmpty ? 'Versão $versao' : 'Versão $versao ($commit)';

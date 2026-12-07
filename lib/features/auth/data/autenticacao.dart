import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_config.dart';

/// Erro ao entrar, com a mensagem já em português.
class AutenticacaoException implements Exception {
  const AutenticacaoException(this.mensagem);

  final String mensagem;

  @override
  String toString() => 'AutenticacaoException: $mensagem';
}

/// Resultado do cadastro do proprietário (T67).
enum ResultadoCadastro {
  /// A conta foi criada e a pessoa já entrou.
  logado,

  /// A conta foi criada, mas o Supabase pede para confirmar o e-mail antes
  /// de entrar.
  confirmarEmail,
}

/// Dados do "Meu perfil" do proprietário. Campos que a conta ainda não tem
/// vêm vazios.
class PerfilProprietario {
  const PerfilProprietario({
    this.nomeCompleto = '',
    this.telefone = '',
    this.nomeEspaco = '',
  });

  final String nomeCompleto;

  /// Só dígitos, com DDD.
  final String telefone;
  final String nomeEspaco;

  PerfilProprietario copiaCom({
    String? nomeCompleto,
    String? telefone,
    String? nomeEspaco,
  }) => PerfilProprietario(
    nomeCompleto: nomeCompleto ?? this.nomeCompleto,
    telefone: telefone ?? this.telefone,
    nomeEspaco: nomeEspaco ?? this.nomeEspaco,
  );
}

/// Login do proprietário (T18, T19). Avisa quem escuta (o roteador) quando a
/// pessoa entra ou sai, para proteger a área restrita.
abstract class Autenticacao extends ChangeNotifier {
  /// Autenticação usada pelo app: o Supabase quando as chaves foram informadas
  /// no build, senão a simulada. Os testes podem trocar.
  static Autenticacao atual = supabaseConfigurado
      ? AutenticacaoSupabase()
      : AutenticacaoSimulada();

  bool get logado;

  /// E-mail de quem entrou (cabeçalho do menu do avatar); `null` sem login.
  String? get email;

  /// Nome do espaço informado no cadastro (T66), se houver.
  String? get nomeEspaco;

  /// Entra com e-mail e senha ou lança [AutenticacaoException].
  Future<void> entrar({required String email, required String senha});

  /// Cria a conta do proprietário (T67) ou lança [AutenticacaoException].
  Future<ResultadoCadastro> cadastrar({
    required String nomeEspaco,
    required String email,
    required String senha,
  });

  Future<void> sair();

  /// Dados do "Meu perfil" da conta que está logada.
  Future<PerfilProprietario> carregarPerfil();

  /// Grava nome completo e telefone (só dígitos) da conta.
  Future<void> salvarPerfil({
    required String nomeCompleto,
    required String telefone,
  });

  /// Grava o nome do espaço, mostrado nos anúncios das quadras do dono.
  Future<void> salvarNomeEspaco(String nomeEspaco);
}

/// Login pelo Supabase Auth. A conta precisa estar na tabela `proprietarios`;
/// quem se cadastra pelo site entra nela pelo gatilho do banco (T66).
class AutenticacaoSupabase extends Autenticacao {
  AutenticacaoSupabase() {
    _inscricao = _auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _inscricao;

  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  bool get logado => _auth.currentSession != null;

  @override
  String? get email => _auth.currentUser?.email;

  @override
  String? get nomeEspaco {
    final nome = _auth.currentUser?.userMetadata?['nome_espaco'];
    return nome is String && nome.trim().isNotEmpty ? nome.trim() : null;
  }

  @override
  Future<void> entrar({required String email, required String senha}) async {
    try {
      await _auth.signInWithPassword(email: email.trim(), password: senha);
    } on AuthException {
      throw const AutenticacaoException('E-mail ou senha incorretos.');
    } catch (_) {
      throw const AutenticacaoException(
        'Não foi possível entrar. Verifique a conexão e tente de novo.',
      );
    }

    final proprietario = await Supabase.instance.client.rpc<bool>(
      'is_proprietario',
    );
    if (!proprietario) {
      await _auth.signOut();
      throw const AutenticacaoException(
        'Esta conta não tem acesso à área do proprietário.',
      );
    }
  }

  @override
  Future<ResultadoCadastro> cadastrar({
    required String nomeEspaco,
    required String email,
    required String senha,
  }) async {
    final AuthResponse resposta;
    try {
      resposta = await _auth.signUp(
        email: email.trim(),
        password: senha,
        // Lidos pelo gatilho que cria a linha em `proprietarios`.
        data: {'tipo': 'proprietario', 'nome_espaco': nomeEspaco.trim()},
        emailRedirectTo: _enderecoDeEntrar(),
      );
    } on AuthException catch (erro) {
      throw AutenticacaoException(_mensagemDoCadastro(erro));
    } catch (_) {
      throw const AutenticacaoException(
        'Não foi possível criar a conta. Verifique a conexão e tente de novo.',
      );
    }

    // Com a proteção contra enumeração de e-mails, um e-mail já usado volta
    // como usuário sem identidades, em vez de erro.
    if (resposta.user?.identities?.isEmpty ?? false) {
      throw const AutenticacaoException(_emailEmUso);
    }
    return resposta.session != null
        ? ResultadoCadastro.logado
        : ResultadoCadastro.confirmarEmail;
  }

  static const _emailEmUso =
      'Já existe uma conta com este e-mail. Entre com ela ou use outro e-mail.';

  static String _mensagemDoCadastro(AuthException erro) {
    final codigo = erro.code ?? '';
    if (codigo == 'user_already_exists' || codigo == 'email_exists') {
      return _emailEmUso;
    }
    if (codigo == 'weak_password') {
      return 'Senha fraca. Use pelo menos 6 caracteres, com letras e números.';
    }
    if (codigo == 'signup_disabled') {
      return 'O cadastro de novos proprietários está desativado no momento.';
    }
    if (codigo == 'over_email_send_rate_limit') {
      return 'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.';
    }
    return 'Não foi possível criar a conta. Confira os dados e tente de novo.';
  }

  /// Volta para a tela de entrar depois de confirmar o e-mail. O endereço
  /// precisa estar nas Redirect URLs do Supabase.
  static String _enderecoDeEntrar() =>
      '${Uri.base.origin}${Uri.base.path}#/proprietario/entrar';

  @override
  Future<void> sair() => _auth.signOut();

  SupabaseClient get _cliente => Supabase.instance.client;

  @override
  Future<PerfilProprietario> carregarPerfil() async {
    final linhas = await _cliente.rpc<List<dynamic>>('meu_perfil_proprietario');
    if (linhas.isEmpty) return PerfilProprietario(nomeEspaco: nomeEspaco ?? '');
    final linha = linhas.first as Map<String, dynamic>;
    String texto(String coluna) => ((linha[coluna] as String?) ?? '').trim();
    return PerfilProprietario(
      nomeCompleto: texto('nome_completo'),
      telefone: texto('telefone'),
      nomeEspaco: texto('nome_espaco'),
    );
  }

  @override
  Future<void> salvarPerfil({
    required String nomeCompleto,
    required String telefone,
  }) => _cliente.rpc<void>(
    'salvar_perfil_proprietario',
    params: {'p_nome_completo': nomeCompleto.trim(), 'p_telefone': telefone},
  );

  @override
  Future<void> salvarNomeEspaco(String nomeEspaco) async {
    await _cliente.rpc<void>(
      'salvar_nome_espaco',
      params: {'p_nome_espaco': nomeEspaco.trim()},
    );
    // Mantém o nome do menu do avatar (vem dos metadados da sessão) em dia.
    await _auth.updateUser(
      UserAttributes(data: {'nome_espaco': nomeEspaco.trim()}),
    );
  }

  @override
  void dispose() {
    _inscricao.cancel();
    super.dispose();
  }
}

/// Login de demonstração, usado sem as chaves do Supabase (na máquina e nos
/// testes). Aceita qualquer e-mail válido com senha de 6 caracteres ou mais.
class AutenticacaoSimulada extends Autenticacao {
  AutenticacaoSimulada({bool logado = false}) {
    _logado = logado;
    if (logado) _email = 'proprietario@exemplo.com';
  }

  bool _logado = false;
  String? _email;
  String? _nomeEspaco;

  @override
  bool get logado => _logado;

  @override
  String? get email => _logado ? _email : null;

  @override
  String? get nomeEspaco => _logado ? _nomeEspaco : null;

  @override
  Future<void> entrar({required String email, required String senha}) async {
    if (!email.contains('@') || senha.length < 6) {
      throw const AutenticacaoException('E-mail ou senha incorretos.');
    }
    _logado = true;
    _email = email.trim();
    notifyListeners();
  }

  /// E-mails já cadastrados nesta sessão de demonstração.
  final _emails = <String>{};

  @override
  Future<ResultadoCadastro> cadastrar({
    required String nomeEspaco,
    required String email,
    required String senha,
  }) async {
    final chave = email.trim().toLowerCase();
    if (_emails.contains(chave)) {
      throw const AutenticacaoException(
        'Já existe uma conta com este e-mail. Entre com ela ou use outro e-mail.',
      );
    }
    _emails.add(chave);
    _logado = true;
    _email = email.trim();
    _nomeEspaco = nomeEspaco.trim().isEmpty ? null : nomeEspaco.trim();
    notifyListeners();
    return ResultadoCadastro.logado;
  }

  @override
  Future<void> sair() async {
    _logado = false;
    notifyListeners();
  }

  PerfilProprietario _perfil = const PerfilProprietario();

  @override
  Future<PerfilProprietario> carregarPerfil() async =>
      _perfil.copiaCom(nomeEspaco: _nomeEspaco ?? '');

  @override
  Future<void> salvarPerfil({
    required String nomeCompleto,
    required String telefone,
  }) async {
    _perfil = _perfil.copiaCom(
      nomeCompleto: nomeCompleto.trim(),
      telefone: telefone,
    );
  }

  @override
  Future<void> salvarNomeEspaco(String nomeEspaco) async {
    _nomeEspaco = nomeEspaco.trim();
    notifyListeners();
  }
}

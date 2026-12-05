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

/// Login do proprietário (T18, T19). Avisa quem escuta (o roteador) quando a
/// pessoa entra ou sai, para proteger a área restrita.
abstract class Autenticacao extends ChangeNotifier {
  /// Autenticação usada pelo app: o Supabase quando as chaves foram informadas
  /// no build, senão a simulada. Os testes podem trocar.
  static Autenticacao atual = supabaseConfigurado
      ? AutenticacaoSupabase()
      : AutenticacaoSimulada();

  bool get logado;

  /// Entra com e-mail e senha ou lança [AutenticacaoException].
  Future<void> entrar({required String email, required String senha});

  Future<void> sair();
}

/// Login pelo Supabase Auth. A conta precisa estar na tabela `proprietarios`
/// (P7: a equipe cria a conta do proprietário).
class AutenticacaoSupabase extends Autenticacao {
  AutenticacaoSupabase() {
    _inscricao = _auth.onAuthStateChange.listen((_) => notifyListeners());
  }

  late final StreamSubscription<AuthState> _inscricao;

  GoTrueClient get _auth => Supabase.instance.client.auth;

  @override
  bool get logado => _auth.currentSession != null;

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
  Future<void> sair() => _auth.signOut();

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
  }

  bool _logado = false;

  @override
  bool get logado => _logado;

  @override
  Future<void> entrar({required String email, required String senha}) async {
    if (!email.contains('@') || senha.length < 6) {
      throw const AutenticacaoException('E-mail ou senha incorretos.');
    }
    _logado = true;
    notifyListeners();
  }

  @override
  Future<void> sair() async {
    _logado = false;
    notifyListeners();
  }
}

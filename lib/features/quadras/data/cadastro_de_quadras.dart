import 'package:material_ui/material_ui.dart';

import 'quadras_repositorio.dart';

/// Se o proprietário logado já concluiu o cadastro de pelo menos uma quadra.
/// Vem dos dados da conta (as quadras dela), então vale ao recarregar a
/// página ou entrar de novo. Rascunho não conta: ele fica só no navegador e
/// só vira quadra quando o cadastro é publicado.
///
/// O cabeçalho usa isto para mostrar o atalho "Gerenciar Quadras".
class CadastroDeQuadras extends ChangeNotifier {
  /// Usado pelo app; os testes podem trocar.
  static CadastroDeQuadras atual = CadastroDeQuadras();

  bool _concluido = false;
  int _consulta = 0;

  bool get concluido => _concluido;

  /// Consulta as quadras da conta logada. Uma consulta mais nova vence uma
  /// anterior que ainda não voltou (por exemplo, ao trocar de conta). Se a
  /// consulta falhar, o atalho continua como estava.
  Future<void> atualizar() async {
    final minha = ++_consulta;
    try {
      final quadras = await QuadrasRepositorio.atual.todas();
      if (minha == _consulta) _definir(quadras.isNotEmpty);
    } catch (_) {
      // Sem resposta, mantém o estado atual.
    }
  }

  /// A primeira quadra acabou de ser cadastrada: mostra o atalho na hora,
  /// sem esperar uma nova consulta.
  void marcarConcluido() {
    _consulta++;
    _definir(true);
  }

  /// Sem login de proprietário não há atalho.
  void limpar() {
    _consulta++;
    _definir(false);
  }

  void _definir(bool valor) {
    if (_concluido == valor) return;
    _concluido = valor;
    notifyListeners();
  }
}

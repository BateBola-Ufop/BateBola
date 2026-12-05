import 'dart:convert';

import '../../../core/utils/armazenamento/armazenamento_local.dart';
import '../domain/reserva.dart';

/// Reservas feitas neste navegador (Minhas reservas, mudança #121). Ficam no
/// localStorage: não precisam de login e não saem do aparelho.
class ReservasDoAparelho {
  ReservasDoAparelho._();

  static const _chave = 'batebola.minhas_reservas';

  /// Quantas reservas guardar no máximo (as mais recentes).
  static const limite = 50;

  /// Guarda a reserva (substitui a de mesmo id).
  static void salvar(Reserva reserva) {
    final atuais = listar().where((r) => r.id != reserva.id).toList()
      ..add(reserva);
    final ultimas = atuais.length > limite
        ? atuais.sublist(atuais.length - limite)
        : atuais;
    gravarLocal(_chave, jsonEncode([for (final r in ultimas) r.paraJson()]));
  }

  /// Reservas guardadas, na ordem em que foram feitas.
  static List<Reserva> listar() {
    final texto = lerLocal(_chave);
    if (texto == null || texto.isEmpty) return [];
    try {
      final lista = jsonDecode(texto);
      if (lista is! List) return [];
      return [for (final item in lista) ?Reserva.deJson(item)];
    } catch (_) {
      return [];
    }
  }
}

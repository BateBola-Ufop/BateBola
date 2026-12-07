import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../servico_localizacao.dart';

/// Tempo máximo esperando o aparelho, depois de a pessoa permitir.
const _tempoPosicao = Duration(seconds: 10);

/// Tempo máximo no total, contando a pessoa decidir no aviso do navegador.
const _tempoTotal = Duration(seconds: 30);

/// Tempo máximo esperando o serviço de endereços.
const _tempoRede = Duration(seconds: 10);

/// Pede a posição ao navegador; na primeira vez, ele pergunta à pessoa se
/// pode usar a localização.
Future<Posicao> obterPosicao() {
  final completer = Completer<Posicao>();
  void falhar(MotivoFalhaLocalizacao motivo) {
    if (!completer.isCompleted) {
      completer.completeError(FalhaLocalizacao(motivo));
    }
  }

  try {
    web.window.navigator.geolocation.getCurrentPosition(
      ((web.GeolocationPosition posicao) {
        if (completer.isCompleted) return;
        completer.complete((
          latitude: posicao.coords.latitude.toDouble(),
          longitude: posicao.coords.longitude.toDouble(),
        ));
      }).toJS,
      ((web.GeolocationPositionError erro) {
        falhar(switch (erro.code) {
          1 => MotivoFalhaLocalizacao.negada,
          3 => MotivoFalhaLocalizacao.tempoEsgotado,
          _ => MotivoFalhaLocalizacao.indisponivel,
        });
      }).toJS,
      web.PositionOptions(
        enableHighAccuracy: false,
        timeout: _tempoPosicao.inMilliseconds,
        // Uma posição de até 10 minutos atrás serve para achar a cidade.
        maximumAge: const Duration(minutes: 10).inMilliseconds,
      ),
    );
  } catch (_) {
    // Navegador sem geolocalização ou página fora de HTTPS.
    falhar(MotivoFalhaLocalizacao.indisponivel);
  }
  return completer.future.timeout(
    _tempoTotal,
    onTimeout: () =>
        throw const FalhaLocalizacao(MotivoFalhaLocalizacao.tempoEsgotado),
  );
}

/// Busca o [endereco] e devolve o JSON da resposta.
Future<Object?> buscarJson(Uri endereco) async {
  try {
    final resposta = await web.window
        .fetch(endereco.toString().toJS)
        .toDart
        .timeout(_tempoRede);
    if (!resposta.ok) {
      throw const FalhaLocalizacao(MotivoFalhaLocalizacao.semConexao);
    }
    final texto = await resposta.text().toDart.timeout(_tempoRede);
    return jsonDecode(texto.toDart);
  } on FalhaLocalizacao {
    rethrow;
  } catch (_) {
    throw const FalhaLocalizacao(MotivoFalhaLocalizacao.semConexao);
  }
}

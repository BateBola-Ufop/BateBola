import 'dart:math' as math;

import 'package:batebola/features/agendamento/presentation/widgets/chuva_fisica.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Monte final numa seção de [largura] × 600.
List<(Offset, double)> _monte(double largura) {
  final chuva = SimulacaoChuva(alturaPilha: 230, margemChao: 12)
    ..ajustarArea(Size(largura, 600), Offset(largura * 0.9, 84))
    ..assentarDireto();
  expect(chuva.assentou, isTrue);
  return chuva.bolinhas;
}

void main() {
  for (final largura in [1440.0, 390.0]) {
    test('em $largura px, as bolinhas param dentro da seção, sem '
        'atravessar umas às outras, na faixa de baixo', () {
      final bolinhas = _monte(largura);
      expect(bolinhas, hasLength(largura < 700 ? 83 : 150));

      for (final (c, r) in bolinhas) {
        expect(c.dx - r, greaterThanOrEqualTo(-0.5));
        expect(c.dx + r, lessThanOrEqualTo(largura + 0.5));
        expect(c.dy + r, lessThanOrEqualTo(600 - 12 + 0.5));
        // O topo do monte fica perto da faixa de 230 px, longe do texto.
        expect(c.dy - r, greaterThan(600 - 12 - 230 * 1.6));
      }

      var maiorSobreposicao = 0.0;
      for (var i = 0; i < bolinhas.length; i++) {
        for (var j = i + 1; j < bolinhas.length; j++) {
          final (a, ra) = bolinhas[i];
          final (b, rb) = bolinhas[j];
          final sobra = ra + rb - (a - b).distance;
          maiorSobreposicao = math.max(maiorSobreposicao, sobra / (ra + rb));
        }
      }
      expect(maiorSobreposicao, lessThan(0.08));
    });
  }

  test('antes de começar, não desenha nada', () {
    final chuva = SimulacaoChuva()
      ..ajustarArea(const Size(1440, 600), const Offset(1290, 84));
    chuva.avancar(500);
    expect(chuva.bolinhas, isEmpty);
    expect(chuva.assentou, isFalse);
  });

  test('avançando o tempo, a chuva termina sozinha', () {
    final chuva = SimulacaoChuva()
      ..ajustarArea(const Size(1440, 600), const Offset(1290, 84))
      ..comecar();
    var ms = 0;
    while (!chuva.assentou && ms < 10000) {
      chuva.avancar(16);
      ms += 16;
    }
    expect(chuva.assentou, isTrue);
    expect(ms, lessThanOrEqualTo(5600));
    expect(chuva.bolinhas, hasLength(150));
  });

  test('o cursor empurra as bolinhas do monte e elas voltam a assentar', () {
    final chuva = SimulacaoChuva()
      ..ajustarArea(const Size(1440, 600), const Offset(1290, 84))
      ..assentarDireto();
    expect(chuva.quieta, isTrue);

    // Centro de uma bolinha do monte: o cursor cai bem em cima dela.
    final (alvo, _) = chuva.bolinhas.reduce(
      (a, b) => a.$1.dy < b.$1.dy ? a : b,
    );
    final antes = chuva.bolinhas;
    chuva.empurrar(alvo);
    expect(chuva.quieta, isFalse);

    var ms = 0;
    while (!chuva.quieta && ms < 5000) {
      chuva.avancar(16);
      ms += 16;
    }
    expect(chuva.quieta, isTrue);

    // Nenhuma bolinha ficou dentro do raio do cursor, e algumas se moveram.
    var moveram = 0;
    final depois = chuva.bolinhas;
    for (var i = 0; i < depois.length; i++) {
      if ((depois[i].$1 - antes[i].$1).distance > 5) moveram++;
    }
    expect(moveram, greaterThan(3));
  });
}

enum DiaSemana {
  domingo, segunda, terca, quarta, quinta, sexta, sabado;

  /// Valor gravado no banco: 0 = domingo ... 6 = sábado.
  int get valor => index;

  static DiaSemana deValor(int v) => values[v];

  /// DateTime.weekday vai de 1 (segunda) a 7 (domingo), diferente do banco.
  static DiaSemana deData(DateTime d) => values[d.weekday % 7];
}
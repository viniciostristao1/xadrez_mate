import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/equacao.dart';
import 'package:xadrez_mate/engine/equacao_partida.dart';

Numero n(int v, [CorCarta c = CorCarta.prata]) => Numero(v, c);

void main() {
  test('× e ÷ vêm antes de + e −; dividir por zero invalida', () {
    expect(
        calcular([2, 5, 10, 0], [Op.menos, Op.dividir, Op.mais]), 1.5);
    expect(calcular([1, 0], [Op.dividir]), isNull);
  });

  test('melhor conta usa todas as cartas e a raiz', () {
    final m = Mao(numeros: [n(9), n(4), n(8), n(8)], raizes: 1);
    final c = melhorConta(m, Alvo.baixo)!;
    expect(c.termos.length, 4);
    expect(c.termos.fold<int>(0, (s, t) => s + t.raizes), 1);
    expect(distancia(c, Alvo.baixo), lessThan(1));
  });

  test('empate: Alto favorece o maior número, Baixo o menor', () {
    final a = Mao(numeros: [n(10), n(2)]);
    final b = Mao(numeros: [n(9), n(1)]);
    expect(comparar(Alvo.alto, 1, a, 1, b), greaterThan(0));
    expect(comparar(Alvo.baixo, 1, a, 1, b), lessThan(0));
  });

  test('divisão do pote', () {
    final m0 = Mao(numeros: [n(1)]), m1 = Mao(numeros: [n(2)]);
    Conta c(int v) => Conta([Termo(n(v))], const []);
    // lados diferentes: metade para cada
    expect(
        repartir(10, Declaracao(baixo: c(1)), m0, Declaracao(alto: c(10)), m1),
        [5, 5]);
    // mesmo lado: o mais perto leva tudo
    expect(
        repartir(10, Declaracao(alto: c(10)), m0, Declaracao(alto: c(9)), m1),
        [10, 0]);
    // "os dois" que perde o lado disputado perde o pote
    expect(
        repartir(10, Declaracao(baixo: c(1), alto: c(5)), m0,
            Declaracao(alto: c(9)), m1),
        [0, 10]);
  });

  test('partidas inteiras conservam as 40 fichas e montam mãos válidas', () {
    for (var semente = 0; semente < 40; semente++) {
      final r = Random(semente);
      final p = Partida(random: r, rivalForte: false);
      for (var passo = 0; passo < 600 && !p.acabou; passo++) {
        if (p.vezesPendente) {
          final ops = p.maos[jogador].descartesDeVezes;
          p.escolherDescarte(ops[r.nextInt(ops.length)]);
        } else if (p.fase == Fase.fim) {
          p.novaRodada();
        } else if (p.fase == Fase.contas) {
          for (final m in p.maos) {
            expect(m.numeros.length, 4);
            expect(m.ops.length, 3);
          }
          p.revelar(Declaracao(
              baixo: melhorConta(p.maos[jogador], Alvo.baixo)));
        } else if (p.vez == rival) {
          p.jogarRival();
        } else if (p.maxAumento > 0 && r.nextInt(3) == 0) {
          p.aumentar(1 + r.nextInt(p.maxAumento));
        } else {
          p.pagar();
        }
        expect(p.fichas[0] + p.fichas[1] + p.pote, 40);
        expect(p.fichas[0], greaterThanOrEqualTo(0));
        expect(p.fichas[1], greaterThanOrEqualTo(0));
      }
    }
  });

  test('o rival forte joga sem travar', () {
    final p = Partida(random: Random(3))..novaRodada();
    if (p.vezesPendente) p.escolherDescarte(null);
    final c = p.chancesDoRival(amostras: 10);
    expect(c.every((x) => x >= 0 && x <= 1), isTrue);
  });
}

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/equacao.dart';
import 'package:xadrez_mate/engine/equacao_partida.dart';
import 'package:xadrez_mate/engine/equacao_rascunho.dart';
import 'package:xadrez_mate/screens/equacao_mao_screen.dart';
import 'package:xadrez_mate/widgets/equacao_cartas.dart';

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
          p.guardarContas(Declaracao(
              baixo: melhorConta(p.maos[jogador], Alvo.baixo)));
        } else if (p.fase == Fase.escolha) {
          p.escolherLado({Alvo.baixo});
          p.revelar(p.minhasContas!);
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
      // o histórico de rodadas fecha com as fichas do jogador
      if (p.fase == Fase.fim) {
        expect(p.historico.fold<int>(0, (a, b) => a + b), p.fichas[0] - 20);
      }
    }
  });

  test('× não pode ser recusado e cada número leva no máximo uma √', () {
    expect(Mao().descartesDeVezes, [Op.mais, Op.menos]);
    final m = Mao(numeros: [n(9), n(4), n(8), n(8)], raizes: 2);
    for (final a in Alvo.values) {
      expect(melhorConta(m, a)!.termos.every((t) => t.raizes <= 1), isTrue);
    }
  });

  test('a aposta final vem depois das contas; sem conta a mão continua', () {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    while (p.fase == Fase.aposta1) {
      p.pagar();
    }
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    expect(p.fase, Fase.contas);
    p.guardarContas(const Declaracao());
    expect(p.fase, Fase.aposta2);
    while (p.fase == Fase.aposta2) {
      p.pagar();
    }
    // lado travado; a conta é completada na revelação
    p.escolherLado({Alvo.baixo});
    expect(p.fase, Fase.completar);
    p.revelar(Declaracao(baixo: melhorConta(p.maos[jogador], Alvo.baixo)));
    expect(p.fase, Fase.fim);
    expect(p.fichas[0] + p.fichas[1], 40);
  });

  test('pote ímpar dividido: a ficha que sobra é descartada', () {
    final m = Mao(numeros: [n(10), n(9), n(1), n(8)]);
    final o = Mao(numeros: [n(5), n(5), n(2), n(3)]);
    expect(
        repartir(7, Declaracao(baixo: melhorConta(m, Alvo.baixo)), m,
            Declaracao(alto: melhorConta(o, Alvo.alto)), o),
        [3, 3]);
  });

  test('depois da 1ª mão, quem começa alterna', () {
    final p = Partida(random: Random(2), rivalForte: false)..novaRodada();
    final primeiro = p.quemComeca;
    for (var mao = 1; mao < 4; mao++) {
      if (p.vezesPendente) {
        p.escolherDescarte(p.maos[0].descartesDeVezes.first);
      }
      p.desistir();
      p.novaRodada();
      expect(p.quemComeca, mao.isOdd ? 1 - primeiro : primeiro);
    }
  });

  test('a fechada é número e a carta especial extra sai do baralho', () {
    for (var s = 0; s < 200; s++) {
      final p = Partida(random: Random(s), rivalForte: false)..novaRodada();
      while (p.vezesPendente) {
        p.escolherDescarte(p.maos[0].descartesDeVezes.first);
      }
      final especiais = p.baralho.where((c) => c.numero == null).length;
      final naMao = p.maos.fold<int>(
          0,
          (t, m) => t + m.raizes + m.ops.where((o) => o == Op.vezes).length);
      // 8 especiais: no baralho, na mão ou descartadas; nunca a mais
      expect(especiais + naMao, lessThanOrEqualTo(8));
      expect(p.maos.every((m) => m.numeros.length == 3), isTrue);
    }
  });

  test('o sorteio decide quem começa', () {
    for (var s = 0; s < 20; s++) {
      final p = Partida(random: Random(s), rivalForte: false)..novaRodada();
      if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
      final maior =
          p.ordem[jogador].forca > p.ordem[rival].forca ? jogador : rival;
      expect(p.vez, maior);
    }
  });

  test('os números do tutorial batem com o motor', () {
    Mao mao(List<String> c, {List<Op>? ops, int raizes = 0}) => Mao(
        numeros: [for (final s in c) cartaDoPasso(s)!],
        ops: ops,
        raizes: raizes);
    final eu = mao(cartasVoce, raizes: 1);
    final dele = mao(cartasRival,
        ops: [Op.mais, Op.vezes, Op.dividir]);
    String r(Mao m, Alvo a) => formatar(melhorConta(m, a)!.resultado);
    expect(r(eu, Alvo.baixo), '1,06');
    expect(r(eu, Alvo.alto), '18,65');
    expect(r(dele, Alvo.alto), '21,2');
    expect(r(dele, Alvo.baixo), '3,14');
    // os números citados nas frases são os do motor
    String d(Mao m, Alvo a) => formatar(distancia(melhorConta(m, a), a));
    String frase(Cena c) => passosMao.firstWhere((p) => p.cena == c).texto;
    expect(frase(Cena.contas),
        allOf(contains(d(eu, Alvo.baixo)), contains(d(eu, Alvo.alto))));
    expect(frase(Cena.mesmoLado),
        allOf(contains(r(eu, Alvo.baixo)), contains(r(dele, Alvo.baixo))));
    // as fichas de cada passo fecham em 40 com o pote (menos depois de pago)
    for (final p in passosMao.where((p) => p.cena == Cena.mesa)) {
      expect(p.pote + p.fichasVoce + p.fichasRival, 40, reason: p.titulo);
    }
  });

  test('o rival forte joga sem travar', () {
    final p = Partida(random: Random(3))..novaRodada();
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    final c = p.chancesDoRival(amostras: 10);
    expect(c.every((x) => x >= 0 && x <= 1), isTrue);
  });

  test('rascunho da divisão: o passo a passo termina no valor certo', () {
    for (var a = 0; a <= 10; a++) {
      for (var b = 1; b <= 10; b++) {
        final r = rascunhoDivisao(a, b);
        final exato = a / b;
        final txt = r.resultado.replaceAll(RegExp(r'[=≈… ]'), '').replaceAll(',', '.');
        expect(double.parse(txt), closeTo(exato, 0.01),
            reason: '$a ÷ $b → ${r.resultado}');
      }
    }
    final r = rascunhoDivisao(7, 8);
    expect(r.resultado, '= 0,875');
    expect(r.linhas.first, '8 não cabe em 7 → 0,');
    expect(rascunhoDivisao(10, 3).resultado, '≈ 3,333…');
    expect(rascunhoDivisao(4, 0).resultado, '—');
  });

  test('rascunho da raiz: exata nos quadrados, perto nos outros', () {
    for (final q in [0, 1, 4, 9]) {
      expect(rascunhoRaiz(q).resultado, '= ${sqrt(q).round()}');
    }
    for (var v = 0; v <= 10; v++) {
      final r = rascunhoRaiz(v);
      final txt = r.resultado.replaceAll(RegExp(r'[=≈ ]'), '').replaceAll(',', '.');
      expect(double.parse(txt), closeTo(sqrt(v), 0.03), reason: '√$v');
    }
    expect(rascunhoRaiz(7).resultado, '≈ 2,65');
  });
}

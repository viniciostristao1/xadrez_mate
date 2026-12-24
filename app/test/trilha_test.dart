import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/trilha.dart';
import 'package:xadrez_mate/engine/trilha_dica.dart';
import 'package:xadrez_mate/engine/trilha_ia.dart';
import 'package:xadrez_mate/engine/trilha_partida.dart';

const preto = CorTrilha.preto, branco = CorTrilha.branco;

JogadaTrilha poe(int para, [int? tira]) => (de: null, para: para, tira: tira);
JogadaTrilha move(int de, int para, [int? tira]) =>
    (de: de, para: para, tira: tira);

PosicaoTrilha posicao(
  List<int> pretas,
  List<int> brancas, {
  int mao = 0,
  CorTrilha vez = preto,
  int parado = 0,
}) => PosicaoTrilha.montada(
  pretas: pretas,
  brancas: brancas,
  maoPretas: mao,
  maoBrancas: mao,
  vez: vez,
  parado: parado,
);

/// Quantas sequências de [n] jogadas existem.
int contar(PosicaoTrilha p, int n) {
  if (p.fim != null) return 0;
  final js = p.jogadas();
  return n == 1
      ? js.length
      : js.fold(0, (t, j) => t + contar(p.aplicar(j), n - 1));
}

void main() {
  group('tabuleiro', () {
    test('voar é ir a um ponto que não é vizinho; pôr não é voar', () {
      expect(voouTrilha((de: 7, para: 13, tira: null)), isTrue);
      expect(voouTrilha((de: 0, para: 2, tira: null)), isTrue); // na linha
      expect(voouTrilha((de: 7, para: 4, tira: null)), isFalse);
      expect(voouTrilha((de: null, para: 13, tira: null)), isFalse);
    });

    test('24 pontos, 16 linhas, 32 ligações; cada ponto em duas linhas', () {
      expect(linhasTrilha.length, 16);
      expect(gradeTrilha.toSet().length, pontosTrilha);
      expect(paresTrilha.every((p) => p.length == 2), isTrue);
      expect(vizinhosTrilha.fold(0, (n, v) => n + contarBits(v)), 64);
      for (var a = 0; a < pontosTrilha; a++) {
        for (final b in pontosDe(vizinhosTrilha[a])) {
          expect(vizinhosTrilha[b] & 1 << a, isNot(0), reason: '$a-$b');
        }
      }
    });

    test('a diagonal e o vão do meio não ligam', () {
      expect(vizinhosTrilha[0] & 1 << 3, 0);
      expect(vizinhosTrilha[11] & 1 << 12, 0);
      expect(posicao([0, 3, 6], []).emTrilha(3), isFalse);
      expect(posicao([10, 11, 12], []).emTrilha(11), isFalse);
    });
  });

  test('todas as jogadas das primeiras rodadas, contadas à mão', () {
    // 24 · 23 · 22 · 21; na 5ª aparecem as primeiras trilhas, 16 linhas × 6
    // ordens × 420 jeitos das duas brancas, cada uma com uma captura a mais
    final p = PosicaoTrilha();
    expect(
      [for (var n = 1; n <= 4; n++) contar(p, n)],
      [24, 552, 12144, 255024],
    );
    expect(contar(p, 5), 255024 * 20 + 16 * 6 * 420);
  });

  test('confere com as regras refeitas em Python (tools/)', () {
    final ref =
        jsonDecode(File('test/data/trilha_reference.json').readAsStringSync())
            as List;
    expect(ref.length, greaterThan(400));
    final fins = <String>{};
    for (final (i, r) in ref.cast<Map<String, dynamic>>().indexed) {
      final p = PosicaoTrilha.montada(
        pretas: (r['p'] as List).cast(),
        brancas: (r['b'] as List).cast(),
        maoPretas: r['maos'][0] as int,
        maoBrancas: r['maos'][1] as int,
        vez: CorTrilha.values.byName(r['vez'] as String),
        parado: r['parado'] as int,
      );
      final f = p.fim, esperado = r['fim'] as List?;
      expect(
        f == null ? null : [f.vencedora?.name, f.motivo.name],
        esperado,
        reason: 'fim da posição $i',
      );
      if (f != null) fins.add(f.motivo.name);
      expect(
        {
          for (final j in p.jogadas())
            '${j.de ?? -1} ${j.para} ${j.tira ?? -1}',
        },
        {for (final j in r['jogadas'] as List) j.join(' ')},
        reason: 'jogadas da posição $i',
      );
    }
    expect(fins, {for (final m in MotivoFimTrilha.values) m.name});
  });

  group('regras da série', () {
    test('ninguém move antes de as 18 estarem no tabuleiro', () {
      var p = PosicaoTrilha();
      final ordem = [0, 1, 5, 2, 7, 3, 10, 4, 12, 6, 14, 8, 15, 9, 19, 11, 21];
      for (final para in ordem) {
        expect(p.jogadas().every((j) => j.de == null), isTrue);
        p = p.aplicar(poe(para));
      }
      expect((p.maoPretas, p.maoBrancas, p.vez), (0, 1, branco));
      p = p.aplicar(poe(23));
      expect(p.colocando, isFalse);
      expect(p.jogadas().every((j) => j.de != null), isTrue);
    });

    test('fechar ao pôr tira uma peça, e é obrigatório escolher qual', () {
      final p = posicao([0, 1], [10, 16], mao: 7);
      expect(p.permitida(poe(2)), isFalse);
      expect(p.permitida(poe(2, 10)), isTrue);
      expect(p.permitida(poe(5, 10)), isFalse, reason: 'não fechou nada');
      final d = p.aplicar(poe(2, 10));
      expect(pontosDe(d.brancas), [16]);
      expect(d.vivas(branco), 8);
    });

    test('peça em trilha não sai; a solta sai', () {
      final p = posicao([0, 1], [21, 22, 23, 10], mao: 5);
      expect(pontosDe(p.tiraveis(branco)), [10]);
      expect(p.permitida(poe(2, 22)), isFalse);
      expect(p.semTirar(null, 2).motivoTirar(22), MotivoTrilha.protegida);
      expect(p.semTirar(null, 2).motivoTirar(10), isNull);
    });

    test('move só ao vizinho; com três peças, a qualquer ponto vazio', () {
      final p = posicao([0, 5, 9, 22], [1, 10, 13, 16]);
      expect(pontosDe(p.destinos(9)), [21]);
      expect(p.motivoMover(9, 11), MotivoTrilha.longe);
      final voa = posicao([0, 5, 9], [1, 10, 13, 16]);
      expect(contarBits(voa.destinos(9)), 24 - 7);
      expect(voa.podeVoar(preto), isTrue);
    });

    test('com três no tabuleiro e peças na mão ainda não é voar', () {
      expect(posicao([0, 5, 9], [1, 10, 13], mao: 6).podeVoar(preto), isFalse);
    });

    test('abrir e fechar a mesma trilha tira outra peça', () {
      var p = posicao([3, 10, 18, 4, 22], [5, 13, 16, 14, 7]);
      p = p.aplicar(move(10, 9));
      p = p.aplicar(move(7, 6));
      p = p.aplicar(move(9, 10, 16));
      expect(p.noTabuleiro(branco), 4);
    });

    test('perde com duas peças, e perde sem ter para onde andar', () {
      final duas = posicao(
        [0, 8, 13, 17],
        [5, 16, 21],
      ).aplicar(move(13, 12, 5));
      expect(duas.fim, (vencedora: preto, motivo: MotivoFimTrilha.duasPecas));
      final presa = posicao(
        [2, 3, 5, 8, 10, 21],
        [0, 1, 4, 9],
      ).aplicar(move(8, 7));
      expect(presa.fim, (vencedora: preto, motivo: MotivoFimTrilha.semSaida));
    });

    test('impasse: dez jogadas de cada um, com alguém em três', () {
      PosicaoTrilha com(int parado, {List<int> brancas = const [5, 16, 21]}) =>
          posicao([0, 8, 13, 17], brancas, parado: parado);
      expect(com(19).fim, isNull);
      expect(com(20).fim, (vencedora: preto, motivo: MotivoFimTrilha.impasse));
      expect(
        [com(0), com(1), com(2), com(19)].map((p) => p.faltamParaImpasse),
        [10, 10, 9, 1],
      );
      // mesmo número: empate
      expect(posicao([0, 8, 13], [5, 16, 21], parado: 20).fim, (
        vencedora: null,
        motivo: MotivoFimTrilha.impasse,
      ));
      // acima de três, o limite é outro
      expect(com(99, brancas: [5, 16, 21, 23]).fim, isNull);
      expect(
        com(100, brancas: [5, 16, 21, 23]).fim?.motivo,
        MotivoFimTrilha.impasse,
      );
    });

    test('tirar uma peça zera a contagem do impasse', () {
      final p = posicao([0, 8, 13, 17], [5, 16, 21, 23], parado: 30);
      expect(p.aplicar(move(13, 12, 5)).parado, 0);
      expect(p.aplicar(move(0, 1)).parado, 31);
    });
  });

  group('adaptações', () {
    test('todas as peças do outro em trilhas: qualquer uma pode sair', () {
      final p = posicao([0, 1], [12, 13, 14], mao: 6);
      expect(p.tiraveis(branco), p.brancas);
      expect(p.permitida(poe(2, 13)), isTrue);
    });

    test('duas trilhas de uma vez: sai uma peça só', () {
      // 0 fecha [0,1,2] e [0,9,21]
      final p = posicao([1, 2, 9, 21], [10, 13, 16, 19], mao: 5);
      final d = p.aplicar(poe(0, 10));
      expect(contarBits(d.trilhasEm(0)), 5);
      expect(d.noTabuleiro(branco), 3);
    });
  });

  test('a posição da foto que deu origem ao jogo', () {
    // brancas acabaram de fechar a coluna da esquerda; a coluna de dentro das
    // pretas está protegida
    final p = PosicaoTrilha.montada(
      pretas: [3, 4, 6, 7, 11, 13, 15, 22],
      brancas: [0, 5, 8, 9, 12, 16, 19],
      maoBrancas: 1,
      vez: branco,
    );
    expect(p.fecha(null, 21), isTrue);
    expect(pontosDe(p.tiraveis(preto)), [3, 4, 7, 13, 22]);
  });

  test('ameaças: onde fecharia se fosse a vez', () {
    expect(pontosDe(posicao([0], [18, 19], mao: 7).ameacas(branco)), [20]);
    // andando, só se uma terceira peça alcança o ponto
    expect(posicao([0, 1, 14, 22], [18, 19, 9, 5]).ameacas(branco), 0);
    expect(pontosDe(posicao([0, 1, 14, 22], [18, 19, 13, 9]).ameacas(branco)), [
      20,
    ]);
    expect(pontosDe(posicao([0, 1, 14, 22], [18, 19, 9, 5]).ameacas(preto)), [
      2,
    ]);
  });

  group('partida', () {
    /// Uma partida com a rodada a uma jogada do fim: move 13→12 e tira a 5.
    PartidaTrilha quase({int meta = 2, CorTrilha vez = preto}) => PartidaTrilha(
      meta: meta,
      inicial: vez == preto
          ? posicao([0, 8, 13, 17], [5, 16, 21])
          : posicao([5, 16, 21], [0, 8, 13, 17], vez: branco),
    );

    test('ganha quem vencer duas; a vencedora escolhe quem começa', () {
      final p = quase();
      p.jogar(move(13, 12, 5));
      expect((p.vitorias(preto), p.vitorias(branco)), (1, 0));
      expect(p.ganhador, isNull);
      expect(p.comecoSugerido, preto);
      p.proximaRodada(branco);
      expect((p.rodada, p.comeca, p.pos.vez), (2, branco, branco));
      expect(p.pos.vivas(preto), 9);
      expect(p.resultados, [preto]);
    });

    test('rodada única acaba na primeira', () {
      final p = quase(meta: 1)..jogar(move(13, 12, 5));
      expect(p.ganhador, preto);
      expect(() => p.proximaRodada(), throwsStateError);
    });

    test('desfazer a última jogada devolve o placar', () {
      final p = quase()..jogar(move(13, 12, 5));
      p.desfazer();
      expect((p.vitorias(preto), p.fim), (0, null));
      expect(p.podeRefazer, isTrue);
      p.refazer();
      expect(p.vitorias(preto), 1);
      p.desfazer();
      p.jogar(move(0, 1));
      expect(p.podeRefazer, isFalse, reason: 'jogou outra coisa');
    });

    test('empate não conta e começa quem não tinha começado', () {
      final p = PartidaTrilha(
        inicial: posicao([0, 8, 13], [5, 16, 21], parado: 19),
      );
      p.jogar(move(0, 1));
      expect(p.fim, (vencedora: null, motivo: MotivoFimTrilha.impasse));
      p.proximaRodada();
      expect((p.comeca, p.rodada), (branco, 2));
      expect((p.vitorias(preto), p.vitorias(branco)), (0, 0));
    });

    test('guardar e retomar dá a mesma partida', () {
      final ia = TrilhaIA(nivel: 1, semente: 4);
      final p = PartidaTrilha();
      while (p.fim == null) {
        p.jogar(ia.escolher(p.pos));
      }
      p.proximaRodada();
      for (var i = 0; i < 12; i++) {
        p.jogar(ia.escolher(p.pos));
      }
      final m = jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>;
      final q = PartidaTrilha.fromJson(m);
      expect(q.toJson(), p.toJson());
      expect(
        (q.pos.pretas, q.pos.brancas, q.pos.vez),
        (p.pos.pretas, p.pos.brancas, p.pos.vez),
      );
      expect((q.rodada, q.comeca), (p.rodada, p.comeca));
    });

    test('partida salva com jogada impossível para nela, sem quebrar', () {
      final q = PartidaTrilha.fromJson({
        'meta': 2,
        'comeca': 'preto',
        'resultados': <Object?>[],
        'jogadas': [
          [null, 4, null],
          [null, 4, null],
          [null, 5, null],
        ],
      });
      expect(q.jogadas.length, 1);
    });
  });

  group('rival', () {
    test('todos os níveis só fazem jogadas permitidas, até o fim', () {
      for (final nivel in [1, 2, 3]) {
        for (var semente = 0; semente < 3; semente++) {
          final a = TrilhaIA(nivel: nivel, semente: semente, nos: 1500);
          final b = TrilhaIA(nivel: 1, semente: semente + 50);
          var p = PosicaoTrilha();
          for (var n = 0; p.fim == null; n++) {
            expect(n, lessThan(400));
            p = p.aplicar((p.vez == preto ? a : b).escolher(p)); // confere
          }
        }
      }
    });

    test('a busca vê as mesmas jogadas que as regras', () {
      // com uma jogada à frente, a melhor nota tem de sair de uma jogada real
      // em toda posição da referência; e o fim que ela anuncia é o das regras
      final ref =
          jsonDecode(File('test/data/trilha_reference.json').readAsStringSync())
              as List;
      for (final r in ref.cast<Map<String, dynamic>>()) {
        final p = PosicaoTrilha.montada(
          pretas: (r['p'] as List).cast(),
          brancas: (r['b'] as List).cast(),
          maoPretas: r['maos'][0] as int,
          maoBrancas: r['maos'][1] as int,
          vez: CorTrilha.values.byName(r['vez'] as String),
          parado: r['parado'] as int,
        );
        if (p.fim != null) continue;
        final vence = p.jogadas().any(
          (j) => p.aplicar(j).fim?.vencedora == p.vez,
        );
        final d = p.aplicar(TrilhaIA(semente: 1, nos: 3000).melhor(p));
        if (vence) {
          expect(d.fim?.vencedora, p.vez, reason: '$r');
        } else {
          expect(d.fim?.vencedora, isNot(p.vez));
        }
      }
    });

    test('o Avançado fecha, tapa e acha o canto que dá duas chances', () {
      TrilhaIA ia(int s) => TrilhaIA(semente: s, nos: 20000);
      for (var s = 0; s < 4; s++) {
        expect(ia(s).escolher(posicao([0, 1], [10, 16], mao: 7)).para, 2);
        expect(ia(s).escolher(posicao([4, 9], [18, 19], mao: 7)).para, 20);
        final canto = ia(s).escolher(posicao([4, 10], [14, 16], mao: 7));
        expect(canto.para, 3);
      }
    });

    test('cada nível ganha do de baixo', () {
      for (final (forte, fraco) in [(2, 1), (3, 2)]) {
        var vitorias = 0;
        for (var i = 0; i < 4; i++) {
          final cor = i.isEven ? preto : branco;
          final a = TrilhaIA(nivel: forte, semente: i, nos: 8000);
          final b = TrilhaIA(nivel: fraco, semente: i + 9);
          var p = PosicaoTrilha();
          while (p.fim == null) {
            p = p.aplicar((p.vez == cor ? a : b).escolher(p));
          }
          if (p.fim!.vencedora == cor) vitorias++;
        }
        expect(vitorias, greaterThanOrEqualTo(3), reason: '$forte × $fraco');
      }
    });
  });

  group('dica', () {
    String motivo(PosicaoTrilha p, JogadaTrilha j) => motivoDaJogada(p, j);

    test('diz o motivo certo de cada jogada', () {
      expect(
        motivo(posicao([0, 8, 13, 17], [5, 16, 21]), move(13, 12, 5)),
        'Com esta você vence a rodada.',
      );
      expect(
        motivo(posicao([0, 1], [10, 16], mao: 7), poe(2, 10)),
        'Fecha uma trilha e tira uma peça do rival.',
      );
      expect(
        motivo(posicao([4, 9], [18, 19], mao: 7), poe(20)),
        'Tapa o ponto onde o rival ia fechar uma trilha.',
      );
      expect(
        motivo(posicao([5, 9], [18, 19], mao: 7), poe(20)),
        'Tapa a trilha do rival e deixa uma sua quase pronta.',
      );
      expect(
        motivo(posicao([4, 10], [14, 16], mao: 7), poe(3)),
        'Deixa duas trilhas quase prontas: o rival só tapa uma.',
      );
      expect(
        motivo(posicao([3, 4, 10, 18, 22], [5, 7, 13, 14, 16]), move(10, 9)),
        'Abre a trilha para fechar de novo na próxima.',
      );
      expect(
        motivo(posicao([4], [16], mao: 8), poe(3)),
        'Deixa uma trilha a um passo de fechar.',
      );
      expect(
        motivo(PosicaoTrilha(), poe(4)),
        'Bom lugar: dali saem 4 caminhos.',
      );
    });

    test('depois de fechar, diz qual tirar: a que ia fechar uma trilha', () {
      final p = posicao([8, 9, 12], [2, 18, 19], mao: 6);
      final d = dicaTrilha(p, fechou: (null, 17), semente: 1);
      expect(d.jogada.para, 17);
      expect([18, 19], contains(d.jogada.tira));
      expect(d.motivo, 'Tire esta: ela ia fechar uma trilha.');
    });

    test('a dica é sempre uma jogada permitida', () {
      final ia = TrilhaIA(nivel: 1, semente: 7);
      var p = PosicaoTrilha();
      while (p.fim == null) {
        final d = dicaTrilha(p, semente: 3);
        expect(p.permitida(d.jogada), isTrue);
        expect(d.motivo, isNotEmpty);
        p = p.aplicar(p.vez == preto ? d.jogada : ia.escolher(p));
      }
      expect(
        p.fim!.vencedora,
        preto,
        reason: 'seguir a dica vence o Iniciante',
      );
    });
  });
}

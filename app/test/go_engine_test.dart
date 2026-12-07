import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/go.dart';
import 'package:xadrez_mate/engine/go_ia.dart';

PontoGo p(int x, int y) => (x: x, y: y);

void main() {
  group('liberdades e grupos', () {
    test('pedra solta no centro tem 4 liberdades; no canto, 2', () {
      final g = GoPartida(tamanho: 9, brancas: [p(4, 4), p(0, 0)]);
      expect(g.libertades(4, 4).length, 4);
      expect(g.libertades(0, 0).length, 2);
    });

    test('grupo ligado soma as liberdades das duas pedras', () {
      final g = GoPartida(tamanho: 9, pretas: [p(4, 4), p(4, 5)]);
      // 6 vizinhos externos: 3 de cada pedra, sem repetição
      expect(g.libertades(4, 4).length, 6);
      expect(g.libertades(4, 5).length, 6);
    });

    test('casa vazia não tem liberdades', () {
      final g = GoPartida(tamanho: 5);
      expect(g.libertades(2, 2), isEmpty);
    });
  });

  group('captura', () {
    test('tirar a última liberdade captura a pedra e conta o prisioneiro', () {
      // branca em (2,2); pretas em volta, falta só (2,3)
      final g = GoPartida(
        tamanho: 5,
        brancas: [p(2, 2)],
        pretas: [p(1, 2), p(3, 2), p(2, 1)],
      );
      expect(g.capturaria(2, 3), isTrue);
      final lance = g.jogar(2, 3);
      expect(lance.capturadas, [p(2, 2)]);
      expect(g.corEm(2, 2), isNull);
      expect(g.capturadasPor(CorGo.preto), 1);
      expect(g.vez, CorGo.branco);
    });

    test('grupo inteiro sem liberdades sai de uma vez', () {
      // duas brancas em (2,2)-(2,3); pretas cercam pelos lados e por cima/baixo
      final g = GoPartida(
        tamanho: 5,
        brancas: [p(2, 2), p(2, 3)],
        pretas: [p(1, 2), p(3, 2), p(1, 3), p(3, 3), p(2, 1)],
      );
      final lance = g.jogar(2, 4);
      expect(lance.capturadas.length, 2);
      expect(g.corEm(2, 2), isNull);
      expect(g.corEm(2, 3), isNull);
    });
  });

  group('suicídio', () {
    // preto no centro de uma cruz de brancas: sem liberdades e sem captura
    GoPartida cruz() => GoPartida(
          tamanho: 5,
          brancas: [p(1, 2), p(3, 2), p(2, 1), p(2, 3)],
        );

    test('jogar numa casa sem liberdades e sem captura é proibido', () {
      final g = cruz();
      expect(g.motivoIlegal(2, 2), MotivoGo.suicidio);
      expect(g.podeJogar(2, 2), isFalse);
      expect(() => g.jogar(2, 2), throwsStateError);
    });

    test('mesma casa é permitida se o lance capturar antes', () {
      // a branca de (2,3) só tem a liberdade (2,2): jogar ali captura e a
      // preta sobra com liberdade (o suicídio só vale sem captura)
      final g = GoPartida(
        tamanho: 5,
        brancas: [p(1, 2), p(3, 2), p(2, 1), p(2, 3)],
        pretas: [p(1, 3), p(3, 3), p(2, 4)],
      );
      expect(g.capturaria(2, 2), isTrue);
      expect(g.motivoIlegal(2, 2), isNull);
      expect(g.jogar(2, 2).capturadas, [p(2, 3)]);
    });

    test('ocupado e fora do tabuleiro', () {
      final g = GoPartida(tamanho: 5, pretas: [p(0, 0)]);
      expect(g.motivoIlegal(0, 0), MotivoGo.ocupado);
      expect(g.motivoIlegal(5, 0), MotivoGo.foraDoTabuleiro);
      expect(g.motivoIlegal(-1, 2), MotivoGo.foraDoTabuleiro);
    });
  });

  group('ko', () {
    // posição da lição: pretas capturam a branca do centro e a branca não
    // pode recapturar já.
    GoPartida posicaoKo() => GoPartida(
          tamanho: 5,
          pretas: [p(1, 0), p(0, 1), p(1, 2)],
          brancas: [p(1, 1), p(2, 0), p(3, 1), p(2, 2)],
        );

    test('recaptura imediata é proibida (ko)', () {
      final g = posicaoKo();
      final lance = g.jogar(2, 1); // preta captura
      expect(lance.capturadas, [p(1, 1)]);
      expect(g.motivoIlegal(1, 1), MotivoGo.ko);
    });

    test('depois de outro lance em outro lugar, a recaptura volta a ser legal', () {
      final g = posicaoKo();
      g.jogar(2, 1);
      g.jogar(4, 4); // branca joga longe (não repete)
      // agora pretas jogam longe e branca recaptura: o ko não vale mais
      g.jogar(0, 4);
      expect(g.motivoIlegal(1, 1), isNull);
    });
  });

  group('passes e desfazer', () {
    test('dois passes seguidos encerram; jogar depois é proibido', () {
      final g = GoPartida(tamanho: 5);
      g.passar();
      expect(g.encerrada, isFalse);
      g.passar();
      expect(g.encerrada, isTrue);
      expect(g.motivoIlegal(0, 0), MotivoGo.partidaEncerrada);
      expect(g.jogadasPermitidas(), isEmpty);
    });

    test('desfazer volta exatamente ao estado anterior (incluindo capturas)', () {
      final g = GoPartida(
        tamanho: 5,
        brancas: [p(2, 2)],
        pretas: [p(1, 2), p(3, 2), p(2, 1)],
      );
      g.jogar(2, 3); // captura
      expect(g.corEm(2, 2), isNull);
      expect(g.desfazer(), isTrue);
      expect(g.corEm(2, 2), CorGo.branco);
      expect(g.capturadasPor(CorGo.preto), 0);
      expect(g.vez, CorGo.preto);
      expect(g.lances, isEmpty);
      expect(g.desfazer(), isFalse);
    });

    test('desfazer também reabre a partida encerrada', () {
      final g = GoPartida(tamanho: 5);
      g.passar();
      g.passar();
      g.desfazer();
      expect(g.encerrada, isFalse);
    });
  });

  group('pontuação por área', () {
    test('paredes com coluna neutra: pretas 10, brancas 16,5 (komi 6,5)', () {
      final g = GoPartida(
        tamanho: 5,
        pretas: [for (var y = 0; y < 5; y++) p(1, y)],
        brancas: [for (var y = 0; y < 5; y++) p(3, y)],
      );
      final placar = g.pontuacao();
      expect(placar.pretas, 10);
      expect(placar.brancas, 16.5);
      expect(placar.vencedora, CorGo.branco);
      expect(placar.diferenca, 6.5);
      // a coluna x=2 é neutra; x=0 é preta; x=4 é branca
      expect(placar.territorio[p(2, 2)], isNull);
      expect(placar.territorio[p(0, 2)], CorGo.preto);
      expect(placar.territorio[p(4, 2)], CorGo.branco);
    });

    test('tabuleiro vazio não tem território para ninguém', () {
      final placar = GoPartida(tamanho: 5).pontuacao();
      expect(placar.territorio, isEmpty);
      expect(placar.pretas, 0);
    });
  });

  group('jogadas permitidas', () {
    test('tabuleiro vazio: todas as casas', () {
      expect(GoPartida(tamanho: 5).jogadasPermitidas().length, 25);
      expect(GoPartida(tamanho: 9).jogadasPermitidas().length, 81);
    });

    test('a lista bate com podeJogar casa a casa', () {
      final g = GoPartida(
        tamanho: 5,
        brancas: [p(1, 2), p(3, 2), p(2, 1), p(2, 3)],
        pretas: [p(0, 0)],
      );
      final lista = g.jogadasPermitidas();
      for (var y = 0; y < 5; y++) {
        for (var x = 0; x < 5; x++) {
          expect(lista.contains(p(x, y)), g.podeJogar(x, y), reason: '($x,$y)');
        }
      }
      expect(lista.contains(p(2, 2)), isFalse);
    });
  });

  group('rival simples', () {
    test('nunca escolhe lance ilegal e a partida sempre termina', () {
      for (final semente in [1, 2, 3]) {
        final g = GoPartida(tamanho: 9);
        final pretas = GoIA(semente: semente);
        final brancas = GoIA(semente: semente + 100);
        var lances = 0;
        while (!g.encerrada && lances < 400) {
          final ia = g.vez == CorGo.preto ? pretas : brancas;
          final ponto = ia.escolher(g);
          if (ponto == null) {
            g.passar();
          } else {
            expect(g.podeJogar(ponto.x, ponto.y), isTrue,
                reason: 'semente $semente, lance $lances');
            g.jogar(ponto.x, ponto.y);
          }
          lances++;
        }
        expect(g.encerrada, isTrue, reason: 'semente $semente não terminou');
      }
    });

    test('captura quando pode (sem sorte de escolha)', () {
      // branca com uma liberdade; o rival (preto) deve capturar
      var capturou = 0;
      for (var s = 0; s < 20; s++) {
        final g = GoPartida(
          tamanho: 5,
          brancas: [p(2, 2)],
          pretas: [p(1, 2), p(3, 2), p(2, 1)],
        );
        final ponto = GoIA(semente: s).escolher(g);
        if (ponto == p(2, 3)) capturou++;
      }
      // 85% das vezes o rival escolhe a captura
      expect(capturou, greaterThanOrEqualTo(12));
    });
  });
}

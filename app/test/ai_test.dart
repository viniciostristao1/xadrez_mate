import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/ai.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/services/i18n.dart';

void main() {
  // Mate do corredor: Re1-e8# é o único mate em 1.
  const fenMate1 = '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1';

  // Xeque-mate já aplicado (preto a jogar, sem lances).
  const fenMateado = '4R1k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1';

  // Dama branca pode capturar a torre defendida pelo rei: Qxd8+ Kxd8
  // perde dama por torre (-400). Existe lance melhor.
  const fenDama = '3rk3/8/8/8/8/8/8/3Q2K1 w - - 0 1';

  group('Avaliação estática', () {
    test('posição inicial é equilibrada', () {
      final b = Board.fen(Board.fenInicial);
      expect(MiniEngine.evaluate(b).abs(), lessThan(30));
    });

    test('vantagem de dama é positiva', () {
      final b = Board.fen('4k3/8/8/8/8/8/8/3QK3 w - - 0 1');
      expect(MiniEngine.evaluate(b), greaterThan(800));
    });
  });

  group('Escolha de lance (adversário)', () {
    test('encontra mate em 1 no nível Mestre', () {
      final b = Board.fen(fenMate1);
      final move = MiniEngine.chooseMove(b, level: 5);
      expect(move, isNotNull);
      expect(move!.uci, 'e1e8');
      b.makeMove(move);
      expect(b.isCheckmate, isTrue);
    });

    test('não entrega a dama por torre no nível Mestre', () {
      final b = Board.fen(fenDama);
      final move = MiniEngine.chooseMove(b, level: 5);
      expect(move, isNotNull);
      expect(move!.uci, isNot('d1d8'));
    });

    test('retorna null quando não há lances legais', () {
      final b = Board.fen(fenMateado);
      expect(MiniEngine.chooseMove(b, level: 5), isNull);
    });

    test('sempre devolve lance legal', () {
      final b = Board.fen(Board.fenInicial);
      final move = MiniEngine.chooseMove(b, level: 4);
      expect(move, isNotNull);
      expect(b.isLegal(move!), isTrue);
    });
  });

  group('5 níveis do rival (Monkey … Mestre)', () {
    // Dama preta pendurada na d5: Txd5 é captura grátis. Há muitos lances
    // sem captura (rei e torre).
    const fenDamaGratis = 'k7/8/8/3q4/8/8/8/3RK3 w - - 0 1';

    bool captura(Board b, Move m) =>
        b.pieceAt(m.to) != null || m.flags & Move.flagEnPassant != 0;

    test('há 5 níveis', () {
      expect(MiniEngine.niveisDoRival, 5);
    });

    test('Monkey NUNCA captura (nem dama de graça) em 300 jogadas', () {
      final b = Board.fen(fenDamaGratis);
      final rng = Random(1);
      for (var i = 0; i < 300; i++) {
        final m = MiniEngine.chooseMove(b, level: 1, random: rng)!;
        expect(b.isLegal(m), isTrue);
        expect(captura(b, m), isFalse, reason: 'Monkey capturou ${m.uci}');
      }
    });

    test('Monkey também não captura de peão (posição inicial + e4 d5)', () {
      // exd5 é captura possível para as brancas.
      final b = Board.fen(
          'rnbqkbnr/ppp1pppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2');
      final rng = Random(2);
      for (var i = 0; i < 200; i++) {
        final m = MiniEngine.chooseMove(b, level: 1, random: rng)!;
        expect(m.uci, isNot('e4d5'));
      }
    });

    test('Monkey só captura quando é o único lance legal (xeque)', () {
      // Rei branco em e1 em xeque pela dama preta em e2, protegida por nada:
      // só Kxe2 resolve? Outras casas livres → montamos um caso forçado:
      // rei em h1, dama preta em g1... use xeque de torre adjacente.
      // Rei branco h1, torre preta g1 (xeque), peão branco h2 bloqueia fuga:
      // o rei só pode capturar g1 (g2 atacada pela torre? não) — usamos
      // posição onde todo lance legal captura.
      final b = Board.fen('7k/8/8/8/8/8/6pp/6rK w - - 0 1');
      final legais = b.legalMoves();
      expect(legais, isNotEmpty);
      final soCapturas = legais.every((m) => captura(b, m));
      expect(soCapturas, isTrue, reason: 'posição de teste deve ser forçada');
      final m = MiniEngine.chooseMove(b, level: 1, random: Random(3))!;
      expect(b.isLegal(m), isTrue);
      expect(captura(b, m), isTrue);
    });

    test('Monkey: sempre lance legal e não trava sem lances', () {
      final b = Board.fen(Board.fenInicial);
      for (var i = 0; i < 50; i++) {
        final m = MiniEngine.chooseMove(b, level: 1, random: Random(i))!;
        expect(b.isLegal(m), isTrue);
      }
      expect(MiniEngine.chooseMove(Board.fen(fenMateado), level: 1), isNull);
    });

    test('níveis 2..5 sempre devolvem lance legal', () {
      final b = Board.fen(Board.fenInicial);
      for (var level = 2; level <= 5; level++) {
        for (var i = 0; i < 5; i++) {
          final m = MiniEngine.chooseMove(b, level: level, random: Random(i))!;
          expect(b.isLegal(m), isTrue, reason: 'nível $level');
        }
      }
    });

    test('quem sabe mais, pega a dama de graça mais vezes', () {
      final b = Board.fen(fenDamaGratis);
      int pegou(int level) {
        final rng = Random(7);
        var n = 0;
        for (var i = 0; i < 100; i++) {
          final m = MiniEngine.chooseMove(b, level: level, random: rng)!;
          if (m.uci == 'd1d5') n++;
        }
        return n;
      }

      final monkey = pegou(1);
      final amador = pegou(2);
      final iniciante = pegou(3);
      final intermediario = pegou(4);
      final mestre = pegou(5);
      expect(monkey, 0);
      expect(mestre, 100);
      expect(intermediario, 100, reason: 'dama grátis vale ~900 cp, longe da margem');
      expect(iniciante, greaterThanOrEqualTo(80));
      expect(amador, greaterThanOrEqualTo(50));
      expect(amador, lessThan(100), reason: 'Amador às vezes joga qualquer lance');
    });

    test('nomes dos níveis (pt)', () {
      expect(
        [for (var n = 1; n <= 5; n++) S.nivelRival(n)],
        ['Monkey', 'Amador', 'Iniciante', 'Intermediário', 'Mestre'],
      );
    });
  });

  group('Precisão do lance (metodologia Lichess)', () {
    test('melhor lance = precisão 100 e bom', () {
      final b = Board.fen(fenMate1);
      final analysis = MiniEngine.analyzeMove(b, Move(4, 60), depth: 2);
      expect(analysis, isNotNull);
      expect(analysis!.best.uci, 'e1e8');
      expect(analysis.quality, MoveQuality.good);
      expect(analysis.accuracy, 100);
      expect(analysis.winLoss, 0);
    });

    test('entregar a dama é lance ruim', () {
      final b = Board.fen(fenDama);
      final analysis = MiniEngine.analyzeMove(b, Move(3, 59), depth: 2);
      expect(analysis, isNotNull);
      expect(analysis!.best.uci, isNot('d1d8'));
      expect(analysis.quality, MoveQuality.bad);
      expect(analysis.accuracy, lessThan(50));
    });

    test('deixar passar mate forçado é ruim', () {
      final b = Board.fen(fenMate1);
      // Rf1?? deixa o mate na mesa.
      final analysis = MiniEngine.analyzeMove(b, Move(4, 5), depth: 2);
      expect(analysis, isNotNull);
      expect(analysis!.quality, MoveQuality.bad);
    });

    test('lance razoável na abertura é bom', () {
      final b = Board.fen(Board.fenInicial);
      final analysis = MiniEngine.analyzeMove(b, Move(12, 28), depth: 2);
      expect(analysis, isNotNull);
      expect(analysis!.quality, MoveQuality.good);
    });

    test('retorna null com posição sem lances', () {
      final b = Board.fen(fenMateado);
      expect(MiniEngine.analyzeMove(b, Move(0, 0), depth: 2), isNull);
    });
  });

  group('Regras de empate (motor)', () {
    test('material insuficiente', () {
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/8 w - - 0 1').isInsufficientMaterial,
        isTrue,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/5B2 w - - 0 1').isInsufficientMaterial,
        isTrue,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/5N2 w - - 0 1').isInsufficientMaterial,
        isTrue,
      );
      // Bispos na mesma cor de casa.
      expect(
        Board.fen('5b2/8/8/4k3/8/4K3/8/2B5 w - - 0 1').isInsufficientMaterial,
        isTrue,
      );
      // Bispos em cores opostas, torre, dois cavalos ou peão: ainda há mate.
      expect(
        Board.fen('5b2/8/8/4k3/8/4K3/8/5B2 w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/5R2 w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/1N3N2 w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/4P3/8 w - - 0 1').isInsufficientMaterial,
        isFalse,
      );
    });

    test('regra dos 50 lances', () {
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/5R2 w - - 99 80').isFiftyMoveDraw,
        isFalse,
      );
      expect(
        Board.fen('8/8/8/4k3/8/4K3/8/5R2 w - - 100 80').isFiftyMoveDraw,
        isTrue,
      );
    });
  });

  group('Fórmulas da Lichess', () {
    test('winPercent', () {
      expect(MiniEngine.winPercent(0), closeTo(50, 0.001));
      expect(MiniEngine.winPercent(1000), greaterThan(95));
      expect(MiniEngine.winPercent(-1000), lessThan(5));
      expect(MiniEngine.winPercent(100000), MiniEngine.winPercent(1000));
    });

    test('accuracyFromLoss', () {
      expect(MiniEngine.accuracyFromLoss(0), 100);
      expect(MiniEngine.accuracyFromLoss(-5), 100);
      expect(MiniEngine.accuracyFromLoss(30), greaterThan(0));
      expect(MiniEngine.accuracyFromLoss(500), 0);
    });

    test('limiares de qualidade', () {
      expect(MiniEngine.qualityFromLoss(0), MoveQuality.good);
      expect(MiniEngine.qualityFromLoss(9.99), MoveQuality.good);
      expect(MiniEngine.qualityFromLoss(10), MoveQuality.medium);
      expect(MiniEngine.qualityFromLoss(19.99), MoveQuality.medium);
      expect(MiniEngine.qualityFromLoss(20), MoveQuality.bad);
      expect(MiniEngine.qualityFromLoss(100), MoveQuality.bad);
    });
  });
}

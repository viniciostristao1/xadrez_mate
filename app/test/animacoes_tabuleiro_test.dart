import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/widgets/celebracao.dart';
import 'package:xadrez_mate/widgets/chess_board.dart';
import 'package:xadrez_mate/widgets/piece_icon.dart';

Widget _app(Board b, {int? from, int? to, bool celebrar = false}) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 320,
          height: 320,
          child: ChessBoard(
            board: b,
            bottomColor: ChessColor.white,
            selected: null,
            legalTargets: const {},
            lastFrom: from,
            lastTo: to,
            pieceStyle: PieceStyle.merida,
            onSquareTap: (_) {},
            feedback: false,
            celebrar: celebrar,
          ),
        ),
      ),
    );

void main() {
  testWidgets('lance desliza: peça extra no overlay durante a animação',
      (t) async {
    final b = Board.fen(Board.fenInicial);
    await t.pumpWidget(_app(b));
    expect(find.byType(PieceIcon), findsNWidgets(32));
    final m = b.moveFromUci('e2e4')!;
    b.makeMove(m);
    await t.pumpWidget(_app(b, from: m.from, to: m.to));
    await t.pump(const Duration(milliseconds: 100));
    // a casa de destino fica oculta e a peça em trânsito vem do overlay
    expect(find.byType(PieceIcon), findsNWidgets(32));
    await t.pumpAndSettle();
    expect(find.byType(PieceIcon), findsNWidgets(32));
  });

  testWidgets('captura: fantasma some ao fim', (t) async {
    final b = Board.fen('4k3/8/8/3p4/4P3/8/8/4K3 w - - 0 1');
    await t.pumpWidget(_app(b));
    final m = b.moveFromUci('e4d5')!;
    b.makeMove(m);
    await t.pumpWidget(_app(b, from: m.from, to: m.to));
    await t.pump(const Duration(milliseconds: 60));
    expect(find.byType(PieceIcon), findsNWidgets(4)); // rei, rei, peão + fantasma
    await t.pumpAndSettle();
    expect(find.byType(PieceIcon), findsNWidgets(3));
  });

  testWidgets('celebrar mostra anel e confete e conclui', (t) async {
    final b = Board.fen(Board.fenInicial);
    await t.pumpWidget(_app(b, from: 12, to: 28, celebrar: true));
    expect(find.byType(AnelAcerto), findsOneWidget);
    expect(find.byType(Confete), findsOneWidget);
    await t.pumpAndSettle();
  });

  testWidgets('xeque pulsa e termina (pumpAndSettle conclui)', (t) async {
    final b = Board.fen('4k3/8/8/8/8/8/4R3/4K3 w - - 0 1');
    await t.pumpWidget(_app(b));
    b.makeMove(b.moveFromUci('e2e7')!);
    await t.pumpWidget(_app(b, from: 12, to: 52));
    await t.pumpAndSettle();
  });
}

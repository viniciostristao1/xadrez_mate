import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/screens/jogar_home_screen.dart';
import 'package:xadrez_mate/screens/jogo_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/chess_board.dart';
import 'package:xadrez_mate/widgets/piece_icon.dart';

/// Modo dois jogadores: jogo livre sem rival nem análise.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Offset sqCenter(WidgetTester tester, String sq) {
    final rect = tester.getRect(find.byType(ChessBoard));
    final s = 'abcdefgh'.indexOf(sq[0]) + int.parse(sq[1]) * 8 - 8;
    final col = s % 8;
    final row = 7 - s ~/ 8; // brancas sempre embaixo no 2P
    final sqSize = rect.width / 8;
    return rect.topLeft + Offset((col + 0.5) * sqSize, (row + 0.5) * sqSize);
  }

  Future<void> tapSq(WidgetTester tester, String sq) async {
    await tester.tapAt(sqCenter(tester, sq));
  }

  Future<void> pump2P(
    WidgetTester tester, {
    String? fen,
    OrientacaoPecas orientacao = OrientacaoPecas.comoEsta,
    bool grande = false,
    Size size = const Size(800, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogoScreen(
        pieceStyle: PieceStyle.leipzig,
        level: 3,
        userColor: ChessColor.white,
        onExit: () {},
        fenInicial: fen ?? Board.fenInicial,
        analysisDepth: 1,
        rivalDelay: const Duration(milliseconds: 10),
        modo: ModoJogo.doisJogadores,
        orientacao: orientacao,
        tabuleiroGrande: grande,
      ),
    ));
    await tester.pumpAndSettle();
  }

  JogoScreenState screenOf(WidgetTester tester) =>
      tester.state<JogoScreenState>(find.byType(JogoScreen));

  testWidgets('2P alterna brancas/pretas sem nunca chamar o rival',
      (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);
    expect(screen.testModo, ModoJogo.doisJogadores);
    expect(screen.testPensando, isFalse);
    expect(screen.testBoard.turn, ChessColor.white);

    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 1);
    expect(screen.testBoard.turn, ChessColor.black);
    expect(screen.testPensando, isFalse);

    // Pretas respondem sem delay do rival.
    await tapSq(tester, 'e7');
    await tester.pump();
    await tapSq(tester, 'e5');
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 2);
    expect(screen.testBoard.turn, ChessColor.white);
    expect(screen.testPensando, isFalse);
    expect(screen.testQualidades, [null, null]);
  });

  testWidgets('2P mostra Vez das Brancas / Vez das Pretas', (tester) async {
    await pump2P(tester);
    expect(find.text(S.vezDasBrancas), findsOneWidget);
    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    expect(find.text(S.vezDasPretas), findsOneWidget);
  });

  testWidgets('2P voltar lance desfaz UM lance', (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);
    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    await tapSq(tester, 'e7');
    await tester.pump();
    await tapSq(tester, 'e5');
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 2);

    await tester.tap(find.byTooltip(S.voltaLance));
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 1);
    expect(screen.testBoard.turn, ChessColor.black);
  });

  testWidgets('2P brancas vencem com o texto por cor', (tester) async {
    const fen = '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1';
    await pump2P(tester, fen: fen);
    final screen = screenOf(tester);
    await tapSq(tester, 'e1');
    await tester.pump();
    await tapSq(tester, 'e8');
    await tester.pumpAndSettle();
    expect(screen.testFim, FimDeJogo.brancasVenceram);
    expect(find.text(S.brancasVenceram), findsWidgets);
  });

  testWidgets('2P pretas vencem com o texto por cor', (tester) async {
    const fen = '6k1/5ppp/8/8/8/8/5PPP/4r1K1 w - - 0 1';
    await pump2P(tester, fen: fen);
    expect(screenOf(tester).testFim, FimDeJogo.pretasVenceram);
    expect(find.text(S.pretasVenceram), findsWidgets);
  });

  testWidgets('2P empate mostra motivo', (tester) async {
    const fen = '7k/5Q2/6K1/8/8/8/8/8 b - - 0 1';
    await pump2P(tester, fen: fen);
    expect(screenOf(tester).testFim, FimDeJogo.empate);
    expect(find.textContaining(S.jogoEmpatado), findsWidgets);
    expect(find.textContaining(S.empateAfogado), findsWidgets);
  });

  testWidgets('2P sem análise: sem banner nem contadores', (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);
    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    // Nenhum banner de precisão no modo livre.
    expect(find.text(S.bomLance), findsNothing);
    expect(find.text(S.lanceMedio), findsNothing);
    expect(find.text(S.lanceRuim), findsNothing);
    expect(screen.testQualidades.single, isNull);
  });

  testWidgets('2P pausar e retomar o cronômetro', (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);
    await tester.tap(find.byTooltip(S.pausar));
    await tester.pump();
    expect(screen.testPausado, isTrue);
    await tester.tap(find.byTooltip(S.retomar));
    await tester.pump();
    expect(screen.testPausado, isFalse);
  });

  testWidgets('2P nova partida reinicia com as mesmas opções', (tester) async {
    await pump2P(tester,
        orientacao: OrientacaoPecas.viradas, grande: true);
    final screen = screenOf(tester);
    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 1);
    await tester.tap(find.byTooltip(S.novaPartida));
    await tester.pumpAndSettle();
    expect(screen.testSanMoves, isEmpty);
    expect(screen.testFim, isNull);
    final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
    expect(board.virarPretas, isTrue);
    expect(board.semMoldura, isTrue);
  });

  testWidgets('orientação comoEstá: nenhuma peça girada', (tester) async {
    await pump2P(tester);
    await tester.pumpAndSettle();
    final icons = tester
        .widgetList<PieceIcon>(find.byType(PieceIcon))
        .where((w) => w.size > 20)
        .toList();
    expect(icons, isNotEmpty);
    expect(icons.every((w) => !w.deCabecaParaBaixo), isTrue);
    final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
    expect(board.virarPretas, isFalse);
  });

  testWidgets('orientação viradas: pretas giradas, brancas em pé',
      (tester) async {
    await pump2P(tester, orientacao: OrientacaoPecas.viradas);
    await tester.pumpAndSettle();
    final icons =
        tester.widgetList<PieceIcon>(find.byType(PieceIcon)).toList();
    final pretas = icons.where((w) => w.piece.color == ChessColor.black);
    final brancas = icons.where((w) => w.piece.color == ChessColor.white);
    expect(pretas, isNotEmpty);
    expect(brancas, isNotEmpty);
    expect(pretas.every((w) => w.deCabecaParaBaixo), isTrue);
    expect(brancas.every((w) => !w.deCabecaParaBaixo), isTrue);
  });

  testWidgets('promoção preta no modo viradas mostra seletor girado',
      (tester) async {
    const fen = '7k/8/8/8/8/1K6/p7/8 b - - 0 1';
    await pump2P(tester, fen: fen, orientacao: OrientacaoPecas.viradas);
    final screen = screenOf(tester);
    await tapSq(tester, 'a2');
    await tester.pump();
    await tapSq(tester, 'a1');
    await tester.pumpAndSettle();
    // Seletor abriu com as 4 peças pretas (size 52), todas giradas.
    final sheetIcons = tester
        .widgetList<PieceIcon>(find.byType(PieceIcon))
        .where((w) => w.size == 52)
        .toList();
    final pretasSheet =
        sheetIcons.where((w) => w.piece.color == ChessColor.black).toList();
    expect(pretasSheet.length, greaterThanOrEqualTo(4));
    expect(pretasSheet.every((w) => w.deCabecaParaBaixo), isTrue);
    // Escolhe a primeira (dama) e confere a cor de quem joga.
    await tester.tap(find.byWidget(pretasSheet.first));
    await tester.pumpAndSettle();
    expect(screen.testSanMoves.length, 1);
    expect(screen.testBoard.pieceAt(0)?.color, ChessColor.black);
    expect(screen.testBoard.pieceAt(0)?.type, pretasSheet.first.piece.type);
  });

  testWidgets('promoção preta no modo comoEstá mostra seletor em pé',
      (tester) async {
    const fen = '7k/8/8/8/8/1K6/p7/8 b - - 0 1';
    await pump2P(tester, fen: fen);
    await tapSq(tester, 'a2');
    await tester.pump();
    await tapSq(tester, 'a1');
    await tester.pumpAndSettle();
    final sheetIcons = tester
        .widgetList<PieceIcon>(find.byType(PieceIcon))
        .where((w) => w.size == 52)
        .toList();
    final pretasSheet =
        sheetIcons.where((w) => w.piece.color == ChessColor.black).toList();
    expect(pretasSheet.length, greaterThanOrEqualTo(4));
    expect(pretasSheet.every((w) => !w.deCabecaParaBaixo), isTrue);
  });

  testWidgets('tabuleiro grande mais largo que o normal em 393dp',
      (tester) async {
    tester.view.physicalSize = const Size(393, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogoScreen(
        pieceStyle: PieceStyle.leipzig,
        level: 1,
        userColor: ChessColor.white,
        onExit: () {},
        analysisDepth: 1,
        rivalDelay: const Duration(milliseconds: 10),
      ),
    ));
    await tester.pumpAndSettle();
    final normal = tester.getSize(find.byType(ChessBoard)).width;

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogoScreen(
        pieceStyle: PieceStyle.leipzig,
        level: 1,
        userColor: ChessColor.white,
        onExit: () {},
        analysisDepth: 1,
        rivalDelay: const Duration(milliseconds: 10),
        modo: ModoJogo.doisJogadores,
        tabuleiroGrande: true,
      ),
    ));
    await tester.pumpAndSettle();
    final grande = tester.getSize(find.byType(ChessBoard)).width;
    expect(grande, greaterThan(normal));
    expect(grande - normal, greaterThanOrEqualTo(30));
  });

  testWidgets('Jogar: modo 2P esconde cor/nível e persiste escolhas',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    OrientacaoPecas? recebida;
    var grandeRecebido = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogarHomeScreen(
        onStart: (_, __) {},
        onStartDoisJogadores: (o, g) {
          recebida = o;
          grandeRecebido = g;
        },
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.doisJogadores));
    await tester.pumpAndSettle();
    // Cor e nível do rival somem; botão de começar aparece.
    expect(find.text(S.voceJogaDe), findsNothing);
    expect(find.text(S.nivelDoRival), findsNothing);
    expect(find.text(S.comecarPartida), findsOneWidget);

    await tester.tap(find.text(S.viradasCadaJogador));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.comecarPartida));
    await tester.pumpAndSettle();
    expect(recebida, OrientacaoPecas.viradas);
    expect(grandeRecebido, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('jogo2p_orientacao'), 'viradas');
    expect(prefs.getBool('jogo2p_tabuleiro_grande'), isTrue);
  });

  testWidgets('textos 2P existem em pt, en e es', (tester) async {
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    expect(S.contraRival, 'Contra o rival');
    expect(S.vezDasBrancas, 'Vez das Brancas');
    expect(S.brancasVenceram, contains('Brancas venceram'));
    await I18n.instance.setIdioma(Idioma.en);
    expect(S.contraRival, 'Against the engine');
    expect(S.vezDasBrancas, 'White to move');
    expect(S.brancasVenceram, contains('White wins'));
    await I18n.instance.setIdioma(Idioma.es);
    expect(S.contraRival, 'Contra el rival');
    expect(S.vezDasBrancas, 'Juegan blancas');
    expect(S.brancasVenceram.toLowerCase(), contains('blancas'));
    await I18n.instance.setIdioma(Idioma.pt);
  });
}

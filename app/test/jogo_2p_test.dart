import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/screens/jogar_home_screen.dart';
import 'package:xadrez_mate/screens/jogo_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/chess_board.dart';
import 'package:xadrez_mate/widgets/opcoes_2p.dart';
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
      theme: AppTheme.atual,
      home: JogoScreen(
        pieceStyle: PieceStyle.leipzig,
        level: 5,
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
      theme: AppTheme.atual,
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
      theme: AppTheme.atual,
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
      theme: AppTheme.atual,
      home: JogarHomeScreen(
        onStart: (_, _) {},
        onStartDoisJogadores: (o, g) {
          recebida = o;
          grandeRecebido = g;
        },
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.doisJogadores));
    await tester.pumpAndSettle();
    // Nível e cor do rival nem aparecem; botão de começar aparece.
    expect(find.text(S.perguntaNivel), findsNothing);
    expect(find.text(S.perguntaCor), findsNothing);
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

  // ---------------- T002: opções no meio da partida ----------------

  Future<void> pumpRival(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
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
  }

  Future<void> jogar2Lances(WidgetTester tester) async {
    await tapSq(tester, 'e2');
    await tester.pump();
    await tapSq(tester, 'e4');
    await tester.pumpAndSettle();
    await tapSq(tester, 'e7');
    await tester.pump();
    await tapSq(tester, 'e5');
    await tester.pumpAndSettle();
  }

  void fecharSheet(WidgetTester tester) {
    Navigator.of(tester.element(find.byType(JogoScreen))).pop();
  }

  testWidgets('T002 engrenagem só no 2P + título curto', (tester) async {
    await pump2P(tester);
    // Título curto, sem "Partida ·".
    expect(find.text(S.doisJogadores), findsOneWidget);
    expect(find.textContaining('Partida ·'), findsNothing);
    expect(find.byIcon(Icons.settings), findsOneWidget);

    await pumpRival(tester);
    expect(find.byIcon(Icons.settings), findsNothing);
    expect(find.textContaining('Partida ·'), findsOneWidget);
  });

  testWidgets('T002 muda orientação no meio: preserva tudo + salva pref',
      (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);
    await jogar2Lances(tester);
    final fen = screen.testBoard.fen;
    final san = List.of(screen.testSanMoves);
    final snaps = screen.testSnapshots;
    final turn = screen.testBoard.turn;

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.viradasCadaJogador));
    await tester.pumpAndSettle();

    expect(screen.testOrientacao, OrientacaoPecas.viradas);
    expect(screen.testBoard.fen, fen);
    expect(screen.testBoard.turn, turn);
    expect(screen.testSanMoves, san);
    expect(screen.testSnapshots, snaps);
    expect(screen.testFim, isNull);
    expect(
        tester
            .widget<ChessBoard>(find.byType(ChessBoard))
            .virarPretas,
        isTrue);
    fecharSheet(tester);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('jogo2p_orientacao'), 'viradas');
  });

  testWidgets('T002 muda tabuleiro grande no meio: preserva + salva + margens',
      (tester) async {
    await pump2P(tester, size: const Size(393, 800));
    final screen = screenOf(tester);
    await jogar2Lances(tester);
    final fen = screen.testBoard.fen;
    final san = List.of(screen.testSanMoves);
    final snaps = screen.testSnapshots;

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(screen.testTabuleiroGrande, isTrue);
    expect(screen.testBoard.fen, fen);
    expect(screen.testSanMoves, san);
    expect(screen.testSnapshots, snaps);
    expect(
        tester.widget<ChessBoard>(find.byType(ChessBoard)).semMoldura,
        isTrue);
    fecharSheet(tester);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('jogo2p_tabuleiro_grande'), isTrue);

    // Só o tabuleiro vai de ponta a ponta; a barra de status tem margem 16.
    final boardRect = tester.getRect(find.byType(ChessBoard));
    expect(boardRect.left, lessThanOrEqualTo(1));
    expect(boardRect.right, greaterThanOrEqualTo(392));
    final statusBox = tester.getRect(
      find.ancestor(
        of: find.text(S.vezDasBrancas),
        matching: find.byType(Container),
      ).first,
    );
    expect(statusBox.left, greaterThanOrEqualTo(15));
    expect(statusBox.right, lessThanOrEqualTo(393 - 15));
  });

  testWidgets('T002 painel compacto: baixo, sem rolagem, cronômetro roda',
      (tester) async {
    await pump2P(tester, size: const Size(360, 640));
    final screen = screenOf(tester);
    final antes = screen.testElapsed;

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    // Painel aberto com os mesmos textos e opções.
    expect(find.byType(OpcoesDoisJogadores), findsOneWidget);
    expect(find.text(S.orientacaoPecas), findsOneWidget);
    expect(find.text(S.tabuleiroGrande), findsOneWidget);
    // Compacto: menos da metade da tela (320) e sem rolagem própria.
    final sheetSize = tester.getSize(find.byType(OpcoesDoisJogadores));
    expect(sheetSize.height, lessThan(320));
    expect(
      find.descendant(
        of: find.byType(OpcoesDoisJogadores),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    // Tabuleiro continua visível atrás do painel.
    expect(find.byType(ChessBoard), findsOneWidget);

    // Cronômetro segue rodando com o painel aberto (sem pausar sozinho).
    await tester.pump(const Duration(seconds: 3));
    expect(screen.testPausado, isFalse);
    expect(screen.testElapsed, greaterThan(antes));
    fecharSheet(tester);
    await tester.pumpAndSettle();

    // Botão de pausa segue funcionando depois do painel.
    await tester.tap(find.byTooltip(S.pausar));
    await tester.pump();
    expect(screen.testPausado, isTrue);
  });

  testWidgets('T002 seleção preservada + nova partida mantém opção do painel',
      (tester) async {
    await pump2P(tester);
    final screen = screenOf(tester);

    // Seleciona o peão e2 (sem mover) e troca a orientação no painel.
    await tapSq(tester, 'e2');
    await tester.pump();
    expect(
        tester.widget<ChessBoard>(find.byType(ChessBoard)).selected, 12);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.viradasCadaJogador));
    await tester.pumpAndSettle();
    expect(
        tester.widget<ChessBoard>(find.byType(ChessBoard)).selected, 12);
    fecharSheet(tester);
    await tester.pumpAndSettle();

    // Nova partida mantém a opção escolhida no painel.
    await tester.tap(find.byTooltip(S.novaPartida));
    await tester.pumpAndSettle();
    expect(screen.testSanMoves, isEmpty);
    expect(
        tester.widget<ChessBoard>(find.byType(ChessBoard)).virarPretas,
        isTrue);
  });
}

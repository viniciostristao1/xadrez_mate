import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/screens/jogo_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/piece_icon.dart';

/// Barra da tela de partida: engrenagem (configurações) e casinha (início).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> abre(
    WidgetTester tester, {
    VoidCallback? onHome,
    VoidCallback? onConfig,
    ModoJogo modo = ModoJogo.contraRival,
    Size tela = const Size(360, 640),
  }) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: JogoScreen(
        pieceStyle: PieceStyle.leipzig,
        level: 2,
        userColor: ChessColor.white,
        modo: modo,
        onExit: () {},
        onHome: onHome,
        onConfig: onConfig,
        analysisDepth: 1,
        rivalDelay: const Duration(milliseconds: 10),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('contra o rival: engrenagem e casinha chamam seus callbacks',
      (tester) async {
    var home = 0, config = 0;
    await abre(tester, onHome: () => home++, onConfig: () => config++);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
    // o cronômetro continua na barra
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.settings));
    await tester.pump();
    expect(config, 1);
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pump();
    expect(home, 1);
  });

  testWidgets('título da partida continua visível (encolhe, não corta)',
      (tester) async {
    await abre(tester, onHome: () {}, onConfig: () {});
    expect(find.textContaining('Partida'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sem callbacks, os ícones não aparecem', (tester) async {
    await abre(tester);
    expect(find.byIcon(Icons.settings), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
  });

  testWidgets('dois jogadores: uma só engrenagem (as opções da partida) + casinha',
      (tester) async {
    var config = 0, home = 0;
    await abre(tester,
        modo: ModoJogo.doisJogadores,
        onHome: () => home++,
        onConfig: () => config++);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();
    expect(config, 0, reason: 'em 2P a engrenagem abre as opções da partida');
    expect(find.text(S.orientacaoPecas), findsOneWidget);
    // fecha o painel e usa a casinha
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pump();
    expect(home, 1);
  });

  testWidgets('casinha volta direto à primeira tela (popUntil isFirst)',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: Builder(
        builder: (ctx) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(ctx).push(MaterialPageRoute(
              builder: (_) => Builder(
                builder: (ctx2) => JogoScreen(
                  pieceStyle: PieceStyle.leipzig,
                  level: 1,
                  userColor: ChessColor.white,
                  onExit: () => Navigator.of(ctx2).pop(),
                  onHome: () =>
                      Navigator.of(ctx2).popUntil((r) => r.isFirst),
                  analysisDepth: 1,
                ),
              ),
            )),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(JogoScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(JogoScreen), findsNothing);
    expect(find.text('abrir'), findsOneWidget);
  });
}

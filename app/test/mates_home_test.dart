import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/puzzle_db.dart';
import 'package:xadrez_mate/screens/mates_home_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

/// Tela Mates em perguntas, uma por vez e animadas:
/// qual mate (1/2/3/aleatório) -> dificuldade (escolher inicia).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  int? mateIniciado;
  int? nivelIniciado;
  int? nivelSurpresa;

  Future<void> abre(WidgetTester tester,
      {Size tela = const Size(360, 640)}) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    await tester.runAsync(() => PuzzleDb.instance.load());
    mateIniciado = nivelIniciado = nivelSurpresa = null;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: MatesHomeScreen(
        onDbLoaded: () async {},
        onStartPuzzle: (m, l) {
          mateIniciado = m;
          nivelIniciado = l;
        },
        onStartSurpresa: (l) => nivelSurpresa = l,
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('começa só com a 1ª pergunta: os 4 tipos de mate, sem níveis',
      (tester) async {
    await abre(tester);
    expect(find.text(S.perguntaTipoMate), findsOneWidget);
    expect(find.text('Mate em 1'), findsOneWidget);
    expect(find.text('Mate em 2'), findsOneWidget);
    expect(find.text('Mate em 3'), findsOneWidget);
    expect(find.text('Mate aleatório'), findsOneWidget);
    expect(find.text(S.perguntaDificuldade), findsNothing);
    expect(find.text('Fácil'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mate -> dificuldade (com contagem) -> inicia e recomeça',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text('Mate em 2'));
    await tester.pumpAndSettle();

    expect(find.text(S.perguntaDificuldade), findsOneWidget);
    expect(find.text(S.perguntaTipoMate), findsNothing);
    expect(find.text('Fácil'), findsOneWidget);
    expect(find.text('Médio'), findsOneWidget);
    expect(find.text('Difícil'), findsOneWidget);
    // ficha com a resposta anterior
    expect(find.text('Mate em 2'), findsOneWidget);
    // contagem de cada nível bate com o banco
    for (final l in [1, 2, 3]) {
      final n = PuzzleDb.instance.countForLevel(2, l);
      expect(find.text('$n ${S.problemas(n)}'), findsWidgets);
    }
    expect(mateIniciado, isNull, reason: 'só inicia depois da dificuldade');

    await tester.tap(find.text('Médio'));
    await tester.pumpAndSettle();
    expect(mateIniciado, 2);
    expect(nivelIniciado, 2);
    expect(nivelSurpresa, isNull);
    // depois de iniciar, as perguntas recomeçam do zero
    expect(find.text(S.perguntaTipoMate), findsOneWidget);
  });

  testWidgets('Mate aleatório usa a surpresa com o nível escolhido',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text('Mate aleatório'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Difícil'));
    await tester.pumpAndSettle();
    expect(nivelSurpresa, 3);
    expect(mateIniciado, isNull);
  });

  testWidgets('voltar (seta) volta da dificuldade para os tipos',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text('Mate em 3'));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaDificuldade), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaTipoMate), findsOneWidget);
    expect(find.text(S.perguntaDificuldade), findsNothing);
  });

  testWidgets('as opções entram uma a uma e o rating/evolução ficam abaixo',
      (tester) async {
    await abre(tester);
    await tester.dragUntilVisible(
      find.text('Evolução do rating'),
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    expect(find.text('Evolução do rating'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_outlined), findsOneWidget);
  });

  testWidgets('cabe em 360x640 nas duas perguntas, sem erro de layout',
      (tester) async {
    await abre(tester);
    expect(tester.takeException(), isNull);
    // os 4 tipos de mate ficam inteiros na tela, sem precisar rolar
    final ultimo = find.ancestor(
      of: find.text('Mate aleatório'),
      matching: find.byType(InkWell),
    );
    expect(tester.getBottomLeft(ultimo.first).dy, lessThanOrEqualTo(640));
    await tester.tap(find.text('Mate em 1'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('textos das perguntas existem em pt, en e es', (tester) async {
    await I18n.instance.load();
    for (final i in [Idioma.pt, Idioma.en, Idioma.es]) {
      await I18n.instance.setIdioma(i);
      expect(S.perguntaTipoMate.trim(), isNotEmpty);
      expect(S.perguntaDificuldade.trim(), isNotEmpty);
    }
    await I18n.instance.setIdioma(Idioma.pt);
  });
}

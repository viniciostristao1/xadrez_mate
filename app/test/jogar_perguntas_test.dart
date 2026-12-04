import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/engine/chess.dart';
import 'package:xadrez_mate/screens/jogar_home_screen.dart';
import 'package:xadrez_mate/screens/jogo_screen.dart';
import 'package:xadrez_mate/services/i18n.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

/// Tela Jogar em perguntas, uma por vez e animadas:
/// com quem -> nível -> cor (a cor inicia a partida).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  int? nivel;
  ChessColor? cor;
  int iniciou = 0;

  Future<void> abre(WidgetTester tester,
      {Size tela = const Size(360, 640)}) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    nivel = null;
    cor = null;
    iniciou = 0;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogarHomeScreen(
        onStart: (n, c) {
          nivel = n;
          cor = c;
          iniciou++;
        },
        onStartDoisJogadores: (_, _) {},
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('começa só com a 1ª pergunta e sem o "Treino de precisão"',
      (tester) async {
    await abre(tester);
    expect(find.text(S.perguntaComQuem), findsOneWidget);
    expect(find.text(S.contraRival), findsOneWidget);
    expect(find.text(S.doisJogadores), findsOneWidget);
    expect(find.text(S.perguntaNivel), findsNothing);
    expect(find.text(S.perguntaCor), findsNothing);
    expect(find.text('Treino de precisão'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('uma pergunta por vez: rival -> nível -> cor, e a cor inicia',
      (tester) async {
    await abre(tester);

    await tester.tap(find.text(S.contraRival));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaNivel), findsOneWidget);
    expect(find.text(S.perguntaComQuem), findsNothing);
    expect(find.text(S.perguntaCor), findsNothing);
    // 5 níveis do rival: Monkey, Amador, Iniciante, Intermediário, Mestre
    for (var n = 1; n <= 5; n++) {
      expect(find.text(S.nivelRival(n)), findsOneWidget);
    }

    await tester.tap(find.text(S.nivelRival(4))); // Intermediário
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaCor), findsOneWidget);
    expect(find.text(S.perguntaNivel), findsNothing);
    expect(iniciou, 0, reason: 'escolher o nível ainda não inicia');
    expect(find.text(S.brancas), findsOneWidget);
    expect(find.text(S.pretas), findsOneWidget);

    await tester.tap(find.text(S.brancas));
    await tester.pumpAndSettle();
    expect(iniciou, 1);
    expect(nivel, 4);
    expect(cor, ChessColor.white);
    // depois de iniciar, as perguntas recomeçam do zero
    expect(find.text(S.perguntaComQuem), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fichas mostram as respostas já dadas', (tester) async {
    await abre(tester);
    await tester.tap(find.text(S.contraRival));
    await tester.pumpAndSettle();
    // ficha "Contra o rival" no topo da 2ª pergunta
    expect(find.text(S.contraRival), findsOneWidget);
    await tester.tap(find.text(S.nivelRival(5))); // Mestre
    await tester.pumpAndSettle();
    // fichas "Contra o rival" e "Mestre" na 3ª
    expect(find.text(S.contraRival), findsOneWidget);
    expect(find.text(S.nivelRival(5)), findsOneWidget);
  });

  testWidgets('as opções entram uma a uma (escalonadas) e terminam inteiras',
      (tester) async {
    await abre(tester); // já assentou
    await tester.tap(find.text(S.contraRival));
    // logo após a troca, passa pelo meio da animação
    await tester.pump(); // pulso
    await tester.pump(const Duration(milliseconds: 420)); // pulso termina
    await tester.pump(); // troca de pergunta
    await tester.pump(const Duration(milliseconds: 16)); // 1º tick das animações de entrada
    await tester.pump(const Duration(milliseconds: 600)); // 1ª opção quase inteira, a última ainda entrando

    double opac(String texto) => tester
        .widget<Opacity>(find
            .ancestor(of: find.text(texto), matching: find.byType(Opacity))
            .first)
        .opacity;

    final facil = opac(S.nivelRival(1));
    final dificil = opac(S.nivelRival(5));
    expect(facil, greaterThan(dificil),
        reason: 'a 1ª opção aparece antes da última');
    expect(dificil, lessThan(1.0), reason: 'ainda está entrando');

    await tester.pumpAndSettle();
    expect(opac(S.nivelRival(1)), 1.0);
    expect(opac(S.nivelRival(5)), 1.0);
  });

  testWidgets('ao tocar, a escolhida pulsa e a outra esmaece antes de avançar',
      (tester) async {
    await abre(tester);
    await tester.tap(find.text(S.doisJogadores));
    await tester.pump(const Duration(milliseconds: 150));
    // ainda na 1ª pergunta; a opção não escolhida está esmaecida
    expect(find.text(S.perguntaComQuem), findsOneWidget);
    final esmaecida = tester.widget<AnimatedOpacity>(find
        .ancestor(
            of: find.text(S.contraRival),
            matching: find.byType(AnimatedOpacity))
        .first);
    expect(esmaecida.opacity, lessThan(1));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaPartida2p), findsOneWidget);
  });

  testWidgets('voltar (seta) volta uma pergunta; na 1ª fecha a tela',
      (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await I18n.instance.load();
    await I18n.instance.setIdioma(Idioma.pt);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => JogarHomeScreen(onStart: (_, _) {}),
              )),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(S.contraRival));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.nivelRival(2)));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaCor), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaNivel), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaComQuem), findsOneWidget);
    expect(find.text('abrir'), findsNothing, reason: 'ainda na tela Jogar');

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget, reason: 'fechou a tela Jogar');
  });

  testWidgets('dois jogadores: 2 perguntas (com quem -> opções) e inicia',
      (tester) async {
    await abre(tester);
    OrientacaoPecas? recebida;
    // reabre com callback 2P observável
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.dark,
      home: JogarHomeScreen(
        onStart: (_, _) {},
        onStartDoisJogadores: (o, _) => recebida = o,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text(S.doisJogadores));
    await tester.pumpAndSettle();
    expect(find.text(S.perguntaPartida2p), findsOneWidget);
    expect(find.text(S.perguntaNivel), findsNothing);
    await tester.tap(find.text(S.comecarPartida));
    await tester.pumpAndSettle();
    expect(recebida, OrientacaoPecas.comoEsta);
  });

  testWidgets('cabe em tela pequena (360x640) em todas as perguntas',
      (tester) async {
    await abre(tester, tela: const Size(360, 640));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(S.contraRival));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(S.nivelRival(2)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('textos das perguntas existem em pt, en e es', (tester) async {
    await I18n.instance.load();
    for (final i in [Idioma.pt, Idioma.en, Idioma.es]) {
      await I18n.instance.setIdioma(i);
      for (final t in [
        S.perguntaComQuem,
        S.perguntaNivel,
        S.perguntaCor,
        S.perguntaPartida2p,
      ]) {
        expect(t.trim(), isNotEmpty);
      }
    }
    await I18n.instance.setIdioma(Idioma.en);
    expect(S.perguntaNivel, contains('opponent'));
    await I18n.instance.setIdioma(Idioma.pt);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/go_licoes.dart';
import 'package:xadrez_mate/screens/go_home_screen.dart';
import 'package:xadrez_mate/screens/go_jogo_screen.dart';
import 'package:xadrez_mate/screens/go_tutorial_screen.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/go_tabuleiro.dart';

/// Coordenada na tela do cruzamento (x, y) do GoTabuleiro encontrado.
Offset pontoNaTela(WidgetTester t, int x, int y, int n) {
  // o desenho (CustomPaint) tem o lado do tabuleiro; o widget ocupa a largura toda
  final r = t.getRect(find.descendant(
      of: find.byType(GoTabuleiro), matching: find.byType(CustomPaint)));
  final lado = r.shortestSide;
  // mesma geometria de GoTabuleiro (_Geo): margem = meio espaçamento
  final passo = lado / n;
  final margem = passo / 2;
  return r.topLeft + Offset(margem + x * passo, margem + y * passo);
}

Future<void> pumpTela(WidgetTester tester, Widget tela) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: AppTheme.dark, home: tela));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('tutorial: lição 1 avança passo a passo até o primeiro lance',
      (tester) async {
    await pumpTela(tester, const GoHomeScreen());

    await tester.tap(find.text('Aprender o Go'));
    await tester.pumpAndSettle();
    expect(find.text('1. O tabuleiro'), findsOneWidget);
    expect(find.text('11. Quem ganha'), findsOneWidget);

    await tester.tap(find.text('1. O tabuleiro'));
    await tester.pumpAndSettle();

    // passo 1 (ver): Próximo libera sem jogar
    expect(find.textContaining('O Go se joga sobre'), findsOneWidget);
    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();

    // passo 2: jogada livre; o balão pede um cruzamento vazio
    expect(find.textContaining('Toque em qualquer cruzamento'), findsOneWidget);
    await tester.tapAt(pontoNaTela(tester, 2, 2, 5));
    await tester.pumpAndSettle();
    expect(find.text('Muito bem!'), findsOneWidget);

    await tester.tap(find.text('Próximo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pronto! A pedra fica'), findsOneWidget);
  });

  testWidgets('partida livre: dois jogadores, dois passes e contagem final',
      (tester) async {
    await pumpTela(tester, const GoJogoScreen(tamanho: 9));

    expect(find.text('Go 9×9'), findsOneWidget);
    expect(find.text('Vez das pretas'), findsOneWidget);

    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pumpAndSettle();
    expect(find.text('Vez das brancas'), findsOneWidget);

    await tester.ensureVisible(find.text('Passar'));
    await tester.tap(find.text('Passar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Passar'));
    await tester.tap(find.text('Passar'));
    await tester.pumpAndSettle();

    expect(find.text('Partida encerrada'), findsOneWidget);
    // uma pedra preta + todo o resto do tabuleiro (território dela)
    expect(find.text('Vencem as pretas'), findsOneWidget);
    // 81 pontos das pretas (1 pedra + 80 de território) contra 6,5 das brancas
    expect(find.text('Vitória por 74,5 pontos.'), findsOneWidget);
  });

  testWidgets('partida livre: o placar fica visível e explica a conta',
      (tester) async {
    await pumpTela(tester, const GoJogoScreen(tamanho: 9));

    // antes de qualquer lance, o komi já põe as brancas na frente
    expect(find.text('Na frente: as brancas'), findsOneWidget);

    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pumpAndSettle();

    expect(find.text('Na frente: as pretas'), findsOneWidget);
    expect(find.text('Vantagem de 74,5 pontos.'), findsOneWidget);
    expect(find.textContaining('Território é a casa vazia'), findsOneWidget);
    expect(find.text('Partida encerrada'), findsNothing);
    // não há mais botão de contagem: o painel já está na tela
    expect(find.text('Contagem'), findsNothing);
  });

  testWidgets('tutorial: Anterior volta um passo e refaz o tabuleiro',
      (tester) async {
    final licao = licoesGo.firstWhere((l) => l.id == 'liberdades');
    await pumpTela(tester, GoTutorialScreen(licao: licao, onConcluida: () {}));

    await tester.tap(find.text('Próximo')); // passo 0 -> 1
    await tester.pumpAndSettle();
    await tester.tapAt(pontoNaTela(tester, 2, 1, 5)); // lance da lição
    await tester.pumpAndSettle();
    expect(find.text('Muito bem!'), findsOneWidget);
    await tester.tap(find.text('Próximo')); // passo 1 -> 2
    await tester.pumpAndSettle();
    expect(find.textContaining('Agora a pedra branca tem 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Passo anterior')); // volta ao passo 1
    await tester.pumpAndSettle();
    expect(find.textContaining('Jogue uma pedra preta logo acima'),
        findsOneWidget);
    // o lance foi desfeito: o passo pede de novo
    expect(find.text('Muito bem!'), findsNothing);
    await tester.tapAt(pontoNaTela(tester, 2, 1, 5));
    await tester.pumpAndSettle();
    expect(find.text('Muito bem!'), findsOneWidget);
  });

  testWidgets('partida livre: ponto ocupado mostra o motivo e não joga',
      (tester) async {
    await pumpTela(tester, const GoJogoScreen(tamanho: 9));
    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pumpAndSettle();
    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pumpAndSettle();
    expect(find.text('Esse ponto já tem uma pedra.'), findsOneWidget);
    expect(find.text('Vez das brancas'), findsOneWidget);
  });

  testWidgets('contra o rival: o rival responde e desfazer volta à sua vez',
      (tester) async {
    await pumpTela(
      tester,
      const GoJogoScreen(tamanho: 9, contraRival: true, sementeRival: 7),
    );

    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pump();
    expect(find.text('Rival pensando…'), findsOneWidget);

    // o rival joga depois de ~520 ms
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Sua vez (pretas)'), findsOneWidget);

    await tester.ensureVisible(find.text('Desfazer'));
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.text('Sua vez (pretas)'), findsOneWidget);
    // sem lance do humano para desfazer, o botão fica desligado
    final desfazer = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Desfazer'),
    );
    expect(desfazer.onPressed, isNull);
  });

  testWidgets('home: Jogar livre → 2 jogadores → 9×9 abre a partida',
      (tester) async {
    await pumpTela(tester, const GoHomeScreen());

    await tester.tap(find.text('Jogar livre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dois jogadores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9×9'));
    await tester.pumpAndSettle();

    expect(find.text('Go 9×9'), findsOneWidget);
    expect(find.text('Vez das pretas'), findsOneWidget);
  });

  testWidgets('tabuleiro 9×9 é menor que o 13×13 (mesmo espaçamento), 19×19 cheio',
      (tester) async {
    Future<double> larguraCom(int n) async {
      await pumpTela(tester, GoJogoScreen(key: ValueKey(n), tamanho: n));
      return tester
          .getSize(find.descendant(
              of: find.byType(GoTabuleiro), matching: find.byType(CustomPaint)))
          .width;
    }

    final l13 = await larguraCom(13);
    final l9 = await larguraCom(9);
    final l19 = await larguraCom(19);
    expect(l9, closeTo(l13 * 9 / 13, 1.0));
    expect(l19, closeTo(l13, 1.0));
  });
}

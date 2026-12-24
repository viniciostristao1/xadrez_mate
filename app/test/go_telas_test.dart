import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/data/go_licoes.dart';
import 'package:xadrez_mate/screens/go_home_screen.dart';
import 'package:xadrez_mate/screens/go_jogo_screen.dart';
import 'package:xadrez_mate/screens/go_tutorial_screen.dart';
import 'package:xadrez_mate/services/go_partida_service.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/go_tabuleiro.dart';

/// Coordenada na tela do cruzamento (x, y) do GoTabuleiro encontrado.
Offset pontoNaTela(WidgetTester t, int x, int y, int n) {
  final r = t.getRect(find.byType(GoTabuleiro));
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
  await tester.pumpWidget(MaterialApp(theme: AppTheme.atual, home: tela));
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

    await tester.ensureVisible(find.byTooltip('Passar'));
    await tester.tap(find.byTooltip('Passar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Passar'));
    await tester.tap(find.byTooltip('Passar'));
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
    expect(find.text('1 pedra + 80 território'), findsOneWidget);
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

    await tester.ensureVisible(find.byTooltip('Desfazer'));
    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pumpAndSettle();
    expect(find.text('Sua vez (pretas)'), findsOneWidget);
    // sem lance do humano para desfazer, o botão fica desligado
    final desfazer = tester.widget<OutlinedButton>(
      find.descendant(of: find.byTooltip('Desfazer'), matching: find.byType(OutlinedButton)),
    );
    expect(desfazer.onPressed, isNull);
  });

  testWidgets('home: Jogar → 2 jogadores → 9×9 abre a partida',
      (tester) async {
    await pumpTela(tester, const GoHomeScreen());

    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dois jogadores'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('9×9'));
    await tester.pumpAndSettle();

    expect(find.text('Go 9×9'), findsOneWidget);
    expect(find.text('Vez das pretas'), findsOneWidget);
  });

  testWidgets('partida: Passar, Desfazer e Nova partida numa linha, só com ícones',
      (tester) async {
    await pumpTela(tester, GoJogoScreen(key: const ValueKey(9), tamanho: 9));
    final y = tester.getCenter(find.byTooltip('Passar')).dy;
    expect(tester.getCenter(find.byTooltip('Desfazer')).dy, closeTo(y, 0.5));
    expect(tester.getCenter(find.byTooltip('Nova partida')).dy, closeTo(y, 0.5));
    expect(find.text('Nova partida'), findsNothing);
    expect(find.text('Passar'), findsNothing);
  });

  testWidgets('jogar: Nova partida começa na hora com nível, tabuleiro e cor',
      (tester) async {
    await pumpTela(tester, const GoHomeScreen());
    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    expect(find.text('Retomar partida'), findsNothing);
    expect(find.text('Nível'), findsOneWidget);
    expect(find.text('Tabuleiro'), findsOneWidget);
    expect(find.text('Jogar de'), findsOneWidget);

    // troca o nível para Avançado e o tabuleiro para 13×13
    await tester.tap(find.text('Nível'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avançado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tabuleiro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('13×13'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Contra o rival · Avançado · 13×13'), findsOneWidget);

    await tester.tap(find.text('Nova partida'));
    await tester.pumpAndSettle();
    expect(find.text('Go 13×13'), findsOneWidget);
    expect(find.text('Sua vez (pretas)'), findsOneWidget);
  });

  testWidgets('partida em andamento é salva e aparece como Retomar partida',
      (tester) async {
    await pumpTela(tester, const GoHomeScreen());
    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nova partida'));
    await tester.pumpAndSettle();
    await tester.tapAt(pontoNaTela(tester, 4, 4, 9));
    await tester.pump(const Duration(seconds: 2)); // o rival responde
    await tester.pumpAndSettle();

    final salva = await GoPartidaService.carregar();
    expect(salva, isNotNull);
    expect((salva!['lances'] as List).length, 2);

    // sai da partida: o início oferece retomar
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Retomar partida'), findsOneWidget);
    expect(find.textContaining('Iniciante · Pretas · 9×9 · 2 lances'), findsOneWidget);

    await tester.tap(find.text('Retomar partida'));
    await tester.pumpAndSettle();
    expect(find.text('Go 9×9'), findsOneWidget);
    expect(find.text('Sua vez (pretas)'), findsOneWidget);
    expect((await GoPartidaService.carregar())!['lances'], hasLength(2));
  });

  testWidgets('Nova partida com uma salva pede confirmação',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'go_partida_salva':
          '{"v":1,"rival":true,"tamanho":9,"nivel":2,"cor":"preto","lances":[[4,4],[3,3]]}',
    });
    await pumpTela(tester, const GoHomeScreen());
    await tester.tap(find.text('Jogar'));
    await tester.pumpAndSettle();
    expect(find.text('Retomar partida'), findsOneWidget);
    await tester.tap(find.text('Nova partida'));
    await tester.pumpAndSettle();
    expect(find.text('Descartar a partida em andamento?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('Go 9×9'), findsNothing);

    await tester.tap(find.text('Nova partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog), matching: find.text('Nova partida')));
    await tester.pumpAndSettle();
    expect(find.text('Go 9×9'), findsOneWidget);
    expect(await GoPartidaService.carregar(), isNull);
  });

  testWidgets('partida terminada (dois passes) não fica salva', (tester) async {
    await pumpTela(tester, GoJogoScreen(tamanho: 9));
    await tester.tap(find.byTooltip('Passar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Passar'));
    await tester.pumpAndSettle();
    expect(await GoPartidaService.carregar(), isNull);
  });

  testWidgets('vindo da home, voltar na 1ª tela volta à home (sem a pergunta de modo)',
      (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.atual,
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(c).push(MaterialPageRoute(
              builder: (_) => const GoHomeScreen(aprender: true),
            )),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Qual lição?'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('abrir'), findsOneWidget);
    expect(find.text('O que você quer fazer?'), findsNothing);
  });
}

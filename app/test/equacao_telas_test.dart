import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/equacao.dart';
import 'package:xadrez_mate/engine/equacao_partida.dart';
import 'package:xadrez_mate/screens/equacao_aprender_screen.dart';
import 'package:xadrez_mate/screens/equacao_jogo_screen.dart';
import 'package:xadrez_mate/screens/equacao_mao_screen.dart';
import 'package:xadrez_mate/screens/regras_screen.dart';
import 'package:xadrez_mate/screens/home_screen.dart';
import 'package:xadrez_mate/theme/app_theme.dart';
import 'package:xadrez_mate/widgets/equacao_cartas.dart';
import 'package:xadrez_mate/widgets/equacao_mesa.dart';

final _chave = GlobalKey();

/// Com `--dart-define=PREVIA=/pasta` salva um PNG da tela (conferência visual).
Future<void> foto(WidgetTester t, String nome) async {
  const pasta = String.fromEnvironment('PREVIA');
  if (pasta.isEmpty) return;
  await t.runAsync(() async {
    final b = _chave.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$pasta/$nome.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Na prévia, os botões precisam da fonte pelo nome (senão saem em blocos).
ThemeData _tema(String fontes) {
  final base = AppTheme.atual;
  if (fontes.isEmpty) return base;
  const texto = WidgetStatePropertyAll(TextStyle(
      fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w800));
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
        style: base.filledButtonTheme.style!.copyWith(textStyle: texto)),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: base.outlinedButtonTheme.style!.copyWith(textStyle: texto)),
  );
}

Future<void> montar(WidgetTester t, Widget tela) async {
  const fontes = String.fromEnvironment('FONTES');
  if (fontes.isNotEmpty) {
    await t.runAsync(() async {
      for (final (familia, arquivos) in const [
        (
          'Roboto',
          ['Roboto-Regular', 'Roboto-Medium', 'Roboto-Bold', 'Roboto-Black']
        ),
        ('MaterialIcons', ['MaterialIcons-Regular']),
      ]) {
        final fonte = FontLoader(familia);
        for (final a in arquivos) {
          final ext = familia == 'Roboto' ? 'ttf' : 'otf';
          final dados = File('$fontes/$a.$ext').readAsBytesSync();
          fonte.addFont(Future.value(ByteData.sublistView(dados)));
        }
        await fonte.load();
      }
    });
  }
  t.view.physicalSize = const Size(360, 680);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _chave,
    child: MaterialApp(
        debugShowCheckedModeBanner: false, theme: _tema(fontes), home: tela),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('home: Equation HL fica à direita do Go', (t) async {
    var jogar = false;
    await montar(
        t,
        HomeScreen(
          onJogar: () {},
          onMates: () {},
          onTatica: () {},
          onDefesa: () {},
          onEqJogar: () => jogar = true,
          onConfig: () {},
        ));
    expect(t.getTopLeft(find.text('Equation HL')).dx,
        greaterThan(t.getTopLeft(find.text('Go')).dx));
    await t.tap(find.text('Equation HL'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();
    expect(find.text('Aprender o Equation HL'), findsOneWidget);
    await foto(t, 'home');
    await t.tap(find.text('Jogar'));
    await t.pumpAndSettle();
    expect(jogar, isTrue);
  });

  testWidgets('lições cabem em 360x680 e o exercício aceita a dica', (t) async {
    await montar(t, const EquacaoAprenderScreen());
    for (var i = 0; i < licoesEquacao.length; i++) {
      if (licoesEquacao[i].mao != null) {
        await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
        await t.tap(find.byIcon(Icons.lightbulb_outline));
        await t.pumpAndSettle();
        expect(find.text('✓ Essa é a melhor conta!'), findsOneWidget);
        await foto(t, 'licao$i');
      }
      if (i < licoesEquacao.length - 1) {
        await t.tap(find.text('Próxima'));
        await t.pumpAndSettle();
      }
    }
    expect(find.text('Concluir'), findsOneWidget);
  });

  testWidgets('tutorial: todos os passos aparecem na mesa', (t) async {
    await montar(t, const EquacaoMaoScreen());
    for (var i = 0; i < passosMao.length; i++) {
      final p = passosMao[i];
      expect(find.byType(MesaDeFeltro), findsOneWidget);
      expect(find.text(p.titulo), findsOneWidget);
      expect(find.text(p.texto), findsOneWidget);
      await foto(t, 'tutorial${'$i'.padLeft(2, '0')}');
      if (p.cena == Cena.monta) {
        // a melhor conta, tocada carta por carta: 4 + 2 ÷ 9 − √10
        for (final k in ['num0', 'op0', 'num2', 'op2', 'num1', 'op1', 'raiz0']) {
          await t.tap(find.byKey(ValueKey(k)));
          await t.pumpAndSettle();
        }
        await foto(t, 'tutorial_meio');
        expect(find.text('Próximo'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('num3')));
        await t.pumpAndSettle();
        expect(find.text('= 1,06'), findsOneWidget);
        expect(find.text('ficou a 0,06 do 1'), findsOneWidget);
        await foto(t, 'tutorial_pronta');
        await t.tap(find.text('Ficou ótima! Próximo'));
        await t.pumpAndSettle();
      } else if (i < passosMao.length - 1) {
        await t.tap(find.text('Próximo'));
        await t.pumpAndSettle();
      }
    }
    expect(find.text('Concluir'), findsOneWidget);
    await t.tap(find.byIcon(Icons.arrow_back));
    await t.pumpAndSettle();
    expect(find.text('Casos raros'), findsOneWidget);
  });

  testWidgets('tutorial: cabe em tela pequena com letra grande', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await montar(t, const EquacaoMaoScreen());
    t.view.physicalSize = const Size(320, 568);
    await t.pumpAndSettle();
    for (var i = 1; i < passosMao.length; i++) {
      await t.tap(find.text('Próximo'));
      await t.pumpAndSettle(); // tela estourada = falha
    }
    expect(find.text('Concluir'), findsOneWidget);
  });

  testWidgets('regras carregam do arquivo', (t) async {
    await montar(t, const RegrasScreen(arquivo: 'assets/equacao_regras.md'));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle();
    await foto(t, 'regras');
    await t.scrollUntilVisible(find.text('Cartas especiais'), 200);
    expect(find.text('Cartas especiais'), findsOneWidget);
  });

  testWidgets('acabar o tempo não perde a mão: termina a conta na revelação',
      (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    while (p.vez == rival && !p.vezesPendente && p.fase == Fase.aposta1) {
      p.pagar();
    }
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    while (p.fase == Fase.aposta1) {
      p.pagar();
    }
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    await montar(t, EquacaoJogoScreen(partida: p));
    expect(find.text('⏱ 90 s'), findsOneWidget);
    // começa a conta e deixa pela metade
    final n0 = p.maos[jogador].numeros[0];
    await t.ensureVisible(find.byKey(const ValueKey('num0')));
    await t.tap(find.byKey(const ValueKey('num0')));
    for (var i = 0; i < segundosDaConta; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(p.fase, Fase.aposta2);
    expect(p.minhasContas!.baixo ?? p.minhasContas!.alto, isNull);
    await t.pumpAndSettle();
    expect(find.text('Sem conta ainda: termine na revelação.'), findsOneWidget);
    await foto(t, 'tempo_aposta');
    while (p.fase == Fase.aposta2) {
      if (p.vez == jogador) {
        await t.tap(
            find.text(p.paraPagar > 0 ? 'Pagar ${p.paraPagar}' : 'Passar'));
      }
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
    }
    await foto(t, 'tempo_escolha');
    // a mesa inteira cabe sem rolar também na escolha do lado
    expect(
        t
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .maxScrollExtent,
        0);
    await t.tap(find.text('Os dois'));
    await t.pumpAndSettle();
    expect(p.fase, Fase.completar);
    // o lado está travado e a carta já tocada continua lá
    expect(find.text('Alto (20)'), findsNothing);
    final m = t.state<MontadorContaState>(find.byType(MontadorConta));
    expect(m.montagem.termos.single.numero.forca, n0.forca);
    FilledButton mostrar() => t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Mostrar a conta'));
    expect(mostrar().onPressed, isNull);
    await foto(t, 'tempo_completar');
    // o relógio não corre mais
    await t.pump(const Duration(seconds: 200));
    expect(p.fase, Fase.completar);
    for (final alvo in [1, 20]) {
      expect(find.textContaining('Termine a conta do $alvo '), findsOneWidget);
      await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
      await t.tap(find.byIcon(Icons.lightbulb_outline));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Mostrar a conta'));
      await t.tap(find.text('Mostrar a conta'));
      await t.pumpAndSettle();
    }
    expect(p.fase, Fase.fim);
    expect(p.minhaDeclaracao!.osDois, isTrue);
    expect(p.fichas[0] + p.fichas[1], 40);
  });

  testWidgets('sem montar a conta, dá para entregar a mão', (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    while (p.fase != Fase.escolha) {
      if (p.vezesPendente) {
        p.escolherDescarte(p.maos[jogador].descartesDeVezes.first);
      } else if (p.fase == Fase.contas) {
        p.guardarContas(const Declaracao());
      } else {
        p.pagar();
      }
    }
    await montar(t, EquacaoJogoScreen(partida: p));
    await t.tap(find.text('Alto (20)'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Entregar a mão · perde 1 ficha'));
    await t.tap(find.text('Entregar a mão · perde 1 ficha'));
    await t.pumpAndSettle();
    expect(p.fase, Fase.fim);
    expect(p.fichas, [19, 21]);
  });

  /// Mão em que o jogador abre a primeira aposta, sem × pendente.
  Partida abrindo() {
    for (var s = 0;; s++) {
      final p = Partida(random: Random(s), rivalForte: false)..novaRodada();
      if (!p.vezesPendente && p.vez == jogador) return p;
    }
  }

  testWidgets('desistência: a barra para na etapa da aposta', (t) async {
    final p = abrindo()
      ..pagar()
      ..aumentar(2);
    await montar(t, EquacaoJogoScreen(partida: p));
    await t.tap(find.text('Desistir · perde 1 ficha'));
    await t.pumpAndSettle();
    expect(p.fase, Fase.fim);
    expect(find.text('Rodada 1 · Acabou na etapa 2 de 6 · Desistência'),
        findsOneWidget);
    expect(find.textContaining('Revelação'), findsNothing);
    await foto(t, 'desistencia');
    await t.tap(find.text('Próxima rodada'));
    await t.pump();
    expect(find.textContaining('Desistência'), findsNothing);
  });

  testWidgets('aviso da primeira aposta não passa para a aposta final',
      (t) async {
    final p = abrindo()
      ..aumentar(1)
      ..avisoRival = 'Rival pagou.'
      ..pagar();
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    await montar(t, EquacaoJogoScreen(partida: p));
    expect(find.text('Primeira aposta: o rival pagou.'), findsOneWidget);
    await foto(t, 'aviso_contas');
    await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
    await t.tap(find.byIcon(Icons.lightbulb_outline));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Ir para a aposta final'));
    await t.tap(find.text('Ir para a aposta final'));
    await t.pumpAndSettle();
    expect(p.fase, Fase.aposta2);
    expect(p.vez, jogador);
    expect(find.textContaining('ival pagou'), findsNothing);
    await foto(t, 'aviso_final');
  });

  testWidgets('alguém com 0 fichas: a tela explica a aposta pulada', (t) async {
    final p = abrindo();
    p
      ..aumentar(p.maxAumento)
      ..pagar();
    if (p.vezesPendente) p.escolherDescarte(p.maos[0].descartesDeVezes.first);
    await montar(t, EquacaoJogoScreen(partida: p));
    expect(p.semApostas, isTrue);
    expect(
        find.textContaining(
            'Os dois ficaram com 0 fichas: não há mais apostas nesta mão'),
        findsOneWidget);
    expect(find.text('Ir para a aposta final'), findsNothing);
    await foto(t, 'sem_apostas');
    await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
    await t.tap(find.byIcon(Icons.lightbulb_outline));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Ir para a escolha do lado'));
    await t.tap(find.text('Ir para a escolha do lado'));
    await t.pumpAndSettle();
    expect(p.fase, Fase.escolha);
  });

  testWidgets('trocar de aba leva as cartas já montadas', (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    while (p.fase == Fase.aposta1 || p.fase == Fase.aposta2) {
      if (p.vezesPendente) {
        p.escolherDescarte(p.maos[jogador].descartesDeVezes.first);
      } else {
        p.pagar();
      }
    }
    await montar(t, EquacaoJogoScreen(partida: p));
    expect(p.fase, Fase.contas);
    await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
    await t.tap(find.byIcon(Icons.lightbulb_outline));
    await t.pumpAndSettle();
    expect(find.text('Conta do 1 ✓'), findsOneWidget);
    expect(find.text('Conta do 20'), findsOneWidget);
    await t.tap(find.text('Conta do 20'));
    await t.pumpAndSettle();
    // a aba do 20 começou vazia e recebeu as cartas da aba do 1
    expect(find.text('Conta do 20 ✓'), findsOneWidget);
    expect(find.text('Conta do 1 ✓'), findsOneWidget);
  });

  testWidgets('rascunho abre, mostra a divisão e pausa o relógio', (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    while (p.fase == Fase.aposta1 || p.fase == Fase.aposta2) {
      if (p.vezesPendente) {
        p.escolherDescarte(p.maos[jogador].descartesDeVezes.first);
      } else {
        p.pagar();
      }
    }
    await montar(t, EquacaoJogoScreen(partida: p));
    expect(find.text('⏱ 90 s'), findsOneWidget);
    await t.ensureVisible(find.byIcon(Icons.edit_note).first);
    await t.tap(find.byIcon(Icons.edit_note).first);
    await t.pumpAndSettle();
    expect(find.text('Rascunho'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('rasc0')));
    await t.tap(find.byKey(const ValueKey('rasc1')));
    await t.pumpAndSettle();
    final a = p.maos[jogador].numeros[0].valor;
    final b = p.maos[jogador].numeros[1].valor;
    expect(find.text('$a ÷ $b'), findsOneWidget);
    await foto(t, 'rascunho');
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await t.tap(find.byTooltip('Fechar'));
    await t.pumpAndSettle();
    expect(find.text('⏱ 90 s'), findsOneWidget); // o relógio esperou
    await t.pump(const Duration(seconds: 1));
    expect(find.text('⏱ 89 s'), findsOneWidget);
  });

  testWidgets('uma rodada inteira na tela, da aposta ao resultado', (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    await montar(t, EquacaoJogoScreen(partida: p));
    await foto(t, 'aposta');
    Future<void> tocar(Finder f) async {
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    for (var i = 0; i < 40 && p.fase != Fase.fim; i++) {
      if (p.vezesPendente) {
        final op = p.maos[jogador].descartesDeVezes.first!;
        await tocar(find.text('Trocar o ${op.simbolo}'));
      } else if (p.fase == Fase.contas) {
        await tocar(find.byIcon(Icons.lightbulb_outline));
        await foto(t, 'conta');
        await tocar(find.text('Ir para a aposta final'));
      } else if (p.fase == Fase.escolha) {
        await foto(t, 'escolha');
        await tocar(find.text('Baixo (1)'));
      } else if (p.vez == jogador) {
        await foto(t, p.fase == Fase.aposta2 ? 'aposta2' : 'aposta');
        await tocar(
            find.text(p.paraPagar > 0 ? 'Pagar ${p.paraPagar}' : 'Passar'));
      }
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
    }
    expect(p.fase, Fase.fim);
    await foto(t, 'fim');
    expect(find.text('Próxima rodada'), findsOneWidget);
  });
}

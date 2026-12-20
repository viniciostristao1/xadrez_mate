import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/engine/equacao_partida.dart';
import 'package:xadrez_mate/screens/equacao_aprender_screen.dart';
import 'package:xadrez_mate/screens/equacao_jogo_screen.dart';
import 'package:xadrez_mate/screens/home_screen.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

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

Future<void> montar(WidgetTester t, Widget tela) async {
  const fontes = String.fromEnvironment('FONTES');
  if (fontes.isNotEmpty) {
    await t.runAsync(() async {
      for (final (familia, arquivo) in const [
        ('Roboto', 'Roboto-Regular.ttf'),
        ('MaterialIcons', 'MaterialIcons-Regular.otf'),
      ]) {
        final dados = File('$fontes/$arquivo').readAsBytesSync();
        await (FontLoader(familia)
              ..addFont(Future.value(ByteData.sublistView(dados))))
            .load();
      }
    });
  }
  t.view.physicalSize = const Size(360, 680);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(RepaintBoundary(
    key: _chave,
    child: MaterialApp(theme: AppTheme.dark, home: tela),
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

  testWidgets('uma rodada inteira na tela, da aposta ao resultado', (t) async {
    final p = Partida(random: Random(5), rivalForte: false)..novaRodada();
    await montar(t, EquacaoJogoScreen(partida: p));
    await foto(t, 'aposta');
    for (var i = 0; i < 30 && p.fase != Fase.contas && p.fase != Fase.fim; i++) {
      if (p.vezesPendente) {
        await t.tap(find.text('Recusar o ×'));
      } else if (p.vez == jogador) {
        final alvo = p.paraPagar > 0 ? 'Pagar ${p.paraPagar}' : 'Passar';
        await t.ensureVisible(find.text(alvo));
        await t.tap(find.text(alvo));
      }
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
    }
    if (p.fase == Fase.contas) {
      await t.ensureVisible(find.byIcon(Icons.lightbulb_outline));
      await t.tap(find.byIcon(Icons.lightbulb_outline));
      await t.pumpAndSettle();
      await foto(t, 'conta');
      await t.ensureVisible(find.text('Mostrar as cartas'));
      await t.tap(find.text('Mostrar as cartas'));
      await t.pumpAndSettle();
    }
    expect(p.fase, Fase.fim);
    await foto(t, 'fim');
    expect(find.text('Próxima rodada'), findsOneWidget);
  });
}

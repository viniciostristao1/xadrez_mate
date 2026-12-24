// Apoio dos testes de tela: monta a tela num tamanho de celular e, com
// `--dart-define=PREVIA=<pasta>`, grava uma foto de cada uma para conferir com os
// olhos. As fotos usam as fontes de verdade; sem PREVIA vale a fonte de teste,
// que é mais larga (o que couber com ela cabe no aparelho).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xadrez_mate/theme/app_colors.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

const _pasta = String.fromEnvironment('PREVIA');
const _fontes = '/root/flutter/bin/cache/artifacts/material_fonts';
const comFotos = _pasta != '';

final _chave = GlobalKey();

Future<void> _carregarFontes() async {
  for (final (familia, arquivos) in const [
    (
      'Roboto',
      [
        '$_fontes/Roboto-Regular.ttf',
        '$_fontes/Roboto-Medium.ttf',
        '$_fontes/Roboto-Bold.ttf',
        '$_fontes/Roboto-Black.ttf',
      ],
    ),
    ('MaterialIcons', ['$_fontes/MaterialIcons-Regular.otf']),
    ('Fraunces', ['assets/fonts/Fraunces-SemiBold.ttf']),
  ]) {
    final f = FontLoader(familia);
    for (final a in arquivos) {
      f.addFont(Future.value(ByteData.sublistView(File(a).readAsBytesSync())));
    }
    await f.load();
  }
}

/// O tema do app; nas fotos, os botões precisam da fonte pelo nome.
ThemeData _tema() {
  final base = AppTheme.atual;
  if (!comFotos) return base;
  const texto = WidgetStatePropertyAll(
    TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w800),
  );
  return base.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: base.filledButtonTheme.style!.copyWith(textStyle: texto),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: base.outlinedButtonTheme.style!.copyWith(textStyle: texto),
    ),
  );
}

Future<void> montar(
  WidgetTester t,
  Widget tela, {
  Size tamanho = const Size(360, 680),
  double letra = 1,
  AppPalette tema = AppPalette.escuroPremium,
}) async {
  if (comFotos) await t.runAsync(_carregarFontes);
  AppColors.apply(tema);
  addTearDown(() => AppColors.apply(AppPalette.escuroPremium));
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  // sem isto, montar duas vezes a mesma tela reaproveitaria o estado dela
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(
    RepaintBoundary(
      key: _chave,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _tema(),
        home: tela,
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// Grava `<nome>.<largura>x<altura>.rgba` na pasta de PREVIA (cru: gerar PNG
/// aqui derruba o testador nesta VPS; converter com PIL).
Future<void> foto(WidgetTester t, String nome) async {
  if (!comFotos) return;
  // figuras de assets/ só carregam fora do relógio falso do teste
  await t.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 150)),
  );
  await t.pump();
  debugDisableShadows = false;
  void redesenhar(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(redesenhar);
  }

  final b = _chave.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  redesenhar(b);
  await t.pump();
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2);
    final dados = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    File(
      '$_pasta/$nome.${img.width}x${img.height}.rgba',
    ).writeAsBytesSync(dados!.buffer.asUint8List());
  });
  debugDisableShadows = true;
}

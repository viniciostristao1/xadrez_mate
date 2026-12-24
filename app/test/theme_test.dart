import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xadrez_mate/services/theme_service.dart';
import 'package:xadrez_mate/theme/app_colors.dart';
import 'package:xadrez_mate/theme/app_theme.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('tema padrão é Escuro Premium', () async {
    await ThemeService.instance.load();
    expect(ThemeService.instance.palette.id, 'escuroPremium');
    expect(AppColors.accent, AppPalette.escuroPremium.accent);
  });

  test('troca para Escuro Premium aplica em AppColors e persiste', () async {
    await ThemeService.instance.load();
    await ThemeService.instance.setPalette(AppPalette.escuroPremium);

    expect(ThemeService.instance.palette.id, 'escuroPremium');
    expect(AppColors.accent, AppPalette.escuroPremium.accent);
    expect(AppColors.background, AppPalette.escuroPremium.background);

    await ThemeService.instance.load();
    expect(ThemeService.instance.palette.id, 'escuroPremium');
    expect(AppColors.accent, AppPalette.escuroPremium.accent);

    await ThemeService.instance.setPalette(AppPalette.escuroPremium);
  });

  test('troca de tema aplica e o ThemeData segue o claro ou escuro', () async {
    await ThemeService.instance.load();
    for (final p in AppPalette.all) {
      await ThemeService.instance.setPalette(p);
      expect(AppColors.accent, p.accent);
      final t = AppTheme.atual;
      expect(t.brightness, p.brilho);
      expect(t.colorScheme.brightness, p.brilho);
      expect(t.colorScheme.onPrimary, p.onAccent);
      // o tema carregado de novo (reabrir o app) é o mesmo
      await ThemeService.instance.load();
      expect(ThemeService.instance.palette.id, p.id);
    }
    await ThemeService.instance.setPalette(AppPalette.escuroPremium);
  });

  test('só três temas; quem usava um que saiu cai no parecido', () async {
    expect([for (final p in AppPalette.all) p.id],
        ['escuroPremium', 'colheita', 'noite']);
    for (final (velho, novo) in const [
      ('terracota', 'colheita'),
      ('terracotaBloco', 'colheita'),
      ('minimalOutline', 'noite'),
      ('azulRoyal', 'escuroPremium'),
      ('noiteEstrelada', 'escuroPremium'),
    ]) {
      SharedPreferences.setMockInitialValues({'app_theme': velho});
      await ThemeService.instance.load();
      expect(ThemeService.instance.palette.id, novo, reason: velho);
    }
    await ThemeService.instance.setPalette(AppPalette.escuroPremium);
  });

  test('dá para ler: contraste de texto e de botão nos três temas', () {
    double contraste(Color a, Color b) {
      final x = a.computeLuminance(), y = b.computeLuminance();
      return (max(x, y) + .05) / (min(x, y) + .05);
    }

    for (final p in AppPalette.all) {
      for (final fundo in [p.background, p.surface, p.surfaceAlt]) {
        expect(contraste(p.text, fundo), greaterThan(7), reason: p.id);
        expect(contraste(p.dim, fundo), greaterThan(4.5), reason: p.id);
        // o destaque também é letra (nomes de opção, valores)
        expect(contraste(p.accent, fundo), greaterThan(4), reason: p.id);
      }
      expect(contraste(p.onAccent, p.accent), greaterThan(4.5), reason: p.id);
      expect(
          contraste(p.onBotao ?? p.text, p.botao ?? p.surface), greaterThan(7),
          reason: p.id);
    }
  });

  test('byId cai no padrão (Escuro Premium) para id desconhecido ou nulo', () {
    expect(AppPalette.byId('inexistente').id, 'escuroPremium');
    expect(AppPalette.byId(null).id, 'escuroPremium');
  });

  test('todos os temas têm id único e nome não vazio', () {
    final ids = AppPalette.all.map((p) => p.id).toSet();
    expect(ids.length, AppPalette.all.length);
    for (final p in AppPalette.all) {
      expect(p.nome, isNotEmpty);
    }
  });
}

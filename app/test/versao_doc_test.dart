// Guarda de documentação: a "Versão atual" do README (o que o usuário lê) tem que ser a versão
// do pubspec (AGENTS.md §4). Evita cortar versão e deixar o README velho.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// '0.21.0' de "version: 0.21.0+30" no texto do pubspec.
String versaoDoPubspec(String yaml) {
  final m = RegExp(r'^version:\s*(\d+\.\d+\.\d+)\+\d+\s*$', multiLine: true).firstMatch(yaml);
  if (m == null) throw FormatException('pubspec sem "version: X.Y.Z+N"');
  return m.group(1)!;
}

/// '0.21.0' de "**Versão atual:** `v0.21.0` — ..." no texto do README.
String versaoDoReadme(String md) {
  final m = RegExp(r'\*\*Versão atual:\*\*\s*`v(\d+\.\d+\.\d+)').firstMatch(md);
  if (m == null) throw FormatException('README sem "**Versão atual:** `vX.Y.Z`"');
  return m.group(1)!;
}

void main() {
  test('README (Versão atual) = versão do pubspec', () {
    final pub = versaoDoPubspec(File('pubspec.yaml').readAsStringSync());
    final doc = versaoDoReadme(File('../README.md').readAsStringSync());
    expect(doc, pub, reason: 'README diz v$doc mas o pubspec está em $pub — atualize o README (AGENTS.md §4)');
  });

  test('o guarda reprova README/pubspec fora do formato e versões diferentes', () {
    expect(() => versaoDoPubspec('name: x\nversion: 1.0\n'), throwsFormatException);
    expect(() => versaoDoReadme('Versão atual: 0.21.0'), throwsFormatException);
    expect(versaoDoPubspec('version: 0.22.0+31\n'), '0.22.0');
    expect(versaoDoReadme('**Versão atual:** `v0.21.0` — nota'), '0.21.0');
    expect(versaoDoReadme('**Versão atual:** `v0.21.0`') == versaoDoPubspec('version: 0.22.0+31\n'), isFalse);
  });
}

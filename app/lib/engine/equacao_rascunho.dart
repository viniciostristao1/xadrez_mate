import 'dart:math';

// Passo a passo de divisão e de raiz quadrada, para treinar o cálculo
// mental. Só texto: a tela do rascunho desenha estas linhas numa folha.

/// O que a folha escreve: linhas de conta, um resumo e uma dica.
class Rascunho {
  final String titulo;
  final List<String> linhas;
  final String resultado;
  final String? dica;
  const Rascunho(this.titulo, this.linhas, this.resultado, [this.dica]);
}

String _n(num v) {
  var s = v.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return s.replaceAll('.', ',');
}

const _dicasDivisao = <int, String>{
  1: 'Dividir por 1 não muda o número.',
  2: 'Dividir por 2 é tirar a metade.',
  3: 'Dividir por 3: 1 ÷ 3 = 0,333… e 2 ÷ 3 = 0,666…',
  4: 'Dividir por 4 é a metade da metade (1 ÷ 4 = 0,25).',
  5: 'Dividir por 5: dobre o número e ande a vírgula uma casa (a × 2 ÷ 10).',
  6: 'Dividir por 6: divida por 2 e depois por 3.',
  7: 'Dividir por 7: 1 ÷ 7 = 0,142857… (decore: 0,14).',
  8: 'Dividir por 8 é a metade da metade da metade (1 ÷ 8 = 0,125).',
  9: 'Dividir por 9: 1 ÷ 9 = 0,111…, então 5 ÷ 9 = 0,555…',
  10: 'Dividir por 10: ande a vírgula uma casa para a esquerda.',
};

/// Divisão longa de [a] ÷ [b] (a e b de 0 a 10), casa por casa.
Rascunho rascunhoDivisao(int a, int b) {
  final titulo = '$a ÷ $b';
  if (b == 0) {
    return Rascunho(titulo, const ['Não dá para dividir por zero.'], '—');
  }
  if (a == 0) {
    return Rascunho(titulo, ['Zero dividido por qualquer número dá zero.'],
        '= 0');
  }
  final linhas = <String>[];
  var q = a ~/ b;
  var resto = a % b;
  final decimais = StringBuffer();
  if (q == 0) {
    linhas.add('$b não cabe em $a → 0,');
  } else {
    linhas.add('$a ÷ $b = $q, sobra $resto');
    if (resto != 0) linhas.add('põe a vírgula e desce um 0');
  }
  var casas = 0;
  var repete = false;
  while (resto != 0) {
    if (casas == 3) {
      repete = true;
      break;
    }
    final atual = resto * 10;
    final d = atual ~/ b;
    final prod = b * d;
    resto = atual - prod;
    decimais.write(d);
    linhas.add('$atual ÷ $b = $d  ($b×$d=$prod)');
    linhas.add(resto == 0
        ? 'sobra 0: acabou'
        : 'sobra $atual−$prod = $resto');
    casas++;
  }
  final texto = decimais.isEmpty ? '$q' : '$q,$decimais';
  final resultado = repete ? '≈ $texto…' : '= $texto';
  return Rascunho(titulo, linhas, resultado, _dicasDivisao[b]);
}

/// Raiz quadrada de [n] (0 a 10): exata, ou o método de "chute e média".
Rascunho rascunhoRaiz(int n) {
  final titulo = '√$n';
  final k = sqrt(n).floor();
  if (k * k == n) {
    return Rascunho(
        titulo,
        ['$k × $k = $n', 'então a raiz de $n é exata'],
        '= $k',
        'Quadrados perfeitos: √0=0 · √1=1 · √4=2 · √9=3.');
  }
  final linhas = <String>[
    '$k² = ${k * k}  e  ${k + 1}² = ${(k + 1) * (k + 1)}',
    '$n está entre eles → entre $k e ${k + 1}',
  ];
  double g = k + 0.5;
  double m = g;
  for (var i = 0; i < 3; i++) {
    final q = double.parse((n / g).toStringAsFixed(2));
    m = double.parse(((g + q) / 2).toStringAsFixed(2));
    linhas.add(i == 0 ? 'chute: ${_n(g)}' : 'novo chute: ${_n(g)}');
    linhas.add('$n ÷ ${_n(g)} = ${_n(q)}');
    linhas.add('média: (${_n(g)} + ${_n(q)}) ÷ 2 = ${_n(m)}');
    final quad = m * m;
    final bom = (quad - n).abs() <= 0.05;
    linhas.add('confere: ${_n(m)}² ≈ ${_n(quad)}${bom ? '  ✓' : ''}');
    if (bom) break;
    g = m;
  }
  return Rascunho(titulo, linhas, '≈ ${_n(m)}',
      'O valor exato é ${_n(sqrt(n))}. Para a conta, perto basta.');
}

import 'dart:math';

/// Regras do **Equation HL** (Equation High-Low), sem Flutter.
///
/// Baralho: números de 0 a 10 em 4 cores (44) + 4 cartas × + 4 cartas √.
/// Cada jogador começa com + − ÷, recebe 1 número fechado e 2 abertos, aposta,
/// recebe o 4º número, monta as contas com TODAS as cartas, faz a aposta final e
/// só então escolhe: Baixo (perto de 1), Alto (perto de 20) ou Os dois.

/// Operadores entre dois números.
enum Op { mais, menos, vezes, dividir }

extension OpTexto on Op {
  String get simbolo => const ['+', '−', '×', '÷'][index];
}

/// Cores das cartas, da mais fraca para a mais forte (desempate).
enum CorCarta { preto, bronze, prata, ouro }

extension CorTexto on CorCarta {
  String get nome => const ['Preto', 'Bronze', 'Prata', 'Ouro'][index];
}

class Numero {
  final int valor;
  final CorCarta cor;
  const Numero(this.valor, this.cor);

  /// Ordem total (valor, depois cor).
  int get forca => valor * 4 + cor.index;

  @override
  String toString() => '$valor ${cor.nome}';
}

/// Carta do baralho: número, × ou √.
class Carta {
  final Numero? numero;
  final bool raiz;
  const Carta.numero(Numero n)
      : numero = n,
        raiz = false;
  const Carta.raiz()
      : numero = null,
        raiz = true;
  const Carta.vezes()
      : numero = null,
        raiz = false;

  bool get ehVezes => numero == null && !raiz;
}

List<Carta> baralhoNovo(Random r) => [
      for (var v = 0; v <= 10; v++)
        for (final c in CorCarta.values) Carta.numero(Numero(v, c)),
      for (var i = 0; i < 4; i++) const Carta.vezes(),
      for (var i = 0; i < 4; i++) const Carta.raiz(),
    ]..shuffle(r);

/// Cartas de um jogador. `numeros[0]` é a fechada.
class Mao {
  final List<Numero> numeros;
  final List<Op> ops;
  int raizes;

  Mao({List<Numero>? numeros, List<Op>? ops, this.raizes = 0})
      : numeros = numeros ?? [],
        ops = ops ?? [Op.mais, Op.menos, Op.dividir];

  Mao copia() =>
      Mao(numeros: [...numeros], ops: [...ops], raizes: raizes);

  /// O que dá para descartar ao receber um ×: + ou −, ou um × que já tenha
  /// (null: fica igual). Não dá para recusar o ×; o ÷ nunca sai.
  List<Op?> get descartesDeVezes => [
        if (ops.contains(Op.mais)) Op.mais,
        if (ops.contains(Op.menos)) Op.menos,
        if (ops.contains(Op.vezes)) null,
      ];

  void receberVezes(Op? descartar) {
    if (descartar == null) return;
    ops.remove(descartar);
    ops.add(Op.vezes);
  }
}

/// Um número na conta, com quantas raízes foram aplicadas nele.
class Termo {
  final Numero numero;
  final int raizes;
  const Termo(this.numero, [this.raizes = 0]);

  double get valor {
    var v = numero.valor.toDouble();
    for (var i = 0; i < raizes; i++) {
      v = sqrt(v);
    }
    return v;
  }

  @override
  String toString() => '${'√' * raizes}${numero.valor}';
}

/// Conta completa: termos e, entre eles, operadores.
class Conta {
  final List<Termo> termos;
  final List<Op> ops;
  const Conta(this.termos, this.ops);

  /// Resultado com a precedência normal (× e ÷ antes de + e −);
  /// null se dividir por zero.
  double? get resultado => calcular([for (final t in termos) t.valor], ops);

  @override
  String toString() {
    final b = StringBuffer('${termos.first}');
    for (var i = 0; i < ops.length; i++) {
      b.write(' ${ops[i].simbolo} ${termos[i + 1]}');
    }
    return b.toString();
  }
}

double? calcular(List<double> v, List<Op> ops) {
  var soma = 0.0;
  var sinal = 1.0;
  var termo = v[0];
  for (var i = 0; i < ops.length; i++) {
    final x = v[i + 1];
    switch (ops[i]) {
      case Op.vezes:
        termo *= x;
      case Op.dividir:
        if (x == 0) return null;
        termo /= x;
      case Op.mais:
      case Op.menos:
        soma += sinal * termo;
        sinal = ops[i] == Op.mais ? 1 : -1;
        termo = x;
    }
  }
  return soma + sinal * termo;
}

enum Alvo { baixo, alto }

extension AlvoValor on Alvo {
  double get valor => this == Alvo.baixo ? 1 : 20;
  String get nome => this == Alvo.baixo ? 'Baixo' : 'Alto';
}

List<List<T>> _permutacoes<T>(List<T> l) {
  if (l.length <= 1) return [l];
  return [
    for (var i = 0; i < l.length; i++)
      for (final resto
          in _permutacoes([...l.sublist(0, i), ...l.sublist(i + 1)]))
        [l[i], ...resto],
  ];
}

/// A conta mais perto do alvo usando todas as cartas; null se não houver.
Conta? melhorConta(Mao mao, Alvo alvo) {
  final n = mao.numeros.length;
  if (n != mao.ops.length + 1) return null;
  // todas as formas de repartir as raízes (no máximo uma por número)
  var distribuicoes = <List<int>>[List.filled(n, 0)];
  for (var r = 0; r < mao.raizes; r++) {
    distribuicoes = [
      for (final d in distribuicoes)
        for (var i = 0; i < n; i++)
          if (d[i] == 0) [...d]..[i] = 1,
    ];
  }
  final ordensOps = _permutacoes(mao.ops);
  Conta? melhor;
  var menor = double.infinity;
  for (final nums in _permutacoes(mao.numeros)) {
    for (final d in distribuicoes) {
      final termos = [for (var i = 0; i < n; i++) Termo(nums[i], d[i])];
      final valores = [for (final t in termos) t.valor];
      for (final ops in ordensOps) {
        final res = calcular(valores, ops);
        if (res == null) continue;
        final dist = (res - alvo.valor).abs();
        if (dist < menor - 1e-9) {
          menor = dist;
          melhor = Conta(termos, ops);
        }
      }
    }
  }
  return melhor;
}

double distancia(Conta? c, Alvo alvo) {
  final r = c?.resultado;
  return r == null ? double.infinity : (r - alvo.valor).abs();
}

/// > 0 se `a` vence `b` no alvo: menor distância; no empate, Alto = quem tem o
/// maior número (depois a cor mais forte), Baixo = quem tem o menor (cor mais
/// fraca).
int comparar(Alvo alvo, double distA, Mao a, double distB, Mao b) {
  if ((distA - distB).abs() > 1e-9) return distA < distB ? 1 : -1;
  int extremo(Mao m) => m.numeros
      .map((n) => n.forca)
      .reduce(alvo == Alvo.alto ? max : min);
  final dif = extremo(a) - extremo(b);
  return alvo == Alvo.alto ? dif : -dif;
}

/// O que o jogador declarou no fim: as contas presentes definem o lado.
class Declaracao {
  final Conta? baixo;
  final Conta? alto;
  const Declaracao({this.baixo, this.alto});

  bool get osDois => baixo != null && alto != null;
  Conta? conta(Alvo a) => a == Alvo.baixo ? baixo : alto;
  bool joga(Alvo a) => conta(a) != null;
}

/// Quanto do pote vai para cada um (índices 0 e 1) no confronto final. Na
/// divisão, a ficha que sobra de um pote ímpar é descartada.
List<int> repartir(
    int pote, Declaracao d0, Mao m0, Declaracao d1, Mao m1) {
  int venceu(Alvo a) => comparar(a, distancia(d0.conta(a), a), m0,
              distancia(d1.conta(a), a), m1) >
          0
      ? 0
      : 1;
  List<int> tudo(int quem) => quem == 0 ? [pote, 0] : [0, pote];

  // "Os dois" precisa ganhar os dois lados em disputa; senão perde tudo.
  if (d0.osDois || d1.osDois) {
    if (d0.osDois && d1.osDois) {
      final b = venceu(Alvo.baixo), a = venceu(Alvo.alto);
      return a == b ? tudo(a) : [pote ~/ 2, pote ~/ 2];
    }
    final quem = d0.osDois ? 0 : 1;
    final outro = d0.osDois ? d1 : d0;
    final disputado = outro.joga(Alvo.baixo) ? Alvo.baixo : Alvo.alto;
    return tudo(venceu(disputado) == quem ? quem : 1 - quem);
  }
  final a0 = d0.joga(Alvo.baixo) ? Alvo.baixo : Alvo.alto;
  final a1 = d1.joga(Alvo.baixo) ? Alvo.baixo : Alvo.alto;
  // lados diferentes: ninguém se enfrenta, cada um leva metade
  if (a0 != a1) return [pote ~/ 2, pote ~/ 2];
  return tudo(venceu(a0));
}

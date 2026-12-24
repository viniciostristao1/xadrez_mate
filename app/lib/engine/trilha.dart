/// Regras da Trilha (Nine Men's Morris) como na final da 1ª temporada de
/// O Jogo do Diabo. Uma rodada: a posição, as jogadas permitidas e o fim.
/// As rodadas e o placar ficam em `trilha_partida.dart`.
///
/// Os 24 pontos:
///
///     0 ─────────── 1 ─────────── 2
///     │    3 ────── 4 ────── 5    │
///     │    │    6 ─ 7 ─ 8    │    │
///     9 ── 10 ─ 11     12 ── 13 ─ 14
///     │    │    15 ─16─ 17   │    │
///     │    18 ───── 19 ───── 20   │
///     21 ────────── 22 ────────── 23
///
/// Conjuntos de pontos são bits de um `int` (o ponto 5 é `1 << 5`).
library;

const pontosTrilha = 24;
const pecasPorJogador = 9;

/// Com alguém em 3 peças, jogadas de cada um sem tirar nada até a rodada
/// acabar (na série, "dez turnos").
const limiteImpasse = 10;

/// O mesmo com os dois acima de 3 peças. A série não trata do caso; sem isto a
/// rodada poderia não acabar nunca.
const limiteParado = 50;

/// As 16 linhas de três pontos. As diagonais não valem.
const linhasTrilha = <List<int>>[
  [0, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10, 11], //
  [12, 13, 14], [15, 16, 17], [18, 19, 20], [21, 22, 23],
  [0, 9, 21], [3, 10, 18], [6, 11, 15], [1, 4, 7],
  [16, 19, 22], [8, 12, 17], [5, 13, 20], [2, 14, 23],
];

/// Coluna e fileira de cada ponto numa grade 7×7, para o desenho.
const gradeTrilha = <(int, int)>[
  (0, 0), (3, 0), (6, 0), //
  (1, 1), (3, 1), (5, 1),
  (2, 2), (3, 2), (4, 2),
  (0, 3), (1, 3), (2, 3), (4, 3), (5, 3), (6, 3),
  (2, 4), (3, 4), (4, 4),
  (1, 5), (3, 5), (5, 5),
  (0, 6), (3, 6), (6, 6),
];

int bitsDe(Iterable<int> pontos) => pontos.fold(0, (b, p) => b | 1 << p);

List<int> pontosDe(int bits) => [
  for (var p = 0; p < pontosTrilha; p++)
    if (bits & 1 << p != 0) p,
];

int contarBits(int b) {
  var n = 0;
  for (; b != 0; b &= b - 1) {
    n++;
  }
  return n;
}

/// Para cada ponto, os outros dois pontos de cada linha que passa nele (são
/// sempre duas linhas).
final paresTrilha = List<List<int>>.unmodifiable([
  for (var p = 0; p < pontosTrilha; p++)
    [
      for (final l in linhasTrilha)
        if (l.contains(p)) bitsDe(l) & ~(1 << p),
    ],
]);

/// Para cada ponto, os vizinhos: ligados por uma linha, sem nada no caminho.
final vizinhosTrilha = List<int>.unmodifiable([
  for (var p = 0; p < pontosTrilha; p++)
    bitsDe([
      for (final l in linhasTrilha)
        for (var i = 0; i < 2; i++)
          if (l[i] == p) l[i + 1] else if (l[i + 1] == p) l[i],
    ]),
]);

enum CorTrilha {
  preto,
  branco;

  CorTrilha get oposta => this == preto ? branco : preto;
}

/// Uma jogada inteira: pôr em [para] (com [de] nulo) ou mover de [de] a
/// [para]; [tira] é a peça do outro que sai quando a jogada fecha uma trilha.
typedef JogadaTrilha = ({int? de, int para, int? tira});

/// A peça saiu das linhas: foi a um ponto que não é vizinho (só com três peças).
bool voouTrilha(JogadaTrilha j) =>
    j.de != null && vizinhosTrilha[j.de!] & 1 << j.para == 0;

/// Por que um toque não vale.
enum MotivoTrilha { ocupado, vazio, doRival, presa, longe, protegida, propria }

String motivoTrilhaTexto(MotivoTrilha m) => switch (m) {
  MotivoTrilha.ocupado => 'Esse ponto já tem uma peça.',
  MotivoTrilha.vazio => 'Aí não há peça.',
  MotivoTrilha.doRival => 'Essa peça é do outro jogador.',
  MotivoTrilha.presa => 'Essa peça está presa: nenhum vizinho está vazio.',
  MotivoTrilha.longe => 'Ela só anda para um ponto vizinho, pela linha.',
  MotivoTrilha.protegida => 'Essa está numa trilha: não pode sair.',
  MotivoTrilha.propria => 'Essa peça é sua. Tire uma do outro jogador.',
};

enum MotivoFimTrilha { duasPecas, semSaida, impasse }

/// Como a rodada acabou; [vencedora] nula = empate.
typedef FimTrilha = ({CorTrilha? vencedora, MotivoFimTrilha motivo});

/// Uma posição da rodada (imutável: cada jogada devolve outra).
class PosicaoTrilha {
  final int pretas, brancas;

  /// Peças que cada um ainda tem para pôr.
  final int maoPretas, maoBrancas;

  final CorTrilha vez;

  /// Jogadas seguidas, dos dois, sem tirar peça. Só conta depois que as mãos
  /// acabam.
  final int parado;

  PosicaoTrilha({
    this.pretas = 0,
    this.brancas = 0,
    this.maoPretas = pecasPorJogador,
    this.maoBrancas = pecasPorJogador,
    this.vez = CorTrilha.preto,
    this.parado = 0,
  }) : assert(pretas & brancas == 0);

  /// Posição montada (lições e testes); sem peças na mão.
  PosicaoTrilha.montada({
    required List<int> pretas,
    required List<int> brancas,
    int maoPretas = 0,
    int maoBrancas = 0,
    CorTrilha vez = CorTrilha.preto,
    int parado = 0,
  }) : this(
         pretas: bitsDe(pretas),
         brancas: bitsDe(brancas),
         maoPretas: maoPretas,
         maoBrancas: maoBrancas,
         vez: vez,
         parado: parado,
       );

  int bits(CorTrilha c) => c == CorTrilha.preto ? pretas : brancas;
  int mao(CorTrilha c) => c == CorTrilha.preto ? maoPretas : maoBrancas;
  int noTabuleiro(CorTrilha c) => contarBits(bits(c));

  /// Peças que o jogador ainda tem, na mão ou no tabuleiro.
  int vivas(CorTrilha c) => mao(c) + noTabuleiro(c);

  int get vazios => ~(pretas | brancas) & (1 << pontosTrilha) - 1;

  /// As peças só andam depois que os dois puseram todas.
  bool get colocando => maoPretas + maoBrancas > 0;

  /// Com 3 peças, vai para qualquer ponto vazio.
  bool podeVoar(CorTrilha c) => !colocando && noTabuleiro(c) == 3;

  CorTrilha? corEm(int p) => pretas & 1 << p != 0
      ? CorTrilha.preto
      : brancas & 1 << p != 0
      ? CorTrilha.branco
      : null;

  bool emTrilha(int p) {
    final c = corEm(p);
    return c != null && paresTrilha[p].any((par) => bits(c) & par == par);
  }

  /// Pontos aonde a peça em [de] pode ir.
  int destinos(int de) =>
      vazios & (podeVoar(corEm(de)!) ? -1 : vizinhosTrilha[de]);

  /// Peças que quem joga pode mover agora.
  int get moviveis => mao(vez) > 0
      ? 0
      : bitsDe(pontosDe(bits(vez)).where((p) => destinos(p) != 0));

  /// Peças de [dono] que podem ser tiradas: as que não estão em trilha ou, se
  /// todas estiverem, qualquer uma.
  int tiraveis(CorTrilha dono) {
    final soltas = bitsDe(pontosDe(bits(dono)).where((p) => !emTrilha(p)));
    return soltas != 0 ? soltas : bits(dono);
  }

  /// A jogada de quem está na vez fecha uma trilha?
  bool fecha(int? de, int para) {
    final minhas = bits(vez) & ~(de == null ? 0 : 1 << de);
    return paresTrilha[para].any((par) => minhas & par == par);
  }

  /// Os pontos das trilhas que passam por [p] (vazio se não houver).
  int trilhasEm(int p) {
    final c = corEm(p);
    if (c == null) return 0;
    var r = 0;
    for (final par in paresTrilha[p]) {
      if (bits(c) & par == par) r |= par | 1 << p;
    }
    return r;
  }

  /// Pontos onde [c] fecharia uma trilha se a vez fosse dele.
  int ameacas(CorTrilha c) {
    final p = comVez(c);
    var r = 0;
    for (final para in pontosDe(vazios)) {
      final fecha = p.mao(c) > 0
          ? p.fecha(null, para)
          : pontosDe(
              p.bits(c),
            ).any((de) => p.destinos(de) & 1 << para != 0 && p.fecha(de, para));
      if (fecha) r |= 1 << para;
    }
    return r;
  }

  PosicaoTrilha comVez(CorTrilha c) => PosicaoTrilha(
    pretas: pretas,
    brancas: brancas,
    maoPretas: maoPretas,
    maoBrancas: maoBrancas,
    vez: c,
    parado: parado,
  );

  // ---- o que vale tocar ----

  MotivoTrilha? motivoColocar(int p) =>
      corEm(p) == null ? null : MotivoTrilha.ocupado;

  /// Escolher [p] como a peça que vai andar.
  MotivoTrilha? motivoEscolher(int p) => corEm(p) == null
      ? MotivoTrilha.vazio
      : corEm(p) != vez
      ? MotivoTrilha.doRival
      : destinos(p) == 0
      ? MotivoTrilha.presa
      : null;

  MotivoTrilha? motivoMover(int de, int para) => corEm(para) != null
      ? MotivoTrilha.ocupado
      : destinos(de) & 1 << para == 0
      ? MotivoTrilha.longe
      : null;

  /// Tirar a peça [p] depois de fechar uma trilha.
  MotivoTrilha? motivoTirar(int p) => corEm(p) == null
      ? MotivoTrilha.vazio
      : corEm(p) == vez
      ? MotivoTrilha.propria
      : tiraveis(vez.oposta) & 1 << p == 0
      ? MotivoTrilha.protegida
      : null;

  // ---- jogar ----

  bool permitida(JogadaTrilha j) {
    final (:de, :para, :tira) = j;
    final certa = de == null
        ? mao(vez) > 0 && motivoColocar(para) == null
        : mao(vez) == 0 &&
              motivoEscolher(de) == null &&
              motivoMover(de, para) == null;
    if (!certa) return false;
    return fecha(de, para)
        ? tira != null && motivoTirar(tira) == null
        : tira == null;
  }

  /// Todas as jogadas permitidas (uma para cada peça que dá para tirar).
  List<JogadaTrilha> jogadas() {
    final r = <JogadaTrilha>[];
    void juntar(int? de, int para) {
      if (!fecha(de, para)) {
        r.add((de: de, para: para, tira: null));
      } else {
        for (final t in pontosDe(tiraveis(vez.oposta))) {
          r.add((de: de, para: para, tira: t));
        }
      }
    }

    if (mao(vez) > 0) {
      for (final p in pontosDe(vazios)) {
        juntar(null, p);
      }
    } else {
      for (final de in pontosDe(bits(vez))) {
        for (final para in pontosDe(destinos(de))) {
          juntar(de, para);
        }
      }
    }
    return r;
  }

  PosicaoTrilha aplicar(JogadaTrilha j) {
    if (!permitida(j)) throw ArgumentError('jogada não permitida: $j');
    final p = semTirar(j.de, j.para);
    final sai = j.tira == null ? 0 : 1 << j.tira!;
    return PosicaoTrilha(
      pretas: p.pretas & ~sai,
      brancas: p.brancas & ~sai,
      maoPretas: p.maoPretas,
      maoBrancas: p.maoBrancas,
      vez: vez.oposta,
      parado: j.de == null || j.tira != null ? 0 : parado + 1,
    );
  }

  /// Só a primeira metade da jogada: a peça já no lugar, com a vez ainda de
  /// quem jogou. É o que a tela mostra enquanto ele escolhe a peça a tirar.
  PosicaoTrilha semTirar(int? de, int para) {
    final preto = vez == CorTrilha.preto;
    final minhas = bits(vez) & ~(de == null ? 0 : 1 << de) | 1 << para;
    final gasta = de == null ? 1 : 0;
    return PosicaoTrilha(
      pretas: preto ? minhas : pretas,
      brancas: preto ? brancas : minhas,
      maoPretas: maoPretas - (preto ? gasta : 0),
      maoBrancas: maoBrancas - (preto ? 0 : gasta),
      vez: vez,
      parado: parado,
    );
  }

  // ---- fim da rodada ----

  /// Alguém está com 3 peças: vale o impasse de [limiteImpasse] jogadas.
  bool get emImpasse => podeVoar(CorTrilha.preto) || podeVoar(CorTrilha.branco);

  /// Jogadas de cada um que faltam para a rodada acabar sem captura.
  int get faltamParaImpasse =>
      (emImpasse ? limiteImpasse : limiteParado) - parado ~/ 2;

  late final FimTrilha? fim = _fim();

  FimTrilha? _fim() {
    if (vivas(vez) < 3) {
      return (vencedora: vez.oposta, motivo: MotivoFimTrilha.duasPecas);
    }
    if (mao(vez) == 0 && moviveis == 0) {
      return (vencedora: vez.oposta, motivo: MotivoFimTrilha.semSaida);
    }
    if (!colocando && faltamParaImpasse <= 0) {
      final d = noTabuleiro(CorTrilha.preto) - noTabuleiro(CorTrilha.branco);
      return (
        vencedora: d == 0
            ? null
            : d > 0
            ? CorTrilha.preto
            : CorTrilha.branco,
        motivo: MotivoFimTrilha.impasse,
      );
    }
    return null;
  }
}

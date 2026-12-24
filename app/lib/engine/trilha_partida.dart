import 'trilha.dart';

/// Uma partida de Trilha: rodadas, placar e o desfazer. Na série vence quem
/// ganhar duas rodadas; [meta] 1 é a rodada única deste app.
class PartidaTrilha {
  final int meta;

  /// Vencedora de cada rodada já encerrada (null = empate).
  final List<CorTrilha?> resultados = [];

  /// Quem começou a rodada atual.
  CorTrilha comeca;

  final List<JogadaTrilha> jogadas = [];
  final List<PosicaoTrilha> _posicoes;
  final List<JogadaTrilha> _desfeitas = [];

  PartidaTrilha({
    this.meta = 2,
    this.comeca = CorTrilha.preto,
    PosicaoTrilha? inicial,
  }) : _posicoes = [inicial ?? PosicaoTrilha(vez: comeca)];

  PosicaoTrilha get pos => _posicoes.last;
  FimTrilha? get fim => pos.fim;
  int get rodada => resultados.length + 1;

  /// Rodadas vencidas por [c], já com a atual se ela acabou. Sai do fim da
  /// posição, e não de um contador, para o desfazer acertar o placar sozinho.
  int vitorias(CorTrilha c) =>
      resultados.where((r) => r == c).length + (fim?.vencedora == c ? 1 : 0);

  /// Quem ganhou a partida (null = ainda em jogo).
  CorTrilha? get ganhador {
    for (final c in CorTrilha.values) {
      if (vitorias(c) >= meta) return c;
    }
    return null;
  }

  void jogar(JogadaTrilha j) {
    _aplicar(j);
    _desfeitas.clear();
  }

  void _aplicar(JogadaTrilha j) {
    if (fim != null) throw StateError('a rodada acabou');
    _posicoes.add(pos.aplicar(j));
    jogadas.add(j);
  }

  bool get podeDesfazer => jogadas.isNotEmpty;
  bool get podeRefazer => _desfeitas.isNotEmpty;

  void desfazer() {
    _desfeitas.add(jogadas.removeLast());
    _posicoes.removeLast();
  }

  void refazer() => _aplicar(_desfeitas.removeLast());

  /// Quem escolhe quem começa a próxima: a vencedora, como na série. No
  /// empate não há escolha e começa quem não tinha começado.
  CorTrilha get comecoSugerido => fim?.vencedora ?? comeca.oposta;

  void proximaRodada([CorTrilha? quem]) {
    final f = fim;
    if (f == null || ganhador != null) {
      throw StateError('não há próxima rodada');
    }
    comeca = quem ?? comecoSugerido;
    resultados.add(f.vencedora);
    jogadas.clear();
    _desfeitas.clear();
    _posicoes
      ..clear()
      ..add(PosicaoTrilha(vez: comeca));
  }

  Map<String, dynamic> toJson() => {
    'meta': meta,
    'comeca': comeca.name,
    'resultados': [for (final r in resultados) r?.name],
    'jogadas': [
      for (final j in jogadas) [j.de, j.para, j.tira],
    ],
  };

  /// Refaz a partida jogando de novo; para no que não for permitido.
  factory PartidaTrilha.fromJson(Map<String, dynamic> m) {
    CorTrilha cor(Object? s) => CorTrilha.values.byName(s as String);
    final p = PartidaTrilha(
      meta: m['meta'] == 1 ? 1 : 2,
      comeca: cor(m['comeca']),
    );
    for (final r in m['resultados'] as List) {
      p.resultados.add(r == null ? null : cor(r));
    }
    for (final j in m['jogadas'] as List) {
      final jogada = (de: j[0] as int?, para: j[1] as int, tira: j[2] as int?);
      if (p.fim != null || !p.pos.permitida(jogada)) break;
      p.jogar(jogada);
    }
    return p;
  }
}

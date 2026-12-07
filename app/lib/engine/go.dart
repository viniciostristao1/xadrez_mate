// Motor do jogo de Go (jogo chinês de tabuleiro com pedras).
//
// Puro Dart, sem Flutter: todas as regras moram aqui, como no xadrez
// (`chess.dart`). Regras adotadas:
//   - captura: pedra (ou grupo ligado) sem liberdades sai do tabuleiro;
//   - suicídio proibido, a menos que o lance capture antes;
//   - ko simples: não se pode recriar a posição de dois lances atrás;
//   - dois passes seguidos encerram a partida;
//   - pontuação por área (pedras + território) com komi 6,5 para as brancas.
// Sem marcação de pedras mortas: o placar é o do tabuleiro como está.

/// Cor das pedras. Preto começa.
enum CorGo {
  preto,
  branco;

  CorGo get oposta => this == CorGo.preto ? CorGo.branco : CorGo.preto;
}

/// Um cruzamento do tabuleiro: coluna [x] e linha [y], a partir de 0 (canto
/// superior esquerdo).
typedef PontoGo = ({int x, int y});

/// Por que um ponto não pode receber pedra agora (usado nas dicas do tutorial).
enum MotivoGo { ocupado, foraDoTabuleiro, suicidio, ko, partidaEncerrada }

/// Texto em português do motivo (balões e avisos).
String motivoGoTexto(MotivoGo m) => switch (m) {
      MotivoGo.ocupado => 'Esse ponto já tem uma pedra.',
      MotivoGo.foraDoTabuleiro => 'Esse ponto está fora do tabuleiro.',
      MotivoGo.suicidio =>
        'Não pode: a pedra ficaria sem liberdades e seria capturada na hora (suicídio).',
      MotivoGo.ko =>
        'Não pode agora: a recaptura repetiria a posição anterior (ko). Jogue em outro lugar primeiro.',
      MotivoGo.partidaEncerrada => 'A partida já terminou.',
    };

/// Um lance registrado. [ponto] nulo = passe. [capturadas] são as pedras
/// retiradas por este lance (da cor oposta).
class LanceGo {
  final CorGo cor;
  final PontoGo? ponto;
  final List<PontoGo> capturadas;

  const LanceGo({
    required this.cor,
    required this.ponto,
    this.capturadas = const [],
  });

  bool get ehPasse => ponto == null;
}

/// Resultado da contagem por área.
class PlacarGo {
  final int pedrasPretas;
  final int pedrasBrancas;
  final int territorioPretas;
  final int territorioBrancas;
  final double komi;

  /// Casas de território e a cor que as controla (casas neutras ficam de fora).
  final Map<PontoGo, CorGo> territorio;

  const PlacarGo({
    required this.pedrasPretas,
    required this.pedrasBrancas,
    required this.territorioPretas,
    required this.territorioBrancas,
    required this.komi,
    required this.territorio,
  });

  int get pretas => pedrasPretas + territorioPretas;
  double get brancas => pedrasBrancas + territorioBrancas + komi;
  CorGo get vencedora => brancas > pretas ? CorGo.branco : CorGo.preto;
  double get diferenca => (brancas - pretas).abs();
}

class _Tentativa {
  final MotivoGo? motivo;
  final List<CorGo?> celulas;
  final List<int> capturas;
  const _Tentativa(this.motivo, this.celulas, this.capturas);
}

class _Foto {
  final List<CorGo?> celulas;
  final CorGo vez;
  final int passes;
  final Map<CorGo, int> capturas;
  const _Foto(this.celulas, this.vez, this.passes, this.capturas);
}

/// Uma partida de Go em andamento (ou posição montada para uma lição).
class GoPartida {
  static const komiPadrao = 6.5;

  final int tamanho;
  final double komi;

  /// Quem joga agora.
  CorGo vez;

  final List<CorGo?> _celulas;
  final List<LanceGo> _lances = [];
  final List<_Foto> _fotos = [];

  /// Tabuleiro após cada lance (índice 0 = posição inicial). Usado no ko.
  final List<String> _tabuleiros = [];
  final Map<CorGo, int> _capturas = {CorGo.preto: 0, CorGo.branco: 0};
  int _passesSeguidos = 0;

  GoPartida({
    this.tamanho = 9,
    this.komi = komiPadrao,
    this.vez = CorGo.preto,
    Iterable<PontoGo> pretas = const [],
    Iterable<PontoGo> brancas = const [],
  })  : assert(tamanho >= 5 && tamanho <= 19),
        _celulas = List<CorGo?>.filled(tamanho * tamanho, null) {
    for (final p in pretas) {
      _celulas[_i(p.x, p.y)] = CorGo.preto;
    }
    for (final p in brancas) {
      _celulas[_i(p.x, p.y)] = CorGo.branco;
    }
    _tabuleiros.add(_chave(_celulas));
  }

  // ------------------------------------------------------------------
  // Consultas
  // ------------------------------------------------------------------

  bool get encerrada => _passesSeguidos >= 2;
  bool get ultimoFoiPasse => _lances.isNotEmpty && _lances.last.ehPasse;
  List<LanceGo> get lances => List.unmodifiable(_lances);
  int capturadasPor(CorGo cor) => _capturas[cor]!;

  bool dentro(int x, int y) => x >= 0 && y >= 0 && x < tamanho && y < tamanho;

  /// Cor da pedra em (x, y), ou null se vazio. Exige ponto dentro do tabuleiro.
  CorGo? corEm(int x, int y) => _celulas[_i(x, y)];

  /// Motivo pelo qual (x, y) não pode receber pedra de quem joga agora;
  /// null = pode jogar.
  MotivoGo? motivoIlegal(int x, int y) => _tentar(x, y, vez).motivo;

  bool podeJogar(int x, int y) => motivoIlegal(x, y) == null;

  /// Todos os pontos onde quem joga agora pode colocar pedra.
  List<PontoGo> jogadasPermitidas() {
    if (encerrada) return const [];
    final r = <PontoGo>[];
    for (var y = 0; y < tamanho; y++) {
      for (var x = 0; x < tamanho; x++) {
        if (_celulas[_i(x, y)] == null && _tentar(x, y, vez).motivo == null) {
          r.add((x: x, y: y));
        }
      }
    }
    return r;
  }

  /// Liberdades (casas vazias encostadas) do grupo que contém (x, y).
  List<PontoGo> libertades(int x, int y) {
    final i = _i(x, y);
    if (_celulas[i] == null) return const [];
    final g = _grupoEm(_celulas, i);
    return [for (final l in g.liberdades) _ponto(l)];
  }

  /// O lance de quem joga agora em (x, y) capturaria pedras?
  bool capturaria(int x, int y) {
    final t = _tentar(x, y, vez);
    return t.motivo == null && t.capturas.isNotEmpty;
  }

  /// (x, y) vazio e cercado só por pedras de [cor] (olho próprio).
  bool olhoDe(int x, int y, CorGo cor) {
    final i = _i(x, y);
    if (_celulas[i] != null) return false;
    return _vizinhosIdx(i).every((v) => _celulas[v] == cor);
  }

  // ------------------------------------------------------------------
  // Lances
  // ------------------------------------------------------------------

  /// Joga pedra de quem joga agora em (x, y). Lança [StateError] se ilegal.
  LanceGo jogar(int x, int y) {
    final t = _tentar(x, y, vez);
    if (t.motivo != null) {
      throw StateError('Lance ilegal em ($x, $y): ${t.motivo}');
    }
    _empilhaFoto();
    final cor = vez;
    _celulas.setAll(0, t.celulas);
    _capturas[cor] = _capturas[cor]! + t.capturas.length;
    _passesSeguidos = 0;
    _tabuleiros.add(_chave(_celulas));
    final lance = LanceGo(
      cor: cor,
      ponto: (x: x, y: y),
      capturadas: [for (final i in t.capturas) _ponto(i)],
    );
    _lances.add(lance);
    vez = cor.oposta;
    return lance;
  }

  /// Passe de quem joga agora. Dois passes seguidos encerram a partida.
  void passar() {
    if (encerrada) return;
    _empilhaFoto();
    _lances.add(LanceGo(cor: vez, ponto: null));
    _passesSeguidos++;
    _tabuleiros.add(_chave(_celulas));
    vez = vez.oposta;
  }

  /// Desfaz o último lance (ou passe). Devolve false se não há o que desfazer.
  bool desfazer() {
    if (_fotos.isEmpty) return false;
    final f = _fotos.removeLast();
    _celulas.setAll(0, f.celulas);
    vez = f.vez;
    _passesSeguidos = f.passes;
    _capturas
      ..clear()
      ..addAll(f.capturas);
    _lances.removeLast();
    _tabuleiros.removeLast();
    return true;
  }

  // ------------------------------------------------------------------
  // Placar
  // ------------------------------------------------------------------

  /// Contagem por área: pedras de cada cor + regiões vazias cercadas só por
  /// uma cor (território). Regiões tocadas pelas duas cores são neutras.
  PlacarGo pontuacao() {
    var pedrasP = 0;
    var pedrasB = 0;
    var terrP = 0;
    var terrB = 0;
    final territorio = <PontoGo, CorGo>{};
    final visto = <int>{};
    for (var i = 0; i < _celulas.length; i++) {
      final c = _celulas[i];
      if (c == CorGo.preto) {
        pedrasP++;
        continue;
      }
      if (c == CorGo.branco) {
        pedrasB++;
        continue;
      }
      if (visto.contains(i)) continue;
      final regiao = <int>[];
      final donos = <CorGo>{};
      final pilha = [i];
      visto.add(i);
      while (pilha.isNotEmpty) {
        final a = pilha.removeLast();
        regiao.add(a);
        for (final v in _vizinhosIdx(a)) {
          final cv = _celulas[v];
          if (cv == null) {
            if (visto.add(v)) pilha.add(v);
          } else {
            donos.add(cv);
          }
        }
      }
      if (donos.length == 1) {
        final dono = donos.first;
        for (final a in regiao) {
          territorio[_ponto(a)] = dono;
        }
        if (dono == CorGo.preto) {
          terrP += regiao.length;
        } else {
          terrB += regiao.length;
        }
      }
    }
    return PlacarGo(
      pedrasPretas: pedrasP,
      pedrasBrancas: pedrasB,
      territorioPretas: terrP,
      territorioBrancas: terrB,
      komi: komi,
      territorio: territorio,
    );
  }

  // ------------------------------------------------------------------
  // Internos
  // ------------------------------------------------------------------

  int _i(int x, int y) => y * tamanho + x;

  PontoGo _ponto(int i) => (x: i % tamanho, y: i ~/ tamanho);

  String _chave(List<CorGo?> c) => c
      .map((e) => e == null ? '.' : (e == CorGo.preto ? 'P' : 'B'))
      .join();

  void _empilhaFoto() {
    _fotos.add(_Foto(
      List<CorGo?>.of(_celulas),
      vez,
      _passesSeguidos,
      Map<CorGo, int>.of(_capturas),
    ));
  }

  List<int> _vizinhosIdx(int idx) {
    final x = idx % tamanho;
    final y = idx ~/ tamanho;
    return [
      if (x > 0) idx - 1,
      if (x < tamanho - 1) idx + 1,
      if (y > 0) idx - tamanho,
      if (y < tamanho - 1) idx + tamanho,
    ];
  }

  /// Grupo ligado de pedras da mesma cor que contém [inicio] e suas liberdades.
  ({Set<int> pedras, Set<int> liberdades}) _grupoEm(
      List<CorGo?> c, int inicio) {
    final cor = c[inicio]!;
    final pedras = <int>{inicio};
    final libs = <int>{};
    final pilha = [inicio];
    while (pilha.isNotEmpty) {
      final a = pilha.removeLast();
      for (final v in _vizinhosIdx(a)) {
        if (c[v] == null) {
          libs.add(v);
        } else if (c[v] == cor && pedras.add(v)) {
          pilha.add(v);
        }
      }
    }
    return (pedras: pedras, liberdades: libs);
  }

  /// Simula o lance sem alterar a partida: captura primeiro, depois verifica
  /// suicídio e ko.
  _Tentativa _tentar(int x, int y, CorGo cor) {
    if (encerrada) {
      return const _Tentativa(MotivoGo.partidaEncerrada, [], []);
    }
    if (!dentro(x, y)) {
      return const _Tentativa(MotivoGo.foraDoTabuleiro, [], []);
    }
    final idx = _i(x, y);
    if (_celulas[idx] != null) {
      return const _Tentativa(MotivoGo.ocupado, [], []);
    }
    final c = List<CorGo?>.of(_celulas);
    c[idx] = cor;
    final capturas = <int>[];
    for (final v in _vizinhosIdx(idx)) {
      if (c[v] == cor.oposta) {
        final g = _grupoEm(c, v);
        if (g.liberdades.isEmpty) {
          for (final p in g.pedras) {
            c[p] = null;
            capturas.add(p);
          }
        }
      }
    }
    if (_grupoEm(c, idx).liberdades.isEmpty) {
      return const _Tentativa(MotivoGo.suicidio, [], []);
    }
    if (_tabuleiros.length >= 2 &&
        _chave(c) == _tabuleiros[_tabuleiros.length - 2]) {
      return const _Tentativa(MotivoGo.ko, [], []);
    }
    return _Tentativa(null, c, capturas);
  }
}

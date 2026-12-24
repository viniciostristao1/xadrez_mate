import 'dart:math';
import 'dart:typed_data';

import 'trilha.dart';

/// Rival da Trilha, em três níveis:
///   1 — Iniciante: fecha trilha quase sempre que dá, tapa a sua só às vezes e
///       não tem plano. É para o aluno ganhar.
///   2 — Intermediário: olha três jogadas à frente e de vez em quando fica com
///       a segunda melhor.
///   3 — Avançado: pensa o mais fundo que [nos] permite e joga a melhor.
///
/// O nível 3 também dá a Dica (`trilha_dica.dart`).
class TrilhaIA {
  final int nivel;

  /// Posições examinadas por jogada no nível 3: é o que limita o tempo.
  final int nos;

  final Random _rnd;

  TrilhaIA({this.nivel = 3, int? semente, this.nos = 60000})
    : _rnd = Random(semente);

  JogadaTrilha escolher(PosicaoTrilha p) => switch (nivel) {
    1 => _iniciante(p),
    2 => _intermediario(p),
    _ => melhor(p),
  };

  /// A melhor jogada que o motor encontra. Com [entre], só entre essas.
  JogadaTrilha melhor(PosicaoTrilha p, {List<JogadaTrilha>? entre}) {
    // embaralhar faz as jogadas de mesmo valor variarem de uma partida a outra
    final js = [...entre ?? p.jogadas()]..shuffle(_rnd);
    if (js.length == 1) return js.first;
    return _Busca(nos).melhor(p, js);
  }

  JogadaTrilha _iniciante(PosicaoTrilha p) {
    final js = p.jogadas()..shuffle(_rnd);
    final fecham = js.where((j) => j.tira != null);
    if (fecham.isNotEmpty && _rnd.nextDouble() < .8) return fecham.first;
    final perigo = p.ameacas(p.vez.oposta);
    final tapam = js.where((j) => perigo & 1 << j.para != 0);
    if (tapam.isNotEmpty && _rnd.nextDouble() < .45) return tapam.first;
    // sem nada urgente, junta duas em linha em vez de espalhar à toa
    final juntam = js.where((j) => p.aplicar(j).ameacas(p.vez) != 0);
    if (juntam.isNotEmpty && _rnd.nextDouble() < .5) return juntam.first;
    return js.first;
  }

  JogadaTrilha _intermediario(PosicaoTrilha p) {
    final js = p.jogadas()..shuffle(_rnd);
    final notas = _Busca(1 << 30).notas(p, js, 3);
    final ordem = [for (var i = 0; i < js.length; i++) i]
      ..sort((a, b) => notas[b].compareTo(notas[a]));
    // a segunda só quando não custa uma peça
    if (ordem.length > 1 &&
        notas[ordem[0]] - notas[ordem[1]] < 60 &&
        _rnd.nextDouble() < .3) {
      return js[ordem[1]];
    }
    return js[ordem[0]];
  }
}

/// Busca alfa-beta sobre bits. As regras são as de `trilha.dart`, reescritas
/// para não criar um objeto por posição; `trilha_ia_test.dart` confere as duas.
class _Busca {
  static const _vitoria = 100000;
  static const _nada = 31;
  static const _maxNivel = 40;
  static const _tamanho = 1 << 16;

  static final _linhas = [for (final l in linhasTrilha) bitsDe(l)];
  static final _pares = [for (final p in paresTrilha) ...p];
  static final _bitsDe12 = Uint8List.fromList([
    for (var i = 0; i < 4096; i++) contarBits(i),
  ]);

  final int limite;
  int _nos = 0;
  bool _parou = false;

  final _jogadas = List.generate(_maxNivel, (_) => Int32List(400));
  final _ordem = List.generate(_maxNivel, (_) => Int32List(400));

  // posições já vistas: chave, nota, e (profundidade, tipo, jogada) juntos
  final _chaves = Int64List(_tamanho)..fillRange(0, _tamanho, -1);
  final _valores = Int32List(_tamanho);
  final _dados = Int32List(_tamanho);

  _Busca(this.limite);

  static int _conta(int b) => _bitsDe12[b & 4095] + _bitsDe12[b >> 12];
  static int _menor(int b) => (b & -b).bitLength - 1;
  static bool _fecha(int minhas, int p) {
    final a = _pares[2 * p], b = _pares[2 * p + 1];
    return minhas & a == a || minhas & b == b;
  }

  JogadaTrilha melhor(PosicaoTrilha p, List<JogadaTrilha> js) {
    var ordem = [...js];
    for (var prof = 1; prof <= 20; prof++) {
      final n = notas(p, ordem, prof, corta: true);
      if (_parou) break;
      final idx = [for (var i = 0; i < ordem.length; i++) i]
        ..sort((a, b) => n[b] != n[a] ? n[b].compareTo(n[a]) : a.compareTo(b));
      ordem = [for (final i in idx) ordem[i]];
      if (n[idx.first].abs() > _vitoria - 100) break; // já sabe o fim
    }
    return ordem.first;
  }

  /// A nota de cada jogada, olhando [prof] jogadas. Com [corta], só a da melhor
  /// é exata; as outras ficam no máximo iguais a ela.
  List<int> notas(
    PosicaoTrilha p,
    List<JogadaTrilha> js,
    int prof, {
    bool corta = false,
  }) {
    final r = List.filled(js.length, -_vitoria * 2);
    var alfa = -_vitoria * 2;
    for (var i = 0; i < js.length; i++) {
      final d = p.aplicar(js[i]);
      final eu = d.vez, ele = eu.oposta;
      final n = -_nega(
        d.bits(eu),
        d.bits(ele),
        d.mao(eu),
        d.mao(ele),
        d.parado,
        prof - 1,
        1,
        -_vitoria * 2,
        corta ? -alfa : _vitoria * 2,
      );
      if (_parou) return r;
      // empatada no corte pode ser pior: fica logo abaixo da melhor
      r[i] = corta && i > 0 && n <= alfa ? min(n, alfa - 1) : n;
      alfa = max(alfa, n);
    }
    return r;
  }

  int _nega(
    int eu,
    int ele,
    int maoEu,
    int maoEle,
    int parado,
    int prof,
    int nivel,
    int alfa,
    int beta,
  ) {
    if (++_nos > limite) {
      _parou = true;
      return 0;
    }
    final nEu = _conta(eu), nEle = _conta(ele);
    if (nEu + maoEu < 3) return nivel - _vitoria;
    final andando = maoEu + maoEle == 0;
    var perto = false;
    if (andando) {
      final fim = 2 * (nEu == 3 || nEle == 3 ? limiteImpasse : limiteParado);
      if (parado >= fim) {
        return nEu == nEle
            ? 0
            : nEu > nEle
            ? _vitoria - nivel
            : nivel - _vitoria;
      }
      // a tabela não guarda o contador: perto do limite ela enganaria
      perto = parado + prof >= fim;
    }
    final js = _jogadas[nivel];
    final n = _gerar(eu, ele, maoEu, maoEle, nEu, js);
    if (n == 0) return nivel - _vitoria; // sem saída
    if (prof <= 0 || nivel >= _maxNivel - 1) {
      return _nota(eu, ele, maoEu, maoEle, nEu, nEle);
    }

    final chave = eu | ele << 24 | maoEu << 48 | maoEle << 52;
    final casa = (chave ^ chave >> 19 ^ chave >> 37) & _tamanho - 1;
    var daTabela = -1;
    if (_chaves[casa] == chave) {
      final d = _dados[casa];
      daTabela = d >> 8;
      if (!perto && (d & 63) >= prof) {
        final v = _valores[casa], tipo = d >> 6 & 3;
        if (tipo == 0 || tipo == 1 && v >= beta || tipo == 2 && v <= alfa) {
          return v;
        }
      }
    }

    final ordem = _ordem[nivel];
    for (var i = 0; i < n; i++) {
      ordem[i] = _peso(js[i], eu, ele, daTabela);
    }
    var melhor = -_vitoria * 2, melhorJogada = js[0], a = alfa;
    for (var i = 0; i < n; i++) {
      var k = i;
      for (var x = i + 1; x < n; x++) {
        if (ordem[x] > ordem[k]) k = x;
      }
      final j = js[k];
      js[k] = js[i];
      ordem[k] = ordem[i];

      final de = j & 31, para = j >> 5 & 31, tira = j >> 10;
      final minhas = eu & ~(de == _nada ? 0 : 1 << de) | 1 << para;
      final v = -_nega(
        tira == _nada ? ele : ele & ~(1 << tira),
        minhas,
        maoEle,
        de == _nada ? maoEu - 1 : maoEu,
        !andando || tira != _nada ? 0 : parado + 1,
        prof - 1,
        nivel + 1,
        -beta,
        -a,
      );
      if (_parou) return 0;
      if (v > melhor) {
        melhor = v;
        melhorJogada = j;
        if (v > a) a = v;
        if (a >= beta) break;
      }
    }
    if (!perto) {
      final tipo = melhor <= alfa
          ? 2
          : melhor >= beta
          ? 1
          : 0;
      _chaves[casa] = chave;
      _valores[casa] = melhor;
      _dados[casa] = melhorJogada << 8 | tipo << 6 | prof;
    }
    return melhor;
  }

  int _gerar(int eu, int ele, int maoEu, int maoEle, int nEu, Int32List js) {
    final vazios = ~(eu | ele) & 0xFFFFFF;
    var n = 0, podem = 0;
    void juntar(int de, int minhas, int destinos) {
      for (var v = destinos; v != 0; v &= v - 1) {
        final para = _menor(v), j = de | para << 5;
        if (!_fecha(minhas, para)) {
          js[n++] = j | _nada << 10;
          continue;
        }
        if (podem == 0) {
          for (var t = ele; t != 0; t &= t - 1) {
            final q = _menor(t);
            if (!_fecha(ele, q)) podem |= 1 << q;
          }
          if (podem == 0) podem = ele;
        }
        for (var t = podem; t != 0; t &= t - 1) {
          js[n++] = j | _menor(t) << 10;
        }
      }
    }

    if (maoEu > 0) {
      juntar(_nada, eu, vazios);
    } else {
      final voa = maoEle == 0 && nEu == 3;
      for (var m = eu; m != 0; m &= m - 1) {
        final de = _menor(m);
        juntar(de, eu & ~(1 << de), voa ? vazios : vazios & vizinhosTrilha[de]);
      }
    }
    return n;
  }

  /// Ordem de exame: primeiro o que costuma ser bom, para cortar cedo.
  static int _peso(int j, int eu, int ele, int daTabela) {
    if (j == daTabela) return 1 << 20;
    final de = j & 31, para = j >> 5 & 31, tira = j >> 10;
    var r =
        _bitsDe12[vizinhosTrilha[para] & 4095] +
        _bitsDe12[vizinhosTrilha[para] >> 12];
    if (tira != _nada) r += 1000;
    if (_fecha(ele, para)) r += 500;
    final minhas = eu & ~(de == _nada ? 0 : 1 << de);
    if (minhas & _pares[2 * para] != 0 && ele & _pares[2 * para] == 0) r += 20;
    if (minhas & _pares[2 * para + 1] != 0 && ele & _pares[2 * para + 1] == 0) {
      r += 20;
    }
    return r;
  }

  /// Quanto a posição vale para quem joga: peças, trilhas, duas em linha com o
  /// terceiro ponto vazio e pontos livres ao redor.
  static int _nota(int eu, int ele, int maoEu, int maoEle, int nEu, int nEle) {
    final vazios = ~(eu | ele) & 0xFFFFFF;
    final andando = maoEu + maoEle == 0;
    var r = 110 * (nEu + maoEu - nEle - maoEle);
    for (final l in _linhas) {
      final a = eu & l, b = ele & l;
      if (b == 0) {
        r += _linha(a, l, eu, andando && nEu > 3);
      } else if (a == 0) {
        r -= _linha(b, l, ele, andando && nEle > 3);
      }
    }
    return r +
        3 *
            (_saidas(eu, vazios, andando, nEu) -
                _saidas(ele, vazios, andando, nEle));
  }

  static int _linha(int minhas, int linha, int todas, bool anda) {
    if (minhas == linha) return 12;
    if (minhas & minhas - 1 == 0) return 0; // uma ou nenhuma
    if (!anda) return 14;
    // andando, só ameaça se uma terceira peça alcança o ponto que falta
    final falta = _menor(linha & ~minhas);
    return vizinhosTrilha[falta] & todas & ~linha != 0 ? 22 : 6;
  }

  static int _saidas(int minhas, int vazios, bool andando, int n) {
    if (andando && n == 3) return 14;
    var r = 0;
    for (var m = minhas; m != 0; m &= m - 1) {
      r += _conta(vizinhosTrilha[_menor(m)] & vazios);
    }
    return r;
  }
}

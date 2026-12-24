import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/trilha.dart';
import '../engine/trilha_partida.dart';

/// Como se joga a partida: escolhido na entrada e guardado com ela.
class AjustesTrilha {
  final bool contraRival;

  /// 1 = Iniciante, 2 = Intermediário, 3 = Avançado.
  final int nivel;

  /// Cor de quem joga contra o rival. As pretas começam a 1ª rodada.
  final CorTrilha cor;

  /// 90 segundos por jogada, como na série.
  final bool relogio;

  /// Rodadas para vencer: 2 (melhor de três, como na série) ou 1.
  final int meta;

  const AjustesTrilha({
    this.contraRival = true,
    this.nivel = 1,
    this.cor = CorTrilha.preto,
    this.relogio = true,
    this.meta = 2,
  });

  AjustesTrilha com({
    bool? contraRival,
    int? nivel,
    CorTrilha? cor,
    bool? relogio,
    int? meta,
  }) => AjustesTrilha(
    contraRival: contraRival ?? this.contraRival,
    nivel: nivel ?? this.nivel,
    cor: cor ?? this.cor,
    relogio: relogio ?? this.relogio,
    meta: meta ?? this.meta,
  );

  Map<String, dynamic> toJson() => {
    'rival': contraRival,
    'nivel': nivel,
    'cor': cor.name,
    'relogio': relogio,
    'meta': meta,
  };

  AjustesTrilha.fromJson(Map<String, dynamic> m)
    : contraRival = m['rival'] != false,
      nivel = ((m['nivel'] as num?)?.toInt() ?? 1).clamp(1, 3),
      cor = m['cor'] == 'branco' ? CorTrilha.branco : CorTrilha.preto,
      relogio = m['relogio'] != false,
      meta = m['meta'] == 1 ? 1 : 2;
}

typedef TrilhaSalva = ({AjustesTrilha ajustes, PartidaTrilha partida});

/// O que a Trilha guarda no aparelho (`shared_preferences`): a partida em
/// andamento (uma só), os últimos ajustes, as lições feitas e se o jogador já
/// conhece o jogo. Toda falha é engolida: sem isso o jogo funciona igual, só
/// não lembra.
class TrilhaPartidaService {
  static const _kSalva = 'trilha_partida_salva';
  static const _kAjustes = 'trilha_ajustes';
  static const _kPerigo = 'trilha_avisa_perigo';
  static const _kLicoes = 'trilha_licoes_concluidas';
  static const _kConhece = 'trilha_conhece';

  static Future<T> _ler<T>(T Function(SharedPreferences p) f, T semNada) async {
    try {
      return f(await SharedPreferences.getInstance());
    } catch (_) {
      return semNada;
    }
  }

  static Future<void> _gravar(
    Future<void> Function(SharedPreferences p) f,
  ) async {
    try {
      await f(await SharedPreferences.getInstance());
    } catch (_) {}
  }

  static Future<TrilhaSalva?> carregar() => _ler((p) {
    final m = jsonDecode(p.getString(_kSalva) ?? 'null');
    if (m is! Map<String, dynamic>) return null;
    return (
      ajustes: AjustesTrilha.fromJson(m['ajustes'] as Map<String, dynamic>),
      partida: PartidaTrilha.fromJson(m['partida'] as Map<String, dynamic>),
    );
  }, null);

  /// Partida ainda sem jogadas, ou já ganha, não fica guardada.
  static Future<void> salvar(AjustesTrilha a, PartidaTrilha partida) {
    final vazia = partida.jogadas.isEmpty && partida.resultados.isEmpty;
    if (vazia || partida.ganhador != null) return apagar();
    final texto = jsonEncode({
      'v': 1,
      'ajustes': a.toJson(),
      'partida': partida.toJson(),
    });
    return _gravar((p) => p.setString(_kSalva, texto));
  }

  static Future<void> apagar() => _gravar((p) => p.remove(_kSalva));

  static Future<AjustesTrilha> ajustes() => _ler(
    (p) => AjustesTrilha.fromJson(
      jsonDecode(p.getString(_kAjustes) ?? '{}') as Map<String, dynamic>,
    ),
    const AjustesTrilha(),
  );

  static Future<void> salvarAjustes(AjustesTrilha a) =>
      _gravar((p) => p.setString(_kAjustes, jsonEncode(a.toJson())));

  /// Marcar no tabuleiro onde o rival fecharia uma trilha (ligado de fábrica).
  static Future<bool> avisaPerigo() =>
      _ler((p) => p.getBool(_kPerigo) ?? true, true);

  static Future<void> salvarAvisaPerigo(bool v) =>
      _gravar((p) => p.setBool(_kPerigo, v));

  static Future<Set<String>> licoesFeitas() =>
      _ler((p) => (p.getStringList(_kLicoes) ?? const []).toSet(), {});

  static Future<void> marcarLicao(String id) => _gravar(
    (p) =>
        p.setStringList(_kLicoes, {...?p.getStringList(_kLicoes), id}.toList()),
  );

  /// Já terminou o Tutorial ou uma rodada: não precisa do convite.
  static Future<bool> conhece() =>
      _ler((p) => p.getBool(_kConhece) ?? false, false);

  static Future<void> marcarConhece() =>
      _gravar((p) => p.setBool(_kConhece, true));
}

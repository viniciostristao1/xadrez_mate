import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Partida de Go em andamento (uma só) e últimas escolhas do jogo livre,
/// em `shared_preferences`. Toda falha é engolida: sem isso o jogo funciona
/// igual, só não retoma.
///
/// A partida salva guarda só os lances (`[x, y]` ou `null` = passe): o motor
/// refaz o tabuleiro jogando-os de novo.
class GoPartidaService {
  static const _kSalva = 'go_partida_salva';
  static const _kNivel = 'go_ultimo_nivel';
  static const _kTamanho = 'go_ultimo_tamanho';
  static const _kCor = 'go_ultima_cor'; // 'preto' | 'branco'

  static Future<Map<String, dynamic>?> carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString(_kSalva);
      if (s == null) return null;
      final m = jsonDecode(s);
      return m is Map<String, dynamic> ? m : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> salvar(Map<String, dynamic> partida) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSalva, jsonEncode(partida));
    } catch (_) {}
  }

  static Future<void> apagar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kSalva);
    } catch (_) {}
  }

  /// Último nível (1–3), tabuleiro (9/13/19) e cor usados no jogo livre.
  static Future<({int nivel, int tamanho, String cor})> escolhas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final t = prefs.getInt(_kTamanho);
      return (
        nivel: (prefs.getInt(_kNivel) ?? 1).clamp(1, 3),
        tamanho: const [9, 13, 19].contains(t) ? t! : 9,
        cor: prefs.getString(_kCor) == 'branco' ? 'branco' : 'preto',
      );
    } catch (_) {
      return (nivel: 1, tamanho: 9, cor: 'preto');
    }
  }

  static Future<void> salvarEscolhas({int? nivel, int? tamanho, String? cor}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (nivel != null) await prefs.setInt(_kNivel, nivel);
      if (tamanho != null) await prefs.setInt(_kTamanho, tamanho);
      if (cor != null) await prefs.setString(_kCor, cor);
    } catch (_) {}
  }
}

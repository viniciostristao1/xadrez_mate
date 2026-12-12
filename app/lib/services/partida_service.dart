import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Partida em andamento (uma só) e últimas escolhas do modo Jogar, guardadas
/// em `shared_preferences`. Toda falha de leitura/escrita é engolida: sem
/// isso o jogo continua funcionando, só sem retomar.
class PartidaService {
  static const _kSalva = 'jogo_partida_salva';
  static const _kNivel = 'jogo_ultimo_nivel';
  static const _kCor = 'jogo_ultima_cor'; // 'white' | 'black'

  /// Partida salva (mapa JSON montado pela tela do jogo) ou null.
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

  /// Último nível (1–5) e cor ('white'/'black') usados contra o rival.
  static Future<({int nivel, String cor})> ultimasEscolhas() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        nivel: (prefs.getInt(_kNivel) ?? 3).clamp(1, 5),
        cor: prefs.getString(_kCor) == 'black' ? 'black' : 'white',
      );
    } catch (_) {
      return (nivel: 3, cor: 'white');
    }
  }

  static Future<void> salvarEscolhas({int? nivel, String? cor}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (nivel != null) await prefs.setInt(_kNivel, nivel);
      if (cor != null) await prefs.setString(_kCor, cor);
    } catch (_) {}
  }
}

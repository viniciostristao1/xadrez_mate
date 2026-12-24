import 'package:flutter/material.dart';

import 'board_style.dart';

/// Uma paleta completa do app (imutável). É trocável em runtime pelo
/// `ThemeService`; os widgets continuam lendo as cores por `AppColors.x`.
@immutable
class AppPalette {
  final String id;
  final String nome;

  // Fundos
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;

  // Texto
  final Color text;
  final Color dim;
  final Color faint;

  // Destaque
  final Color accent;
  final Color ok;
  final Color danger;

  // Tabuleiro
  final Color lightSquare;
  final Color darkSquare;
  final Color select;
  final Color hint;
  final Color lastMove;
  final Color check;

  final Brightness brilho;

  /// Letra e ícone em cima do [accent].
  final Color onAccent;

  /// Botão redondo só com ícone. Nulos = [surface], [text] e [accent].
  final Color? botao, onBotao, botaoDestaque;

  /// Sombra dos cartões (nula = sem sombra).
  final Color? sombra;

  /// Letra dos títulos (nula = a do aparelho).
  final String? fonteTitulo;

  const AppPalette({
    required this.id,
    required this.nome,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.text,
    required this.dim,
    required this.faint,
    required this.accent,
    required this.ok,
    required this.danger,
    required this.lightSquare,
    required this.darkSquare,
    required this.select,
    required this.hint,
    required this.lastMove,
    required this.check,
    this.brilho = Brightness.dark,
    this.onAccent = Colors.black,
    this.botao,
    this.onBotao,
    this.botaoDestaque,
    this.sombra,
    this.fonteTitulo,
  });

  /// O padrão: preto com amarelo.
  static const escuroPremium = AppPalette(
    id: 'escuroPremium',
    nome: 'Escuro Premium',
    background: Color(0xFF0A0A0A),
    surface: Color(0xFF121212),
    surfaceAlt: Color(0xFF1E1E1E),
    border: Color(0xFF2E2E2E),
    text: Color(0xFFEAEAEA),
    dim: Color(0xFF9A9A9A),
    faint: Color(0xFF6B6B6B),
    accent: Color(0xFFFFC857),
    ok: Color(0xFF4CAF7D),
    danger: Color(0xFFE05A4E),
    lightSquare: Color(0xFFEAEAEA),
    darkSquare: Color(0xFF4A4A4A),
    select: Color(0xFF3D8BFF),
    hint: Color(0x99FFFFFF),
    lastMove: Color(0x33FFC857),
    check: Color(0xFFE05A4E),
  );

  /// O mesmo Colheita dos outros apps do dono: creme, cartões brancos e um só
  /// laranja, mais fechado que o da marca porque aqui ele também é letra.
  static const colheita = AppPalette(
    id: 'colheita',
    nome: 'Colheita',
    background: Color(0xFFFFF8F1),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFFFFFFF),
    border: Color(0xFFE3D6C5),
    text: Color(0xFF1D1E1C),
    dim: Color(0xFF615F5C),
    faint: Color(0xFFA39A8F),
    accent: Color(0xFFCC4A00),
    ok: Color(0xFF287042),
    danger: Color(0xFFB3352B),
    lightSquare: Color(0xFFF6E4CC),
    darkSquare: Color(0xFFC08457),
    select: Color(0xFF3D8BFF),
    hint: Color(0x66000000),
    lastMove: Color(0x40FA5D00),
    check: Color(0xFFC0392B),
    brilho: Brightness.light,
    onAccent: Colors.white,
    botao: Color(0xFF1D1E1C),
    onBotao: Color(0xFFFFF8F1),
    botaoDestaque: Color(0xFFFFA469),
    sombra: Color(0x24C08A30),
    fonteTitulo: 'Fraunces',
  );

  /// O Noite do Nestwallet, do Orçamentos e do Teclya: marrom quase preto com
  /// botão laranja.
  static const noite = AppPalette(
    id: 'noite',
    nome: 'Noite',
    background: Color(0xFF171412),
    surface: Color(0xFF211C18),
    surfaceAlt: Color(0xFF2A241F),
    border: Color(0xFF453C34),
    text: Color(0xFFFFF3E6),
    dim: Color(0xFFB9AB9C),
    faint: Color(0xFF85786B),
    accent: Color(0xFFFF7A2E),
    ok: Color(0xFF7CC47F),
    danger: Color(0xFFFF8A80),
    lightSquare: Color(0xFFEBD9BF),
    darkSquare: Color(0xFF9A6B47),
    select: Color(0xFF3D8BFF),
    hint: Color(0x99FFFFFF),
    lastMove: Color(0x40FF7A2E),
    check: Color(0xFFE05A4E),
    onAccent: Color(0xFF1D1310),
    fonteTitulo: 'Fraunces',
  );

  /// Só estes três, por escolha do dono (24/12/2026). A ordem é a do seletor.
  static const all = <AppPalette>[escuroPremium, colheita, noite];

  /// Quem usava um tema que saiu cai no mais parecido; sem parecido, no padrão.
  static const _trocados = {
    'terracota': 'colheita',
    'terracotaBloco': 'colheita',
    'minimalOutline': 'noite',
  };

  static AppPalette byId(String? id) =>
      all.firstWhere((p) => p.id == (_trocados[id] ?? id),
          orElse: () => escuroPremium);
}

/// Fachada de cores do app. Os widgets usam sempre `AppColors.x`; a paleta
/// ativa é trocada em runtime por `AppColors.apply` (chamado pelo
/// `ThemeService`) seguido de um rebuild da raiz.
abstract final class AppColors {
  static AppPalette _active = AppPalette.escuroPremium;
  static BoardStyle _board = BoardStyle.doTema;

  static AppPalette get active => _active;
  static void apply(AppPalette palette) => _active = palette;

  static BoardStyle get board => _board;
  static void applyBoard(BoardStyle style) => _board = style;

  // Fundos
  static Color get background => _active.background;
  static Color get surface => _active.surface;
  static Color get surfaceAlt => _active.surfaceAlt;
  static Color get border => _active.border;

  // Texto
  static Color get text => _active.text;
  static Color get dim => _active.dim;
  static Color get faint => _active.faint;

  // Destaque
  static Color get accent => _active.accent;
  static Color get onAccent => _active.onAccent;
  static Color get ok => _active.ok;
  static Color get danger => _active.danger;

  // Botão redondo só com ícone (`BotaoRedondo`)
  static Color get botao => _active.botao ?? surface;
  static Color get onBotao => _active.onBotao ?? text;
  static Color get botaoDestaque => _active.botaoDestaque ?? accent;

  static Brightness get brilho => _active.brilho;
  static String? get fonteTitulo => _active.fonteTitulo;

  /// A letra de título só existe em 600; pedir mais grosso a deforma.
  static FontWeight get pesoTitulo =>
      fonteTitulo == null ? FontWeight.w900 : FontWeight.w600;

  /// Sombra dos cartões: vazia nos temas escuros.
  static List<BoxShadow> get sombraCartao => [
        if (_active.sombra != null)
          BoxShadow(
              color: _active.sombra!,
              blurRadius: 14,
              offset: const Offset(0, 4)),
      ];

  // Tabuleiro (o estilo de tabuleiro pode sobrepor a paleta ativa)
  static Color get lightSquare => _board.lightSquare ?? _active.lightSquare;
  static Color get darkSquare => _board.darkSquare ?? _active.darkSquare;
  static Color get select => _board.select ?? _active.select;
  static Color get hint => _active.hint; // pontinhos de casas disponíveis
  static Color get lastMove => _active.lastMove;
  static Color get check => _active.check;

  // Go (fixas: a madeira e as pedras não seguem a paleta do xadrez)
  static const Color goMadeira = Color(0xFFD8A866);
  static const Color goPedraPreta = Color(0xFF141414);
  static const Color goPedraBranca = Color(0xFFF4F1EA);
  static const Color goPontinho = Color(0x99FFFFFF); // jogadas permitidas

  // Trilha (fixas: as cores do tabuleiro da série)
  static const Color trilhaClaro = Color(0xFF16ABA4);
  static const Color trilhaEscuro = Color(0xFF0B7C82);
  static const Color trilhaLinha = Color(0xFFBDEFE9);
  static const Color trilhaMadeira = Color(0xFFBFA481);
  static const Color trilhaPreta = Color(0xFF2B2B2E);
  static const Color trilhaBranca = Color(0xFFFCF9F0);
  static const Color trilhaOuro = Color(0xFFFFD54F);
  static const Color trilhaPerigo = Color(0xFFE5383B);
}

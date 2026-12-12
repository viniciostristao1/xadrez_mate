import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/ai.dart';
import '../engine/chess.dart';
import '../services/i18n.dart';
import '../services/partida_service.dart';
import '../theme/app_colors.dart';
import '../widgets/opcoes_2p.dart';
import '../widgets/perguntas_animadas.dart';
import 'jogo_screen.dart';

/// Página JOGAR.
///
/// Passo 0 (início): **Retomar partida** (se há uma em andamento) e **Nova
/// partida** (começa na hora com o último nível e a última cor), mais os
/// botões de **Nível** e **Jogar de** (mostram o valor atual; tocar abre a
/// lista para trocar) e **Dois jogadores**.
/// Passo 1 (só dois jogadores): opções da partida + Começar partida.
///
/// O botão voltar (seta ou gesto) sai da tela no passo 0 e volta ao início
/// no passo 1.
class JogarHomeScreen extends StatefulWidget {
  final FutureOr<void> Function(int level, ChessColor userColor) onStart;

  /// Chamado no modo dois jogadores (orientação + tabuleiro grande).
  final FutureOr<void> Function(
          OrientacaoPecas orientacao, bool tabuleiroGrande)?
      onStartDoisJogadores;

  /// Retoma a partida salva (mapa de `PartidaService`).
  final FutureOr<void> Function(Map<String, dynamic> partida)? onRetomar;

  const JogarHomeScreen({
    super.key,
    required this.onStart,
    this.onStartDoisJogadores,
    this.onRetomar,
  });

  @override
  State<JogarHomeScreen> createState() => _JogarHomeScreenState();
}

class _JogarHomeScreenState extends State<JogarHomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<JogarHomeScreen> {
  int _nivel = 3;
  ChessColor _cor = ChessColor.white;
  Map<String, dynamic>? _salva;

  OrientacaoPecas _orientacao = OrientacaoPecas.comoEsta;
  bool _tabuleiroGrande = false;

  static const _kOrientacaoKey = kJogo2pOrientacaoKey;
  static const _kTabuleiroKey = kJogo2pTabuleiroKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final o = prefs.getString(_kOrientacaoKey);
    final g = prefs.getBool(_kTabuleiroKey);
    final esc = await PartidaService.ultimasEscolhas();
    final salva = await PartidaService.carregar();
    if (!mounted) return;
    setState(() {
      _orientacao = o == OrientacaoPecas.viradas.name
          ? OrientacaoPecas.viradas
          : OrientacaoPecas.comoEsta;
      _tabuleiroGrande = g ?? false;
      _nivel = esc.nivel;
      _cor = esc.cor == 'black' ? ChessColor.black : ChessColor.white;
      _salva = salva;
    });
  }

  Future<void> _recarregarSalva() async {
    final salva = await PartidaService.carregar();
    if (!mounted) return;
    setState(() => _salva = salva);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOrientacaoKey, _orientacao.name);
    await prefs.setBool(_kTabuleiroKey, _tabuleiroGrande);
  }

  Future<void> _iniciarRival() async {
    await PartidaService.apagar();
    await widget.onStart(_nivel, _cor);
    // Ao voltar da partida, o início mostra a partida em andamento (se houver).
    await _recarregarSalva();
    irPara(0);
  }

  Future<void> _retomar() async {
    final salva = _salva;
    if (salva != null) await widget.onRetomar?.call(salva);
    await _recarregarSalva();
    irPara(0);
  }

  Future<void> _novaPartida() async {
    if (_salva != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(S.descartarTitulo,
              style: TextStyle(color: AppColors.text, fontSize: 18)),
          content: Text(S.descartarTexto,
              style: TextStyle(color: AppColors.dim)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(S.cancelar)),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(S.novaPartida)),
          ],
        ),
      );
      if (ok != true) return;
    }
    escolher(_salva != null ? 1 : 0, _iniciarRival);
  }

  Future<void> _escolherNivel() async {
    final n = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(S.perguntaNivel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              for (var i = 0; i < MiniEngine.niveisDoRival; i++) ...[
                OpcaoNivel(
                  icone: _iconeNivel(i + 1),
                  emoji: i == 0 ? '🐵' : null,
                  titulo: S.nivelRival(i + 1),
                  subtitulo: S.rivalSub(i + 1),
                  cor: _corNivel(i + 1),
                  pulsando: _nivel == i + 1,
                  esmaecida: false,
                  onTap: () => Navigator.pop(ctx, i + 1),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
    if (n == null || !mounted) return;
    setState(() => _nivel = n);
    PartidaService.salvarEscolhas(nivel: n);
  }

  Future<void> _escolherCor() async {
    final c = await showModalBottomSheet<ChessColor>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(S.perguntaCor,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              _OpcaoCor(
                titulo: S.brancas,
                cor: Colors.white,
                pulsando: _cor == ChessColor.white,
                esmaecida: false,
                onTap: () => Navigator.pop(ctx, ChessColor.white),
              ),
              const SizedBox(height: 8),
              _OpcaoCor(
                titulo: S.pretas,
                cor: Colors.black,
                pulsando: _cor == ChessColor.black,
                esmaecida: false,
                onTap: () => Navigator.pop(ctx, ChessColor.black),
              ),
            ],
          ),
        ),
      ),
    );
    if (c == null || !mounted) return;
    setState(() => _cor = c);
    PartidaService.salvarEscolhas(
        cor: c == ChessColor.black ? 'black' : 'white');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: passo == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) voltarPasso();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.jogar),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: voltarPasso,
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (passo > 0) ...[
                  ProgressoPerguntas(passo: passo - 1, total: 1),
                  const SizedBox(height: 10),
                  FichasResumo(fichas: [S.doisJogadores]),
                ],
                TrocaDePergunta(
                  chave: passo,
                  child: _perguntaAtual(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Ícone do nível do rival (o Monkey usa o emoji 🐵, por isso o ícone dele
  /// é só reserva).
  static IconData _iconeNivel(int nivel) => switch (nivel) {
        1 => Icons.pets,
        2 => Icons.sentiment_satisfied_alt,
        3 => Icons.school_outlined,
        4 => Icons.balance,
        _ => Icons.local_fire_department_outlined,
      };

  /// Cor do nível: verde → amarelo → vermelho (mistura das cores do tema).
  static Color _corNivel(int nivel) => switch (nivel) {
        1 => AppColors.ok,
        2 => Color.lerp(AppColors.ok, AppColors.accent, 0.5)!,
        3 => AppColors.accent,
        4 => Color.lerp(AppColors.accent, AppColors.danger, 0.5)!,
        _ => AppColors.danger,
      };

  String _resumoSalva(Map<String, dynamic> m) {
    final lances = (m['sans'] as List?)?.length ?? 0;
    final seg = (m['elapsed'] as num?)?.toInt() ?? 0;
    final tempo =
        '${(seg ~/ 60).toString().padLeft(2, '0')}:${(seg % 60).toString().padLeft(2, '0')}';
    final quem = m['modo'] == ModoJogo.doisJogadores.name
        ? S.doisJogadores
        : '${S.nivelRival((m['level'] as num?)?.toInt() ?? 1)} · '
            '${m['cor'] == 'black' ? S.pretas : S.brancas}';
    return '$quem · ${S.nLances(lances)} · $tempo';
  }

  Widget _perguntaAtual() {
    if (passo == 0) {
      final b = _salva != null ? 1 : 0; // deslocamento dos índices de pulso
      return PerguntaAnimada(
        icone: Icons.sports_esports_outlined,
        titulo: S.perguntaHub,
        filhos: [
          if (_salva != null)
            OpcaoGrande(
              icone: Icons.play_circle_outline,
              titulo: S.retomarPartida,
              subtitulo: _resumoSalva(_salva!),
              cor: AppColors.ok,
              pulsando: escolhido == 0,
              esmaecida: escolhido != null && escolhido != 0,
              onTap: () => escolher(0, _retomar),
            ),
          OpcaoGrande(
            icone: Icons.smart_toy_outlined,
            titulo: S.novaPartida,
            subtitulo: '${S.contraRival} · ${S.nivelRival(_nivel)} · '
                '${_cor == ChessColor.black ? S.pretas : S.brancas}',
            cor: AppColors.accent,
            pulsando: escolhido == b,
            esmaecida: escolhido != null && escolhido != b,
            onTap: _novaPartida,
          ),
          Row(
            children: [
              Expanded(
                child: _BotaoAjuste(
                  rotulo: S.nivelLabel,
                  valor: S.nivelRival(_nivel),
                  cor: _corNivel(_nivel),
                  onTap: _escolherNivel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _BotaoAjuste(
                  rotulo: S.corLabel,
                  valor: _cor == ChessColor.black ? S.pretas : S.brancas,
                  cor: AppColors.accent,
                  onTap: _escolherCor,
                ),
              ),
            ],
          ),
          OpcaoGrande(
            icone: Icons.group_outlined,
            titulo: S.doisJogadores,
            subtitulo: S.doisJogadoresSub,
            cor: AppColors.accent,
            pulsando: escolhido == b + 1,
            esmaecida: escolhido != null && escolhido != b + 1,
            onTap: () => escolher(b + 1, () => irPara(1)),
          ),
        ],
      );
    }
    return PerguntaAnimada(
      icone: Icons.tune,
      titulo: S.perguntaPartida2p,
      filhos: [
        OpcoesDoisJogadores(
          orientacao: _orientacao,
          tabuleiroGrande: _tabuleiroGrande,
          onOrientacao: (o) {
            setState(() => _orientacao = o);
            _save();
          },
          onTabuleiro: (g) {
            setState(() => _tabuleiroGrande = g);
            _save();
          },
        ),
        FilledButton.icon(
          onPressed: () async {
            await PartidaService.apagar();
            await widget.onStartDoisJogadores?.call(
              _orientacao,
              _tabuleiroGrande,
            );
            await _recarregarSalva();
            irPara(0);
          },
          icon: const Icon(Icons.play_arrow),
          label: Text(S.comecarPartida),
        ),
      ],
    );
  }
}

/// Botão de ajuste: mostra o valor atual (ex.: "Nível  Amador ▾"); tocar abre
/// a lista para trocar.
class _BotaoAjuste extends StatelessWidget {
  final String rotulo;
  final String valor;
  final Color cor;
  final VoidCallback onTap;

  const _BotaoAjuste({
    required this.rotulo,
    required this.valor,
    required this.cor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rotulo,
                        style: TextStyle(color: AppColors.dim, fontSize: 11.5)),
                    const SizedBox(height: 2),
                    Text(valor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: cor,
                            fontWeight: FontWeight.w900,
                            fontSize: 16)),
                  ],
                ),
              ),
              Icon(Icons.expand_more, color: AppColors.dim),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cartão de cor (bola branca/preta grande + nome); escolher inicia a partida.
class _OpcaoCor extends StatelessWidget {
  final String titulo;
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback onTap;

  const _OpcaoCor({
    required this.titulo,
    required this.cor,
    required this.pulsando,
    required this.esmaecida,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return CartaoOpcao(
      cor: AppColors.accent,
      pulsando: pulsando,
      esmaecida: esmaecida,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      child: Row(
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            scale: pulsando ? 1.2 : 1,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: cor == Colors.white
                      ? const Color(0xFF9AA3AE)
                      : Colors.white70,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              titulo,
              style: TextStyle(
                color: pulsando ? AppColors.accent : AppColors.text,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),
          Icon(Icons.play_arrow_rounded, color: AppColors.faint, size: 28),
        ],
      ),
    );
  }
}

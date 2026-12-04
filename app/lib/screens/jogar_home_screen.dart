import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/ai.dart';
import '../engine/chess.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/opcoes_2p.dart';
import '../widgets/perguntas_animadas.dart';
import 'jogo_screen.dart';

/// Página JOGAR em formato de **perguntas, uma por vez**, com animação:
///
///   1. Com quem jogar? → Contra o rival | Dois jogadores
///   2. (rival) Qual o nível? → Monkey | Amador | Iniciante | Intermediário | Mestre
///      (dois jogadores) Como será a partida? → opções + Começar partida
///   3. (rival) Com qual cor? → Brancas | Pretas — **escolher a cor inicia**.
///
/// Cada resposta faz um "pulso" na opção escolhida (as outras esmaecem) e só
/// então a próxima pergunta entra; as opções de cada pergunta aparecem uma a
/// uma (escalonadas). O botão voltar (seta ou gesto) volta uma pergunta.
class JogarHomeScreen extends StatefulWidget {
  final void Function(int level, ChessColor userColor) onStart;

  /// Chamado no modo dois jogadores (orientação + tabuleiro grande).
  final void Function(OrientacaoPecas orientacao, bool tabuleiroGrande)?
      onStartDoisJogadores;

  const JogarHomeScreen({
    super.key,
    required this.onStart,
    this.onStartDoisJogadores,
  });

  @override
  State<JogarHomeScreen> createState() => _JogarHomeScreenState();
}

class _JogarHomeScreenState extends State<JogarHomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<JogarHomeScreen> {
  ModoJogo _modo = ModoJogo.contraRival;
  int _nivel = 1;

  OrientacaoPecas _orientacao = OrientacaoPecas.comoEsta;
  bool _tabuleiroGrande = false;

  static const _kOrientacaoKey = kJogo2pOrientacaoKey;
  static const _kTabuleiroKey = kJogo2pTabuleiroKey;

  /// Quantas perguntas o caminho atual tem (rival = 3, dois jogadores = 2).
  int get _total => _modo == ModoJogo.contraRival ? 3 : 2;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final o = prefs.getString(_kOrientacaoKey);
    final g = prefs.getBool(_kTabuleiroKey);
    if (!mounted) return;
    setState(() {
      _orientacao = o == OrientacaoPecas.viradas.name
          ? OrientacaoPecas.viradas
          : OrientacaoPecas.comoEsta;
      _tabuleiroGrande = g ?? false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kOrientacaoKey, _orientacao.name);
    await prefs.setBool(_kTabuleiroKey, _tabuleiroGrande);
  }

  void _comecarRival(ChessColor cor) {
    widget.onStart(_nivel, cor);
    // Ao voltar da partida, recomeça as perguntas do zero.
    irPara(0);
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
                ProgressoPerguntas(passo: passo, total: _total),
                const SizedBox(height: 10),
                FichasResumo(fichas: _fichas()),
                TrocaDePergunta(
                  chave: '$passo-${_modo.name}',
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

  /// Respostas já dadas, em fichas no topo (ex.: "Contra o rival", "Amador").
  List<String> _fichas() => [
        if (passo >= 1)
          _modo == ModoJogo.contraRival ? S.contraRival : S.doisJogadores,
        if (passo >= 2 && _modo == ModoJogo.contraRival)
          S.nivelRival(_nivel),
      ];

  Widget _perguntaAtual() {
    if (passo == 0) {
      return PerguntaAnimada(
        icone: Icons.sports_esports_outlined,
        titulo: S.perguntaComQuem,
        filhos: [
          OpcaoGrande(
            icone: Icons.smart_toy_outlined,
            titulo: S.contraRival,
            cor: AppColors.accent,
            pulsando: escolhido == 0,
            esmaecida: escolhido != null && escolhido != 0,
            onTap: () => escolher(0, () {
              _modo = ModoJogo.contraRival;
              irPara(1);
            }),
          ),
          OpcaoGrande(
            icone: Icons.group_outlined,
            titulo: S.doisJogadores,
            subtitulo: S.doisJogadoresSub,
            cor: AppColors.accent,
            pulsando: escolhido == 1,
            esmaecida: escolhido != null && escolhido != 1,
            onTap: () => escolher(1, () {
              _modo = ModoJogo.doisJogadores;
              irPara(1);
            }),
          ),
        ],
      );
    }
    if (_modo == ModoJogo.doisJogadores) {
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
            onPressed: () => widget.onStartDoisJogadores?.call(
              _orientacao,
              _tabuleiroGrande,
            ),
            icon: const Icon(Icons.play_arrow),
            label: Text(S.comecarPartida),
          ),
        ],
      );
    }
    if (passo == 1) {
      // 5 níveis do rival: 1 Monkey (nunca captura) … 5 Mestre.
      return PerguntaAnimada(
        icone: Icons.bolt,
        titulo: S.perguntaNivel,
        filhos: [
          for (var i = 0; i < MiniEngine.niveisDoRival; i++)
            OpcaoNivel(
              icone: _iconeNivel(i + 1),
              emoji: i == 0 ? '🐵' : null,
              titulo: S.nivelRival(i + 1),
              subtitulo: S.rivalSub(i + 1),
              cor: _corNivel(i + 1),
              pulsando: escolhido == i,
              esmaecida: escolhido != null && escolhido != i,
              onTap: () => escolher(i, () {
                _nivel = i + 1;
                irPara(2);
              }),
            ),
        ],
      );
    }
    return PerguntaAnimada(
      icone: Icons.contrast,
      titulo: S.perguntaCor,
      filhos: [
        _OpcaoCor(
          titulo: S.brancas,
          cor: Colors.white,
          pulsando: escolhido == 0,
          esmaecida: escolhido != null && escolhido != 0,
          onTap: () =>
              escolher(0, () => _comecarRival(ChessColor.white)),
        ),
        _OpcaoCor(
          titulo: S.pretas,
          cor: Colors.black,
          pulsando: escolhido == 1,
          esmaecida: escolhido != null && escolhido != 1,
          onTap: () =>
              escolher(1, () => _comecarRival(ChessColor.black)),
        ),
      ],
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

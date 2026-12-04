import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/chess.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/opcoes_2p.dart';
import 'jogo_screen.dart';

/// Página JOGAR em formato de **perguntas, uma por vez**, com animação:
///
///   1. Com quem jogar? → Contra o rival | Dois jogadores
///   2. (rival) Qual o nível? → Fácil | Médio | Difícil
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
    with SingleTickerProviderStateMixin {
  /// Pergunta atual (0 = com quem, 1 = nível/opções 2P, 2 = cor).
  int _passo = 0;
  ModoJogo _modo = ModoJogo.contraRival;
  int _nivel = 1;

  /// Índice da opção que acabou de ser tocada (a que "pulsa"); null = nenhuma.
  int? _escolhido;
  VoidCallback? _depoisDoPulso;

  /// Dura o pulso da escolha; ao terminar, avança para a próxima pergunta.
  late final AnimationController _pulso;

  OrientacaoPecas _orientacao = OrientacaoPecas.comoEsta;
  bool _tabuleiroGrande = false;

  static const _kOrientacaoKey = kJogo2pOrientacaoKey;
  static const _kTabuleiroKey = kJogo2pTabuleiroKey;

  /// Quantas perguntas o caminho atual tem (rival = 3, dois jogadores = 2).
  int get _total => _modo == ModoJogo.contraRival ? 3 : 2;

  @override
  void initState() {
    super.initState();
    _pulso = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          final f = _depoisDoPulso;
          _depoisDoPulso = null;
          f?.call();
        }
      });
    _load();
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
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

  /// Marca a opção [indice] (pulso + esmaecer as outras) e, ao fim do pulso,
  /// executa [depois]. Toques extras durante o pulso são ignorados.
  void _escolher(int indice, VoidCallback depois) {
    if (_escolhido != null) return;
    setState(() => _escolhido = indice);
    _depoisDoPulso = depois;
    _pulso.forward(from: 0);
  }

  void _irPara(int passo) {
    if (!mounted) return;
    setState(() {
      _passo = passo;
      _escolhido = null;
    });
  }

  void _voltar() {
    if (_passo == 0) {
      Navigator.of(context).pop();
      return;
    }
    _pulso.stop();
    _depoisDoPulso = null;
    _irPara(_passo - 1);
  }

  void _comecarRival(ChessColor cor) {
    widget.onStart(_nivel, cor);
    // Ao voltar da partida, recomeça as perguntas do zero.
    _irPara(0);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _passo == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.jogar),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _voltar,
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Progresso(passo: _passo, total: _total),
                const SizedBox(height: 10),
                _Resumo(passo: _passo, modo: _modo, nivel: _nivel),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.12, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (atual, anteriores) => Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      ...anteriores,
                      ?atual,
                    ],
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('$_passo-${_modo.name}'),
                    child: _perguntaAtual(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _perguntaAtual() {
    if (_passo == 0) {
      return _Pergunta(
        icone: Icons.sports_esports_outlined,
        titulo: S.perguntaComQuem,
        filhos: [
          _OpcaoGrande(
            icone: Icons.smart_toy_outlined,
            titulo: S.contraRival,
            cor: AppColors.accent,
            pulsando: _escolhido == 0,
            esmaecida: _escolhido != null && _escolhido != 0,
            onTap: () => _escolher(0, () {
              _modo = ModoJogo.contraRival;
              _irPara(1);
            }),
          ),
          _OpcaoGrande(
            icone: Icons.group_outlined,
            titulo: S.doisJogadores,
            subtitulo: S.doisJogadoresSub,
            cor: AppColors.accent,
            pulsando: _escolhido == 1,
            esmaecida: _escolhido != null && _escolhido != 1,
            onTap: () => _escolher(1, () {
              _modo = ModoJogo.doisJogadores;
              _irPara(1);
            }),
          ),
        ],
      );
    }
    if (_modo == ModoJogo.doisJogadores) {
      return _Pergunta(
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
    if (_passo == 1) {
      return _Pergunta(
        icone: Icons.bolt,
        titulo: S.perguntaNivel,
        filhos: [
          _OpcaoNivel(
            icone: Icons.sentiment_satisfied_alt,
            titulo: S.facil,
            subtitulo: S.rivalFacil,
            cor: AppColors.ok,
            pulsando: _escolhido == 0,
            esmaecida: _escolhido != null && _escolhido != 0,
            onTap: () => _escolher(0, () {
              _nivel = 1;
              _irPara(2);
            }),
          ),
          _OpcaoNivel(
            icone: Icons.balance,
            titulo: S.medio,
            subtitulo: S.rivalMedio,
            cor: AppColors.accent,
            pulsando: _escolhido == 1,
            esmaecida: _escolhido != null && _escolhido != 1,
            onTap: () => _escolher(1, () {
              _nivel = 2;
              _irPara(2);
            }),
          ),
          _OpcaoNivel(
            icone: Icons.local_fire_department_outlined,
            titulo: S.dificil,
            subtitulo: S.rivalDificil,
            cor: AppColors.danger,
            pulsando: _escolhido == 2,
            esmaecida: _escolhido != null && _escolhido != 2,
            onTap: () => _escolher(2, () {
              _nivel = 3;
              _irPara(2);
            }),
          ),
        ],
      );
    }
    return _Pergunta(
      icone: Icons.contrast,
      titulo: S.perguntaCor,
      filhos: [
        _OpcaoCor(
          titulo: S.brancas,
          cor: Colors.white,
          pulsando: _escolhido == 0,
          esmaecida: _escolhido != null && _escolhido != 0,
          onTap: () =>
              _escolher(0, () => _comecarRival(ChessColor.white)),
        ),
        _OpcaoCor(
          titulo: S.pretas,
          cor: Colors.black,
          pulsando: _escolhido == 1,
          esmaecida: _escolhido != null && _escolhido != 1,
          onTap: () =>
              _escolher(1, () => _comecarRival(ChessColor.black)),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Cabeçalho: bolinhas de progresso e resumo das respostas já dadas
// ---------------------------------------------------------------------------

/// Bolinhas de progresso; a atual "estica" (AnimatedContainer).
class _Progresso extends StatelessWidget {
  final int passo;
  final int total;

  const _Progresso({required this.passo, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == passo ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == passo
                  ? AppColors.accent
                  : (i < passo ? AppColors.accent.withValues(alpha: 0.5) : AppColors.border),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
  }
}

/// Fichas com as respostas anteriores (ex.: "Contra o rival · Fácil").
class _Resumo extends StatelessWidget {
  final int passo;
  final ModoJogo modo;
  final int nivel;

  const _Resumo({required this.passo, required this.modo, required this.nivel});

  @override
  Widget build(BuildContext context) {
    final fichas = <String>[
      if (passo >= 1)
        modo == ModoJogo.contraRival ? S.contraRival : S.doisJogadores,
      if (passo >= 2 && modo == ModoJogo.contraRival)
        nivel == 1 ? S.facil : (nivel == 2 ? S.medio : S.dificil),
    ];
    return AnimatedSize(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: fichas.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final f in fichas)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.accent.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w800,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Uma pergunta: ícone que "salta", título e opções entrando uma a uma
// ---------------------------------------------------------------------------

class _Pergunta extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final List<Widget> filhos;

  const _Pergunta({
    required this.icone,
    required this.titulo,
    required this.filhos,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        _Aparece(
          ordem: 0,
          child: Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: 0.14),
                border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.55), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.25),
                    blurRadius: 18,
                  ),
                ],
              ),
              child: Icon(icone, color: AppColors.accent, size: 30),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _Aparece(
          ordem: 1,
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w900,
              fontSize: 22,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 18),
        for (var i = 0; i < filhos.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _Aparece(ordem: i + 2, child: filhos[i]),
        ],
      ],
    );
  }
}

/// Entrada escalonada: aparece com fade + sobe + "estala" (easeOutBack), com
/// atraso proporcional à [ordem]. Dirigida por um controller (sem Timer).
class _Aparece extends StatefulWidget {
  final int ordem;
  final Widget child;

  const _Aparece({required this.ordem, required this.child});

  @override
  State<_Aparece> createState() => _ApareceState();
}

class _ApareceState extends State<_Aparece>
    with SingleTickerProviderStateMixin {
  static const _passoMs = 110;
  static const _duracaoMs = 420;

  late final AnimationController _c;
  late final Animation<double> _fade;
  late final Animation<double> _pos;

  @override
  void initState() {
    super.initState();
    final atraso = widget.ordem * _passoMs;
    final total = atraso + _duracaoMs;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    final inicio = atraso / total;
    _fade = CurvedAnimation(
      parent: _c,
      curve: Interval(inicio, 1, curve: Curves.easeOut),
    );
    _pos = CurvedAnimation(
      parent: _c,
      curve: Interval(inicio, 1, curve: Curves.easeOutBack),
    );
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _fade.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 22 * (1 - _pos.value)),
          child: Transform.scale(
            scale: 0.92 + 0.08 * _pos.value,
            child: child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Opções (cartões com pulso ao escolher)
// ---------------------------------------------------------------------------

/// Casca comum das opções: borda/brilho animados, "pulso" quando escolhida,
/// esmaecida quando outra foi escolhida, ripple do toque dentro do cartão.
class _CartaoOpcao extends StatelessWidget {
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback onTap;
  final EdgeInsets padding;
  final Widget child;

  const _CartaoOpcao({
    required this.cor,
    required this.pulsando,
    required this.esmaecida,
    required this.onTap,
    required this.padding,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 260),
      opacity: esmaecida ? 0.3 : 1,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutBack,
        scale: pulsando ? 1.05 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: pulsando ? cor : AppColors.border,
              width: pulsando ? 2 : 1,
            ),
            boxShadow: [
              if (pulsando)
                BoxShadow(
                  color: cor.withValues(alpha: 0.45),
                  blurRadius: 22,
                  spreadRadius: 1,
                ),
            ],
          ),
          child: Material(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cartão grande da 1ª pergunta (ícone + título + legenda opcional).
class _OpcaoGrande extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? subtitulo;
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback onTap;

  const _OpcaoGrande({
    required this.icone,
    required this.titulo,
    this.subtitulo,
    required this.cor,
    required this.pulsando,
    required this.esmaecida,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _CartaoOpcao(
      cor: cor,
      pulsando: pulsando,
      esmaecida: esmaecida,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Row(
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            scale: pulsando ? 1.25 : 1,
            child: Icon(icone, color: cor, size: 36),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    color: pulsando ? cor : AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                if (subtitulo != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitulo!,
                    style: TextStyle(
                        color: AppColors.dim, fontSize: 12.5, height: 1.3),
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.faint, size: 26),
        ],
      ),
    );
  }
}

/// Cartão de nível (ícone colorido + nome + descrição do rival).
class _OpcaoNivel extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback onTap;

  const _OpcaoNivel({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.cor,
    required this.pulsando,
    required this.esmaecida,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _CartaoOpcao(
      cor: cor,
      pulsando: pulsando,
      esmaecida: esmaecida,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          AnimatedScale(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            scale: pulsando ? 1.2 : 1,
            child: Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icone, color: cor, size: 25),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    color: cor,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: TextStyle(color: AppColors.dim, fontSize: 12.5),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: AppColors.faint, size: 26),
        ],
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
    return _CartaoOpcao(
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

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// Componentes do formato "uma pergunta por vez, com animação" (Jogar, Mates…):
//  - [ProgressoPerguntas]: bolinhas de progresso;
//  - [FichasResumo]: respostas já dadas;
//  - [TrocaDePergunta]: transição entre perguntas;
//  - [PerguntaAnimada]: ícone + título + opções entrando uma a uma;
//  - [CartaoOpcao], [OpcaoGrande], [OpcaoNivel]: opções com "pulso" ao escolher.
//
// O "pulso" (escolhida cresce e brilha, as outras esmaecem) é dirigido pela
// tela dona do fluxo (um AnimationController que, ao terminar, avança o passo).

/// Bolinhas de progresso; a atual "estica" (AnimatedContainer).
class ProgressoPerguntas extends StatelessWidget {
  final int passo;
  final int total;

  const ProgressoPerguntas({super.key, required this.passo, required this.total});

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
class FichasResumo extends StatelessWidget {
  final List<String> fichas;

  const FichasResumo({super.key, required this.fichas});

  @override
  Widget build(BuildContext context) {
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

class PerguntaAnimada extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final List<Widget> filhos;

  const PerguntaAnimada({
    super.key,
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
        ApareceEscalonado(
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
        ApareceEscalonado(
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
          ApareceEscalonado(ordem: i + 2, child: filhos[i]),
        ],
      ],
    );
  }
}

/// Entrada escalonada: aparece com fade + sobe + "estala" (easeOutBack), com
/// atraso proporcional à [ordem]. Dirigida por um controller (sem Timer).
class ApareceEscalonado extends StatefulWidget {
  final int ordem;
  final Widget child;

  const ApareceEscalonado({super.key, required this.ordem, required this.child});

  @override
  State<ApareceEscalonado> createState() => _ApareceEscalonadoState();
}

class _ApareceEscalonadoState extends State<ApareceEscalonado>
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
class CartaoOpcao extends StatelessWidget {
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  /// null = opção desativada (sem toque nem ripple).
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Widget child;

  const CartaoOpcao({
    super.key,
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
      opacity: esmaecida ? 0.3 : (onTap == null ? 0.5 : 1),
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
            child: Stack(
              children: [
                InkWell(
                  onTap: onTap,
                  child: Padding(padding: padding, child: child),
                ),
                const Positioned.fill(
                    child: IgnorePointer(child: _BrilhoUmaVez())),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Faixa de brilho que atravessa o cartão uma única vez ao aparecer.
class _BrilhoUmaVez extends StatelessWidget {
  const _BrilhoUmaVez();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1500),
      curve: const Interval(0.4, 1, curve: Curves.easeInOut),
      builder: (context, t, _) {
        if (t <= 0 || t >= 1) return const SizedBox.shrink();
        return FractionalTranslation(
          translation: Offset(-1.2 + 2.4 * t, 0),
          child: FractionallySizedBox(
            widthFactor: 0.45,
            alignment: Alignment.centerLeft,
            child: Transform(
              transform: Matrix4.skewX(-0.35),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: 0.13),
                    Colors.white.withValues(alpha: 0),
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cartão grande da 1ª pergunta (ícone + título + legenda opcional).
class OpcaoGrande extends StatelessWidget {
  final IconData icone;
  final String titulo;
  final String? subtitulo;
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback onTap;

  const OpcaoGrande({
    super.key,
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
    return CartaoOpcao(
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

/// Cartão compacto (ícone ou emoji colorido + nome + legenda). Serve para
/// nível, tema, tipo… Com [onTap] nulo fica desativado (meio apagado, sem seta).
class OpcaoNivel extends StatelessWidget {
  /// Um dos dois: [icone] (Material) ou [emoji] (texto).
  final IconData? icone;
  final String? emoji;
  final String titulo;
  final String subtitulo;
  final Color cor;
  final bool pulsando;
  final bool esmaecida;
  final VoidCallback? onTap;

  const OpcaoNivel({
    super.key,
    this.icone,
    this.emoji,
    required this.titulo,
    required this.subtitulo,
    required this.cor,
    required this.pulsando,
    required this.esmaecida,
    required this.onTap,
  }) : assert(icone != null || emoji != null);

  @override
  Widget build(BuildContext context) {
    final ativa = onTap != null;
    final corTitulo = ativa ? cor : AppColors.dim;
    return CartaoOpcao(
      cor: cor,
      pulsando: pulsando,
      esmaecida: esmaecida,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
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
                color: corTitulo.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: emoji != null
                  ? Text(emoji!, style: const TextStyle(fontSize: 24))
                  : Icon(icone, color: corTitulo, size: 25),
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
                    color: corTitulo,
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
          if (ativa)
            Icon(Icons.chevron_right, color: AppColors.faint, size: 26),
        ],
      ),
    );
  }
}

/// Troca de uma pergunta para a próxima: fade + deslize. [chave] tem de mudar
/// a cada pergunta nova (ex.: o número do passo).
class TrocaDePergunta extends StatelessWidget {
  final Object chave;
  final Widget child;

  const TrocaDePergunta({super.key, required this.chave, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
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
      child: KeyedSubtree(key: ValueKey(chave), child: child),
    );
  }
}

/// Estado comum de uma tela em formato de perguntas: passo atual, opção que
/// "pulsa" ao ser tocada e o avanço quando o pulso termina.
///
/// Uso: `with SingleTickerProviderStateMixin, PerguntasComPulso<MinhaTela>`
/// na classe de estado. O pulso é um [AnimationController] (sem `Timer`), por
/// isso `pumpAndSettle` conclui o fluxo nos testes.
mixin PerguntasComPulso<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  /// Pergunta atual (0 = primeira).
  int passo = 0;

  /// Índice da opção que acabou de ser tocada (a que "pulsa"); null = nenhuma.
  int? escolhido;

  VoidCallback? _depoisDoPulso;
  late final AnimationController _pulso;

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
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  /// Marca a opção [indice] (pulso + esmaecer as outras) e, ao fim do pulso,
  /// executa [depois]. Toques extras durante o pulso são ignorados.
  void escolher(int indice, VoidCallback depois) {
    if (escolhido != null) return;
    setState(() => escolhido = indice);
    _depoisDoPulso = depois;
    _pulso.forward(from: 0);
  }

  /// Vai para a pergunta [novoPasso] e limpa a escolha.
  void irPara(int novoPasso) {
    if (!mounted) return;
    setState(() {
      passo = novoPasso;
      escolhido = null;
    });
  }

  /// Volta uma pergunta (cancelando um pulso em andamento); no passo 0 fecha
  /// a tela.
  void voltarPasso() {
    if (passo == 0) {
      Navigator.of(context).pop();
      return;
    }
    _pulso.stop();
    _depoisDoPulso = null;
    irPara(passo - 1);
  }
}

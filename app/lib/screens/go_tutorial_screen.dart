import 'package:flutter/material.dart';

import '../data/go_licoes.dart';
import '../engine/go.dart';
import '../theme/app_colors.dart';
import '../widgets/go_tabuleiro.dart';
import '../widgets/perguntas_animadas.dart';

/// Uma lição do tutorial de Go: passo a passo, com balões de dica.
///
/// Em cada passo o aluno ou lê ("ver") ou joga o que o balão pede. Os pontinhos
/// mostram as jogadas permitidas; tocar num ponto proibido faz o X vermelho
/// aparecer e o motivo ser explicado no balão. "Dica" faz o ponto certo pulsar.
class GoTutorialScreen extends StatefulWidget {
  final LicaoGo licao;

  /// Chamado quando o aluno chega ao fim da lição (para marcar como feita).
  final VoidCallback onConcluida;

  const GoTutorialScreen({
    super.key,
    required this.licao,
    required this.onConcluida,
  });

  @override
  State<GoTutorialScreen> createState() => _GoTutorialScreenState();
}

class _GoTutorialScreenState extends State<GoTutorialScreen> {
  late GoPartida _partida = widget.licao.novaPartida();
  int _passo = 0;

  /// O passo atual já foi cumprido (libera o botão "Próximo").
  bool _feito = false;

  /// Retorno colorido ao aluno (ok = verde, senão = vermelho).
  String? _aviso;
  bool _avisoOk = false;

  PontoGo? _dica;
  int _pedidosDica = 0;
  PontoGo? _proibido;
  int _tentativas = 0;

  /// Lances feitos pelo aluno, com o passo em que foram feitos. "Anterior"
  /// refaz o tabuleiro reproduzindo estes lances (o ko depende da ordem).
  final List<({int passo, PontoGo ponto})> _lances = [];

  List<PassoGo> get _passos => widget.licao.passos;
  bool get _terminou => _passo >= _passos.length;
  PassoGo get _atual => _passos[_passo];
  bool get _podeAvancar =>
      !_terminou && (_atual.acao == AcaoGo.ver || _feito);

  void _recomecar() {
    setState(() {
      _partida = widget.licao.novaPartida();
      _lances.clear();
      _passo = 0;
      _feito = false;
      _aviso = null;
      _dica = null;
      _proibido = null;
    });
  }

  void _proximo() {
    if (!_podeAvancar) return;
    setState(() {
      _passo++;
      _feito = false;
      _aviso = null;
      _dica = null;
      _proibido = null;
    });
    if (_terminou) widget.onConcluida();
  }

  /// Volta um passo. O tabuleiro é refeito a partir da posição inicial,
  /// reproduzindo só os lances dos passos anteriores; o passo que vamos rever
  /// começa de novo (se tinha um lance, ele precisa ser feito outra vez).
  void _voltar() {
    if (_passo == 0) return;
    final alvo = _passo - 1;
    final partida = widget.licao.novaPartida();
    _lances.removeWhere((l) => l.passo >= alvo);
    for (final l in _lances) {
      partida.jogar(l.ponto.x, l.ponto.y);
    }
    setState(() {
      _partida = partida;
      _passo = alvo;
      _feito = false;
      _aviso = null;
      _dica = null;
      _proibido = null;
    });
  }

  void _avisar(String texto, {required bool ok}) {
    setState(() {
      _aviso = texto;
      _avisoOk = ok;
    });
  }

  void _jogar(PontoGo p) {
    final lance = _partida.jogar(p.x, p.y);
    final n = lance.capturadas.length;
    final texto = n == 0
        ? 'Muito bem!'
        : n == 1
            ? 'Muito bem! Você capturou 1 pedra.'
            : 'Muito bem! Você capturou $n pedras.';
    _lances.add((passo: _passo, ponto: p));
    setState(() {
      _feito = true;
      _dica = null;
      _proibido = null;
      _aviso = texto;
      _avisoOk = true;
    });
  }

  PontoGo? _primeiroPermitido() {
    final l = _partida.jogadasPermitidas();
    return l.isEmpty ? null : l.first;
  }

  /// Ponto proibido tocado: X vermelho e motivo no balão.
  void _recusar(PontoGo p, MotivoGo motivo) {
    setState(() {
      _proibido = p;
      _tentativas++;
      _aviso = motivoGoTexto(motivo);
      _avisoOk = false;
    });
  }

  void _tocar(PontoGo p) {
    if (_terminou) return;
    final passo = _atual;
    final motivo = _partida.motivoIlegal(p.x, p.y);
    switch (passo.acao) {
      case AcaoGo.ver:
        _avisar('Toque em "Próximo" para continuar.', ok: false);
        break;
      case AcaoGo.qualquerPermitido:
        if (motivo == null) {
          _jogar(p);
        } else {
          _recusar(p, motivo);
        }
        break;
      case AcaoGo.jogar:
        if (p != passo.alvo) {
          if (motivo == null) {
            _avisar(
              'Esse ponto é permitido, mas não é o desta lição. '
              'Procure o ponto da dica.',
              ok: false,
            );
          } else {
            _recusar(p, motivo);
          }
        } else if (motivo == null) {
          _jogar(p);
        } else {
          _recusar(p, motivo);
        }
        break;
      case AcaoGo.tentarProibido:
        if (motivo == null) {
          _avisar(
            'Esse ponto é permitido. Toque no ponto indicado para ver '
            'o proibido.',
            ok: false,
          );
        } else {
          setState(() {
            _proibido = p;
            _tentativas++;
            _feito = p == passo.alvo;
            _aviso = motivoGoTexto(motivo);
            _avisoOk = _feito;
          });
        }
        break;
    }
  }

  void _pedirDica() {
    final passo = _atual;
    final PontoGo? alvo = switch (passo.acao) {
      AcaoGo.jogar || AcaoGo.tentarProibido => passo.alvo,
      AcaoGo.qualquerPermitido => _primeiroPermitido(),
      AcaoGo.ver => null,
    };
    setState(() {
      _dica = alvo;
      _pedidosDica++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final licao = widget.licao;
    final liberdadesDe = (!_terminou) ? _atual.liberdadesDe : null;
    return Scaffold(
      appBar: AppBar(title: Text(licao.titulo)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ProgressoPerguntas(passo: _passo, total: _passos.length),
              const SizedBox(height: 12),
              _terminou ? const _CartaoFim() : _balao(),
              const SizedBox(height: 14),
              GoTabuleiro(
                partida: _partida,
                onTocar: _tocar,
                mostrarPermitidos: !_terminou,
                dica: _dica,
                pedidosDica: _pedidosDica,
                proibido: _proibido,
                tentativasProibidas: _tentativas,
                liberdades: liberdadesDe == null
                    ? const []
                    : _partida.libertades(liberdadesDe.x, liberdadesDe.y),
                territorio: licao.mostrarTerritorio
                    ? _partida.pontuacao().territorio
                    : null,
              ),
              const SizedBox(height: 14),
              _botoes(),
            ],
          ),
        ),
      ),
    );
  }

  /// Tudo numa linha, na altura padrão do app. A Dica fica no lugar mesmo quando
  /// o passo é só de ler: apagada, e o toque explica.
  Widget _botoes() {
    final temDica = !_terminou && _atual.acao != AcaoGo.ver;
    Widget soIcone(String nome, IconData icone, VoidCallback? onTap) => SizedBox(
          width: 52,
          child: Tooltip(
            message: nome,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: onTap,
              child: Icon(icone),
            ),
          ),
        );
    return Row(
      children: [
        soIcone('Passo anterior', Icons.arrow_back,
            _passo > 0 ? _voltar : null),
        const SizedBox(width: 8),
        soIcone('Refazer a lição', Icons.replay, _recomecar),
        const SizedBox(width: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: temDica ? AppColors.text : AppColors.faint,
              iconColor: temDica ? AppColors.accent : AppColors.faint),
          onPressed: temDica
              ? _pedirDica
              : _terminou
                  ? null
                  : () => _avisar('Este passo é só de ler.', ok: true),
          icon: const Icon(Icons.lightbulb_outline),
          label: const Text('Dica'),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8)),
            onPressed: _terminou
                ? () => Navigator.of(context).pop()
                : _podeAvancar
                    ? _proximo
                    : null,
            child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(_terminou ? 'Voltar às lições' : 'Próximo')),
          ),
        ),
      ],
    );
  }

  /// Balão com a instrução do passo e, embaixo, o retorno do último toque.
  Widget _balao() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(anim),
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
      child: _Balao(
        key: ValueKey(_passo),
        texto: _atual.texto,
        aviso: _aviso,
        avisoOk: _avisoOk,
      ),
    );
  }
}

/// Balão de fala: caixa arredondada com uma pontinha apontando para o tabuleiro.
class _Balao extends StatelessWidget {
  final String texto;
  final String? aviso;
  final bool avisoOk;

  const _Balao({
    super.key,
    required this.texto,
    required this.aviso,
    required this.avisoOk,
  });

  @override
  Widget build(BuildContext context) {
    final corAviso = avisoOk ? AppColors.ok : AppColors.danger;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lightbulb_outline, color: AppColors.accent, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      texto,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 15,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: aviso == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: corAviso.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                avisoOk
                                    ? Icons.check_circle_outline
                                    : Icons.error_outline,
                                color: corAviso,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  aviso!,
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 14,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        CustomPaint(
          size: const Size(22, 10),
          painter: _CaudaPainter(AppColors.surfaceAlt),
        ),
      ],
    );
  }
}

/// Pontinha do balão, apontando para baixo (para o tabuleiro).
class _CaudaPainter extends CustomPainter {
  final Color cor;
  _CaudaPainter(this.cor);

  @override
  void paint(Canvas canvas, Size size) {
    final caminho = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(caminho, Paint()..color = cor);
  }

  @override
  bool shouldRepaint(covariant _CaudaPainter old) => old.cor != cor;
}

/// Cartão exibido quando a lição termina.
class _CartaoFim extends StatelessWidget {
  const _CartaoFim();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.ok.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.ok.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Icon(Icons.emoji_events_outlined, color: AppColors.ok, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Lição concluída! Refaça se quiser fixar, ou volte às lições.',
              style: TextStyle(color: AppColors.text, fontSize: 15, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

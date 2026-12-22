import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../theme/app_colors.dart';
import 'equacao_mesa.dart';
import 'equacao_rascunho.dart';

// Cartas do Equation HL e o montador de contas.

const _papel = Color(0xFFF7F4EC);
const _tinta = Color(0xFF1B1B1F);
const _vermelho = Color(0xFFB3202E);
const _coresCarta = <CorCarta, Color>{
  CorCarta.ouro: Color(0xFFC9971B),
  CorCarta.prata: Color(0xFF8C97A6),
  CorCarta.bronze: Color(0xFFA4602A),
  CorCarta.preto: Color(0xFF111114),
};

/// "1,5", "20", "0,33"…
String formatar(double? v) {
  if (v == null) return '—';
  var s = v.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  if (s == '-0') s = '0';
  return s.replaceAll('.', ',');
}

/// Símbolo do naipe, desenhado (não depende de fonte): Ouro ◆, Prata ●,
/// Bronze ▲, Preto ■.
class _Naipe extends CustomPainter {
  final CorCarta cor;
  final Color corTinta;
  _Naipe(this.cor, this.corTinta);

  @override
  void paint(Canvas c, Size t) {
    final p = Paint()..color = corTinta;
    final w = t.width, h = t.height;
    switch (cor) {
      case CorCarta.ouro:
        c.drawPath(
            Path()
              ..moveTo(w / 2, 0)
              ..lineTo(w, h / 2)
              ..lineTo(w / 2, h)
              ..lineTo(0, h / 2)
              ..close(),
            p);
      case CorCarta.prata:
        c.drawCircle(Offset(w / 2, h / 2), w / 2, p);
      case CorCarta.bronze:
        c.drawPath(
            Path()
              ..moveTo(w / 2, 0)
              ..lineTo(w, h)
              ..lineTo(0, h)
              ..close(),
            p);
      case CorCarta.preto:
        c.drawRRect(
            RRect.fromRectAndRadius(
                Offset.zero & t, Radius.circular(w * 0.12)),
            p);
    }
  }

  @override
  bool shouldRepaint(_Naipe o) => o.cor != cor || o.corTinta != corTinta;
}

/// Uma carta de baralho: valor no canto de cima, símbolo grande no
/// centro e, se couber, o valor de novo embaixo (sempre em pé, nunca de
/// ponta-cabeça). Sem [texto] mostra o verso.
class CartaEq extends StatelessWidget {
  final String? texto;
  final Color tinta;
  final CorCarta? naipe;
  final double largura;
  final bool apagada;
  final VoidCallback? onTap;

  const CartaEq({
    super.key,
    required this.texto,
    this.tinta = _tinta,
    this.naipe,
    this.largura = 44,
    this.apagada = false,
    this.onTap,
  });

  CartaEq.numero(Numero n,
      {super.key, this.largura = 44, this.apagada = false, this.onTap, int raizes = 0})
      : texto = '${'√' * raizes}${n.valor}',
        tinta = _tinta,
        naipe = n.cor;

  const CartaEq.operador(String simbolo,
      {super.key, this.largura = 44, this.apagada = false, this.onTap})
      : texto = simbolo,
        tinta = _vermelho,
        naipe = null;

  const CartaEq.verso({super.key, this.largura = 44})
      : texto = null,
        tinta = _tinta,
        naipe = null,
        apagada = false,
        onTap = null;

  Widget _canto(double fonte) {
    final cor = naipe == null ? tinta : _escura(_coresCarta[naipe]!);
    return Text(texto!,
        style: TextStyle(
            color: cor,
            fontSize: fonte,
            fontWeight: FontWeight.w900,
            height: 1));
  }

  static Color _escura(Color c) => Color.lerp(c, _tinta, 0.4)!;

  @override
  Widget build(BuildContext context) {
    final altura = largura * 1.4;
    final grande = largura >= 54;
    final fonteCanto = largura * 0.34;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: apagada ? 0.28 : 1,
        child: Container(
          width: largura,
          height: altura,
          decoration: BoxDecoration(
            color: texto == null ? const Color(0xFF2B3552) : _papel,
            borderRadius: BorderRadius.circular(largura * 0.12),
            border: Border.all(color: const Color(0xFFCDBF97), width: 1.2),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)),
            ],
          ),
          child: texto == null
              ? Center(
                  child: Icon(Icons.diamond_outlined,
                      color: const Color(0xFFCDBF97), size: largura * 0.6))
              : Stack(
                  children: [
                    Positioned(
                      left: largura * 0.07,
                      top: largura * 0.07,
                      child: _canto(fonteCanto),
                    ),
                    if (grande)
                      Positioned(
                        right: largura * 0.07,
                        bottom: largura * 0.07,
                        child: _canto(fonteCanto),
                      ),
                    Center(
                      child: naipe != null
                          ? SizedBox(
                              width: largura * 0.46,
                              height: largura * 0.46,
                              child: CustomPaint(
                                  painter: _Naipe(
                                      naipe!, _coresCarta[naipe]!)),
                            )
                          : Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: largura * 0.1),
                              child: FittedBox(
                                child: Text(texto!,
                                    style: TextStyle(
                                        color: tinta,
                                        fontSize: largura * 0.62,
                                        fontWeight: FontWeight.w900,
                                        height: 1.1)),
                              ),
                            ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Tamanhos das cartas na mesa.
const larguraNumero = 56.0;
const larguraOperador = 44.0;

/// Cartas de um jogador: números e operadores numa linha só; se faltar
/// largura, tudo encolhe junto.
class CartasNaMesa extends StatelessWidget {
  final List<Widget> numeros, operadores;
  const CartasNaMesa(
      {super.key, required this.numeros, required this.operadores});

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final c in numeros)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2), child: c),
            if (numeros.isNotEmpty && operadores.isNotEmpty)
              const SizedBox(width: 10),
            for (final c in operadores)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2), child: c),
          ],
        ),
      );
}

/// Uma conta (inteira ou pela metade) escrita com cartas, numa linha só.
class ContaEmCartas extends StatelessWidget {
  final List<Termo> termos;
  final List<Op> ops;

  /// √ já tocadas, à espera do número.
  final int raizesArmadas;
  final double largura, larguraOp;

  /// Número com moldura dourada (Tutorial).
  final Numero? destaque;

  const ContaEmCartas(
      {super.key,
      required this.termos,
      required this.ops,
      this.raizesArmadas = 0,
      this.largura = 46,
      this.larguraOp = 46,
      this.destaque});

  ContaEmCartas.de(Conta c,
      {super.key, this.largura = 46, this.larguraOp = 34, this.destaque})
      : termos = c.termos,
        ops = c.ops,
        raizesArmadas = 0;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < termos.length; i++) ...[
              () {
                final carta = CartaEq.numero(termos[i].numero,
                    raizes: termos[i].raizes, largura: largura);
                return termos[i].numero.forca == destaque?.forca
                    ? Brilho(child: carta)
                    : carta;
              }(),
              const SizedBox(width: 3),
              if (i < ops.length) ...[
                CartaEq.operador(ops[i].simbolo, largura: larguraOp),
                const SizedBox(width: 3),
              ],
            ],
            if (raizesArmadas > 0)
              CartaEq.operador('√' * raizesArmadas, largura: larguraOp),
          ],
        ),
      );
}

/// Monta a conta tocando nas cartas. Avisa [onMudou] com a conta completa
/// (todas as cartas usadas) ou null. Trocar a [mao] exige trocar a key.
/// O que está montado até agora, mesmo incompleto (para continuar depois).
typedef Montagem = ({List<Termo> termos, List<Op> ops, int raizesArmadas});

/// A conta de [m] se ela já usa todas as cartas de [mao]; senão, null.
Conta? contaDe(Montagem m, Mao mao) =>
    m.termos.length == mao.numeros.length &&
            m.raizesArmadas == 0 &&
            m.termos.fold<int>(0, (s, t) => s + t.raizes) == mao.raizes
        ? Conta([...m.termos], [...m.ops])
        : null;

class MontadorConta extends StatefulWidget {
  final Mao mao;

  /// Começa com esta montagem (conta deixada pela metade).
  final Montagem? inicial;
  final Alvo? alvoDica;
  final ValueChanged<Conta?> onMudou;

  /// Abre o rascunho; sem isto, abre a folha padrão.
  final VoidCallback? onRascunho;

  /// Alvo da versão compacta, desenhada sobre o feltro (Tutorial): mostra a
  /// régua até ele. Sem isto, a versão da partida.
  final Alvo? naMesa;

  const MontadorConta(
      {super.key,
      required this.mao,
      required this.onMudou,
      this.alvoDica,
      this.inicial,
      this.onRascunho,
      this.naMesa});

  @override
  State<MontadorConta> createState() => MontadorContaState();
}

class MontadorContaState extends State<MontadorConta> {
  final _termos = <Termo>[];
  final _ops = <Op>[];
  int _raizesArmadas = 0;

  @override
  void initState() {
    super.initState();
    final m = widget.inicial;
    if (m == null) return;
    _termos.addAll(m.termos);
    _ops.addAll(m.ops);
    _raizesArmadas = m.raizesArmadas;
  }

  Montagem get montagem => (
        termos: [..._termos],
        ops: [..._ops],
        raizesArmadas: _raizesArmadas,
      );

  bool get _querNumero => _termos.length == _ops.length;
  int get _raizesLivres =>
      widget.mao.raizes -
      _raizesArmadas -
      _termos.fold<int>(0, (s, t) => s + t.raizes);

  Conta? get conta => contaDe(montagem, widget.mao);

  void _mudar(VoidCallback f) {
    setState(f);
    widget.onMudou(conta);
  }

  void limpar() => _mudar(() {
        _termos.clear();
        _ops.clear();
        _raizesArmadas = 0;
      });

  void apagarUltima() => _mudar(() {
        if (_raizesArmadas > 0) {
          _raizesArmadas--;
        } else if (!_querNumero) {
          _termos.removeLast();
        } else if (_ops.isNotEmpty) {
          _ops.removeLast();
        }
      });

  bool get vazio => _termos.isEmpty && _ops.isEmpty && _raizesArmadas == 0;

  /// Leva para cá o que está montado em [outro] (ao trocar de aba).
  void copiarDe(MontadorContaState outro) => _mudar(() {
        _termos
          ..clear()
          ..addAll(outro._termos);
        _ops
          ..clear()
          ..addAll(outro._ops);
        _raizesArmadas = outro._raizesArmadas;
      });

  /// Preenche com a conta mais perto do alvo.
  void preencher(Alvo alvo) {
    final m = melhorConta(widget.mao, alvo);
    if (m == null) return;
    _mudar(() {
      _termos
        ..clear()
        ..addAll(m.termos);
      _ops
        ..clear()
        ..addAll(m.ops);
      _raizesArmadas = 0;
    });
  }

  double? get _parcial => _termos.isEmpty
      ? null
      : calcular([for (final t in _termos) t.valor],
          _ops.sublist(0, _termos.length - 1));

  Widget _montada() => ContaEmCartas(
        termos: _termos,
        ops: _ops,
        raizesArmadas: _raizesArmadas,
        larguraOp: widget.naMesa == null ? 46 : 36,
      );

  Widget _numeros(double largura) {
    final numeros = widget.mao.numeros;
    final usados = {for (final t in _termos) t.numero.forca};
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < numeros.length; i++)
          CartaEq.numero(
            numeros[i],
            key: ValueKey('num$i'),
            largura: largura,
            apagada: usados.contains(numeros[i].forca) || !_querNumero,
            onTap: usados.contains(numeros[i].forca) || !_querNumero
                ? null
                : () => _mudar(() {
                      _termos.add(Termo(numeros[i], _raizesArmadas));
                      _raizesArmadas = 0;
                    }),
          ),
      ],
    );
  }

  Widget _operadores(double largura) {
    final mao = widget.mao;
    // operadores podem se repetir (× × …): desconta um a um
    final sobrando = [..._ops];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < mao.ops.length; i++)
          () {
            final op = mao.ops[i];
            final usado = sobrando.remove(op);
            final livre =
                !usado && !_querNumero && _ops.length < mao.numeros.length - 1;
            return CartaEq.operador(
              op.simbolo,
              key: ValueKey('op$i'),
              largura: largura,
              apagada: !livre,
              onTap: livre ? () => _mudar(() => _ops.add(op)) : null,
            );
          }(),
        for (var i = 0; i < mao.raizes; i++)
          CartaEq.operador(
            '√',
            key: ValueKey('raiz$i'),
            largura: largura,
            apagada: i >= _raizesLivres || !_querNumero || _raizesArmadas > 0,
            onTap: i < _raizesLivres && _querNumero && _raizesArmadas == 0
                ? () => _mudar(() => _raizesArmadas++)
                : null,
          ),
      ],
    );
  }

  List<Widget> _ferramentas({Color? cor}) => [
        IconButton(
          tooltip: 'Apagar a última',
          onPressed: apagarUltima,
          icon: Icon(Icons.backspace_outlined, color: cor),
        ),
        IconButton(
          tooltip: 'Limpar',
          onPressed: limpar,
          icon: Icon(Icons.refresh, color: cor),
        ),
        if (widget.alvoDica != null)
          IconButton(
            tooltip: 'Dica: melhor conta',
            onPressed: () => preencher(widget.alvoDica!),
            icon: Icon(Icons.lightbulb_outline, color: cor ?? AppColors.accent),
          ),
        IconButton(
          tooltip: 'Rascunho: divisão e raiz',
          onPressed:
              widget.onRascunho ?? () => abrirRascunho(context, widget.mao),
          icon: Icon(Icons.edit_note, color: cor ?? AppColors.accent, size: 28),
        ),
      ];

  /// Versão do Tutorial: tudo sobre o feltro, com a régua até o alvo.
  Widget _compacta(Alvo alvo) {
    final completa = conta;
    final resultado = completa?.resultado;
    final n = alvo == Alvo.baixo ? 1 : 20;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const SizedBox(width: 4),
            Selo('Alvo: $n'),
            const Spacer(),
            for (final f in _ferramentas(cor: Colors.white))
              SizedBox(width: 44, height: 40, child: f),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: double.infinity,
          height: 78,
          padding: const EdgeInsets.all(4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF07302D),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: completa != null ? ouroMesa : Colors.white38, width: 2),
          ),
          child: _termos.isEmpty && _raizesArmadas == 0
              ? const Text('Comece por um número',
                  style: TextStyle(color: Colors.white70, fontSize: 18))
              : _montada(),
        ),
        // altura fixa: a mesa não pula quando a conta fica pronta
        SizedBox(
          height: 108,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (completa == null)
                Text(
                    _termos.isEmpty
                        ? 'Dúvida? Toque na lâmpada.'
                        : 'até aqui: ${formatar(_parcial)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700))
              else if (resultado == null)
                const Text('Não dá para dividir por zero',
                    style: TextStyle(color: Colors.white, fontSize: 18))
              else ...[
                Text('= ${formatar(resultado)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 27,
                        height: 1.15,
                        fontWeight: FontWeight.w900)),
                ReguaAlvo(alvo: n, valor: resultado),
                Text('ficou a ${formatar(distancia(completa, alvo))} do $n',
                    style: const TextStyle(
                        color: ouroMesa,
                        fontSize: 18,
                        height: 1.2,
                        fontWeight: FontWeight.w900)),
              ],
            ],
          ),
        ),
        _numeros(54),
        const SizedBox(height: 6),
        _operadores(48),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.naMesa != null) return _compacta(widget.naMesa!);
    final completa = conta;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: completa != null ? AppColors.accent : AppColors.border),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 66,
                child: _termos.isEmpty && _raizesArmadas == 0
                    ? Center(
                        child: Text('Toque nas cartas para montar a conta',
                            style: TextStyle(
                                color: AppColors.dim, fontSize: 15)))
                    : _montada(),
              ),
              const SizedBox(height: 4),
              Text(
                completa != null
                    ? '= ${formatar(completa.resultado)}'
                    : 'parcial: ${formatar(_parcial)}',
                style: TextStyle(
                  color: completa != null ? AppColors.accent : AppColors.faint,
                  fontSize: completa != null ? 24 : 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (completa != null)
                Text(
                  completa.resultado == null
                      ? 'Não dá para dividir por zero'
                      : 'falta ${formatar(distancia(completa, Alvo.baixo))} p/ o 1  ·  '
                          '${formatar(distancia(completa, Alvo.alto))} p/ o 20',
                  style: TextStyle(color: AppColors.dim, fontSize: 14),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _numeros(62),
        const SizedBox(height: 6),
        _operadores(58),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: _ferramentas(),
        ),
      ],
    );
  }
}

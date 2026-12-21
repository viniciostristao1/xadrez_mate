import 'package:flutter/material.dart';

import '../engine/equacao.dart';
import '../theme/app_colors.dart';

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

/// Uma carta. Sem [texto] mostra o verso.
class CartaEq extends StatelessWidget {
  final String? texto;
  final Color tinta;
  final Color? faixa;
  final double largura;
  final bool apagada;
  final VoidCallback? onTap;

  const CartaEq({
    super.key,
    required this.texto,
    this.tinta = _tinta,
    this.faixa,
    this.largura = 44,
    this.apagada = false,
    this.onTap,
  });

  CartaEq.numero(Numero n,
      {super.key, this.largura = 44, this.apagada = false, this.onTap, int raizes = 0})
      : texto = '${'√' * raizes}${n.valor}',
        tinta = _tinta,
        faixa = _coresCarta[n.cor];

  const CartaEq.operador(String simbolo,
      {super.key, this.largura = 44, this.apagada = false, this.onTap})
      : texto = simbolo,
        tinta = _vermelho,
        faixa = null;

  const CartaEq.verso({super.key, this.largura = 44})
      : texto = null,
        tinta = _tinta,
        faixa = null,
        apagada = false,
        onTap = null;

  @override
  Widget build(BuildContext context) {
    final altura = largura * 1.4;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: apagada ? 0.28 : 1,
        child: Container(
          width: largura,
          height: altura,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: texto == null ? const Color(0xFF2B3552) : _papel,
            borderRadius: BorderRadius.circular(largura * 0.14),
            border: Border.all(color: const Color(0xFFCDBF97), width: 1.2),
          ),
          child: texto == null
              ? Icon(Icons.diamond_outlined,
                  color: const Color(0xFFCDBF97), size: largura * 0.6)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      child: Text(
                        texto!,
                        style: TextStyle(
                          color: tinta,
                          fontSize: largura * 0.52,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (faixa != null)
                      Container(
                        margin: EdgeInsets.only(top: largura * 0.06),
                        width: largura * 0.55,
                        height: 4,
                        decoration: BoxDecoration(
                          color: faixa,
                          borderRadius: BorderRadius.circular(2),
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

/// Monta a conta tocando nas cartas. Avisa [onMudou] com a conta completa
/// (todas as cartas usadas) ou null. Trocar a [mao] exige trocar a key.
class MontadorConta extends StatefulWidget {
  final Mao mao;
  final Alvo? alvoDica;
  final ValueChanged<Conta?> onMudou;

  const MontadorConta(
      {super.key, required this.mao, required this.onMudou, this.alvoDica});

  @override
  State<MontadorConta> createState() => MontadorContaState();
}

class MontadorContaState extends State<MontadorConta> {
  final _termos = <Termo>[];
  final _ops = <Op>[];
  int _raizesArmadas = 0;

  bool get _querNumero => _termos.length == _ops.length;
  int get _raizesLivres =>
      widget.mao.raizes -
      _raizesArmadas -
      _termos.fold<int>(0, (s, t) => s + t.raizes);

  Conta? get conta => _termos.length == widget.mao.numeros.length &&
          _raizesLivres == 0 &&
          _raizesArmadas == 0
      ? Conta([..._termos], [..._ops])
      : null;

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

  @override
  Widget build(BuildContext context) {
    final mao = widget.mao;
    final total = mao.numeros.length;
    // números e operadores já usados (operadores podem se repetir: × × …)
    final numUsados = {for (final t in _termos) t.numero.forca};
    final opsSobrando = [..._ops];
    final completa = conta;
    final parcial = _termos.isEmpty
        ? null
        : calcular([for (final t in _termos) t.valor],
            _ops.sublist(0, _termos.length - 1));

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
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          children: [
                            for (var i = 0; i < _termos.length; i++) ...[
                              CartaEq.numero(_termos[i].numero,
                                  raizes: _termos[i].raizes, largura: 46),
                              const SizedBox(width: 3),
                              if (i < _ops.length) ...[
                                CartaEq.operador(_ops[i].simbolo, largura: 46),
                                const SizedBox(width: 3),
                              ],
                            ],
                            if (_raizesArmadas > 0)
                              CartaEq.operador('√' * _raizesArmadas,
                                  largura: 46),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                completa != null
                    ? '= ${formatar(completa.resultado)}'
                    : 'parcial: ${formatar(parcial)}',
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
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < total; i++)
              CartaEq.numero(
                mao.numeros[i],
                key: ValueKey('num$i'),
                largura: 62,
                apagada: numUsados.contains(mao.numeros[i].forca) || !_querNumero,
                onTap: numUsados.contains(mao.numeros[i].forca) || !_querNumero
                    ? null
                    : () => _mudar(() {
                          _termos.add(Termo(mao.numeros[i], _raizesArmadas));
                          _raizesArmadas = 0;
                        }),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < mao.ops.length; i++)
              () {
                final op = mao.ops[i];
                final usado = opsSobrando.remove(op);
                final livre = !usado && !_querNumero && _ops.length < total - 1;
                return CartaEq.operador(
                  op.simbolo,
                  key: ValueKey('op$i'),
                  largura: 58,
                  apagada: !livre,
                  onTap: livre ? () => _mudar(() => _ops.add(op)) : null,
                );
              }(),
            for (var i = 0; i < mao.raizes; i++)
              CartaEq.operador(
                '√',
                key: ValueKey('raiz$i'),
                largura: 58,
                apagada:
                    i >= _raizesLivres || !_querNumero || _raizesArmadas > 0,
                onTap: i < _raizesLivres && _querNumero && _raizesArmadas == 0
                    ? () => _mudar(() => _raizesArmadas++)
                    : null,
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Apagar a última',
              onPressed: apagarUltima,
              icon: const Icon(Icons.backspace_outlined),
            ),
            IconButton(
              tooltip: 'Limpar',
              onPressed: limpar,
              icon: const Icon(Icons.refresh),
            ),
            if (widget.alvoDica != null)
              IconButton(
                tooltip: 'Dica: melhor conta',
                onPressed: () => preencher(widget.alvoDica!),
                icon: Icon(Icons.lightbulb_outline, color: AppColors.accent),
              ),
          ],
        ),
      ],
    );
  }
}

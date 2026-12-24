import 'dart:math';

/// Tamanho das pedras e peças em todos os tabuleiros do app: o do Go 13×13, que
/// o dono escolheu como padrão (24/12/2026). O tabuleiro não muda de tamanho por
/// causa disso: em 9×9 e nas lições sobra espaço entre as pedras.
///
/// [casaPadrao] é a distância entre dois pontos do 13×13 num tabuleiro de [lado]
/// pixels; pedra, pontinho, marca e anel se medem por ela.
double casaPadrao(double lado) => lado / 13;

double raioPedra(double lado) => casaPadrao(lado) * .46;

/// No 19×19 os pontos ficam mais perto que isso: lá a pedra encolhe para não
/// passar por cima da vizinha.
double casaDaPedra(double lado, int pontos) =>
    min(casaPadrao(lado), lado / pontos);

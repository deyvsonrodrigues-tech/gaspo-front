import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Fundo ilustrado do Login: gradiente da marca, luzes difusas, uma linha de
/// batimento cardíaco com um pulso que percorre a tela e cruzes flutuantes.
///
/// É desenhado em código (nítido em qualquer resolução). As camadas se movem
/// em profundidades diferentes conforme o mouse ou o dedo (parallax).
class FundoLogin extends StatefulWidget {
  /// Desligado nos testes (test/flutter_test_config.dart), em que uma
  /// animação sem fim impediria o `pumpAndSettle`.
  static bool animacoesContinuas = true;

  final Widget child;

  const FundoLogin({super.key, required this.child});

  @override
  State<FundoLogin> createState() => _FundoLoginState();
}

class _FundoLoginState extends State<FundoLogin> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_avancar);
  final _quadro = _Quadro();
  Offset _alvo = Offset.zero;
  Duration _anterior = Duration.zero;
  Size _tamanho = Size.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Respeita a opção de reduzir movimento do sistema.
    final animar = FundoLogin.animacoesContinuas && !MediaQuery.disableAnimationsOf(context);
    if (animar && !_ticker.isActive) {
      _anterior = Duration.zero;
      _ticker.start();
    } else if (!animar && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _avancar(Duration decorrido) {
    final dt = (decorrido - _anterior).inMicroseconds / 1e6;
    _anterior = decorrido;
    _quadro.avancar(decorrido.inMicroseconds / 1e6, _alvo, dt);
  }

  void _mover(Offset posicao) {
    if (_tamanho.isEmpty) return;
    _alvo = Offset(
      (posicao.dx / _tamanho.width * 2 - 1).clamp(-1.0, 1.0),
      (posicao.dy / _tamanho.height * 2 - 1).clamp(-1.0, 1.0),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    _quadro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _tamanho = constraints.biggest;
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerHover: (e) => _mover(e.localPosition),
          onPointerMove: (e) => _mover(e.localPosition),
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(painter: _PintorFundo(_quadro)),
                ),
              ),
              Positioned.fill(child: widget.child),
            ],
          ),
        );
      },
    );
  }
}

/// Tempo da animação e deslocamento do parallax (suavizado).
class _Quadro extends ChangeNotifier {
  double tempo = 4;
  Offset parallax = Offset.zero;

  void avancar(double segundos, Offset alvo, double dt) {
    tempo = 4 + segundos;
    final suavidade = 1 - math.exp(-dt * 3);
    parallax = Offset.lerp(parallax, alvo, suavidade)!;
    notifyListeners();
  }
}

class _PintorFundo extends CustomPainter {
  final _Quadro quadro;

  _PintorFundo(this.quadro) : super(repaint: quadro);

  static const _marinho = Color(0xFF00113F);
  static const _azulProfundo = Color(0xFF0A2A8F);
  static const _azul = Color(0xFF1D46F5);

  // (x, y, raio relativo, cor, velocidade, profundidade)
  static const _luzes = [
    (0.18, 0.22, 0.55, Color(0x6638BDF8), 0.22, 0.020),
    (0.85, 0.18, 0.50, Color(0x556366F1), 0.17, 0.030),
    (0.70, 0.85, 0.60, Color(0x552F6BFF), 0.13, 0.025),
    (0.10, 0.90, 0.40, Color(0x3322D3EE), 0.19, 0.015),
  ];

  // (x, y, tamanho, profundidade, fase)
  static const _cruzes = [
    (0.08, 0.16, 54.0, 0.10, 0.0),
    (0.30, 0.78, 30.0, 0.06, 1.7),
    (0.48, 0.12, 22.0, 0.05, 3.1),
    (0.62, 0.40, 40.0, 0.08, 4.4),
    (0.90, 0.62, 64.0, 0.12, 2.3),
    (0.80, 0.08, 26.0, 0.07, 5.2),
    (0.20, 0.50, 18.0, 0.04, 0.9),
  ];

  // Um batimento (x, y) a cada 360 px de linha.
  static const _batimento = [
    Offset(0, 0), Offset(46, 0), Offset(58, -10), Offset(70, 0), Offset(86, 0), Offset(94, 14),
    Offset(106, -78), Offset(118, 34), Offset(130, 0), Offset(158, 0), Offset(180, -16),
    Offset(206, 0), Offset(360, 0),
  ];

  Path? _ecg;
  Size? _tamanhoEcg;

  Path _linhaEcg(Size size) {
    if (_ecg != null && _tamanhoEcg == size) return _ecg!;
    final escala = (size.height / 900).clamp(0.6, 1.2);
    final path = Path()..moveTo(-40, 0);
    for (var inicio = -40.0; inicio < size.width + 40; inicio += 360 * escala) {
      for (final ponto in _batimento.skip(1)) {
        path.lineTo(inicio + ponto.dx * escala, ponto.dy * escala);
      }
    }
    _tamanhoEcg = size;
    return _ecg = path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = quadro.tempo;
    final p = quadro.parallax;
    final rect = Offset.zero & size;
    Offset desloca(double profundidade) =>
        Offset(-p.dx * profundidade * size.width, -p.dy * profundidade * size.height);

    // 1. Gradiente base
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_marinho, _azulProfundo, _azul],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    // 2. Luzes difusas que derivam devagar
    final lado = size.longestSide;
    for (final (x, y, raio, cor, velocidade, profundidade) in _luzes) {
      final centro = Offset(
            size.width * x + math.sin(t * velocidade) * size.width * 0.05,
            size.height * y + math.cos(t * velocidade * 0.8) * size.height * 0.05,
          ) +
          desloca(profundidade);
      final r = lado * raio * 0.5;
      canvas.drawCircle(
        centro,
        r,
        Paint()
          ..shader = RadialGradient(colors: [cor, cor.withAlpha(0)])
              .createShader(Rect.fromCircle(center: centro, radius: r)),
      );
    }

    // 3. Malha de pontos discreta
    final pontos = <Offset>[];
    final grade = desloca(0.01);
    for (var x = 14.0; x < size.width; x += 30) {
      for (var y = 14.0; y < size.height; y += 30) {
        pontos.add(Offset(x, y) + grade);
      }
    }
    canvas.drawPoints(
      ui.PointMode.points,
      pontos,
      Paint()
        ..color = const Color(0x14FFFFFF)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // 4. Linha de batimento com o pulso percorrendo
    canvas.save();
    canvas.translate(0, size.height * 0.72);
    canvas.translate(desloca(0.03).dx, desloca(0.03).dy);
    final ecg = _linhaEcg(size);
    canvas.drawPath(
      ecg,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0x1FFFFFFF),
    );
    final metrica = ecg.computeMetrics().first;
    final fim = (t * 0.12 % 1) * metrica.length;
    final trecho = metrica.extractPath(math.max(0, fim - 260), fim);
    canvas.drawPath(
      trecho,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0x4D67E8F9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawPath(
      trecho,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xE6A5F3FC),
    );
    final ponta = metrica.getTangentForOffset(fim)?.position;
    if (ponta != null) {
      canvas.drawCircle(ponta, 9, Paint()..color = const Color(0x5567E8F9)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(ponta, 3.5, Paint()..color = Colors.white);
    }
    canvas.restore();

    // 5. Cruzes de vidro flutuando (o símbolo da marca)
    for (final (x, y, tamanho, profundidade, fase) in _cruzes) {
      final centro = Offset(size.width * x, size.height * y + math.sin(t * 0.5 + fase) * 12) + desloca(profundidade);
      _desenharCruz(canvas, centro, tamanho, math.sin(t * 0.2 + fase) * 0.12);
    }

    // 6. Vinheta: escurece as bordas para o conteúdo se destacar
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.2),
          radius: 1.2,
          colors: [Color(0x00000000), Color(0x66000820)],
        ).createShader(rect),
    );
  }

  void _desenharCruz(Canvas canvas, Offset centro, double tamanho, double giro) {
    final braco = tamanho * 0.34;
    final raio = Radius.circular(braco * 0.45);
    final cruz = Path.combine(
      PathOperation.union,
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: tamanho, height: braco), raio)),
      Path()..addRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: braco, height: tamanho), raio)),
    );
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.rotate(giro);
    canvas.drawPath(cruz, Paint()..color = const Color(0x12FFFFFF));
    canvas.drawPath(
      cruz,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0x38FFFFFF),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorFundo oldDelegate) => oldDelegate.quadro != quadro;
}

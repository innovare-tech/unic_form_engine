import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../model/success_screen.dart';

/// Tela exibida quando o participante conclui o cadastro.
///
/// Usada internamente pelo `FormEngineRenderer` após o submit e também
/// diretamente pelo preview do wizard (para o operador ver a tela de
/// sucesso ao configurá-la, sem precisar preencher o formulário inteiro).
class FormSuccessView extends StatefulWidget {
  const FormSuccessView({
    super.key,
    required this.config,
    this.image,
    this.logo,
    this.onRestart,
    this.honorAutoReset = true,
  });

  final SuccessScreenConfig config;

  /// Imagem customizada da tela de sucesso (sobrepõe o ícone). Resolvida
  /// pelo consumidor a partir de uma URL presigned ou bytes.
  final ImageProvider? image;

  /// Logo da campanha exibido no topo (branding).
  final ImageProvider? logo;

  /// Chamado pelo botão e pelo auto-reset (reinício para novo cadastro).
  final VoidCallback? onRestart;

  /// Quando false (preview do construtor), não reinicia sozinho e o botão
  /// apenas reanima o confete.
  final bool honorAutoReset;

  @override
  State<FormSuccessView> createState() => _FormSuccessViewState();
}

class _FormSuccessViewState extends State<FormSuccessView>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  AnimationController? _confetti;
  Timer? _autoResetTimer;
  Timer? _countdown;
  int _remaining = 0;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();

    if (widget.config.confetti) {
      _confetti = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2600),
      )..forward();
    }

    _maybeScheduleAutoReset();
  }

  void _maybeScheduleAutoReset() {
    final secs = widget.config.autoResetSeconds;
    if (!widget.honorAutoReset || secs == null || secs <= 0) return;
    _remaining = secs;
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining = (_remaining - 1).clamp(0, secs));
    });
    _autoResetTimer = Timer(Duration(seconds: secs), () {
      widget.onRestart?.call();
    });
  }

  @override
  void dispose() {
    _entrance.dispose();
    _confetti?.dispose();
    _autoResetTimer?.cancel();
    _countdown?.cancel();
    super.dispose();
  }

  void _onButton() {
    if (widget.honorAutoReset) {
      widget.onRestart?.call();
    } else {
      // Preview: o botão só reanima a comemoração, sem navegar.
      _confetti?.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final config = widget.config;

    final content = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.logo != null) ...[
              Image(image: widget.logo!, height: 48, fit: BoxFit.contain),
              const SizedBox(height: 24),
            ],
            ScaleTransition(
              scale: CurvedAnimation(
                parent: _entrance,
                curve: Curves.elasticOut,
              ),
              child: _badge(scheme),
            ),
            const SizedBox(height: 24),
            FadeTransition(
              opacity: _entrance,
              child: Column(
                children: [
                  Text(
                    config.title,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    config.message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _onButton,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
                child: Text(config.buttonLabel),
              ),
            ),
            if (_autoResetTimer != null && _remaining > 0) ...[
              const SizedBox(height: 12),
              Text(
                'Reiniciando em ${_remaining}s…',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (_confetti == null) return content;

    return Stack(
      children: [
        Positioned.fill(child: content),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confetti!,
              builder: (_, _) => CustomPaint(
                painter: _ConfettiPainter(
                  progress: _confetti!.value,
                  colors: [
                    scheme.primary,
                    scheme.secondary,
                    scheme.tertiary,
                    scheme.primaryContainer,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _badge(ColorScheme scheme) {
    if (widget.image != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image(
          image: widget.image!,
          height: 140,
          fit: BoxFit.contain,
        ),
      );
    }
    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(config.icon.iconData, size: 56, color: scheme.primary),
    );
  }

  SuccessScreenConfig get config => widget.config;
}

/// Pinta confete simples (retângulos coloridos caindo) — sem dependências
/// externas para manter o pacote enxuto.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  static const int _count = 90;
  static const int _seed = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(_seed);
    final paint = Paint();

    for (var i = 0; i < _count; i++) {
      final startX = rnd.nextDouble() * size.width;
      final amplitude = 16 + rnd.nextDouble() * 44;
      final phase = rnd.nextDouble() * 2 * pi;
      final delay = rnd.nextDouble() * 0.3;
      final p = ((progress - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;

      final y = -20 + p * (size.height + 40);
      final x = startX + sin(phase + p * 6) * amplitude;
      final opacity = (1 - p).clamp(0.0, 1.0);
      paint.color = colors[i % colors.length].withValues(alpha: opacity);

      final w = 6 + rnd.nextDouble() * 6;
      final h = 8 + rnd.nextDouble() * 8;

      canvas
        ..save()
        ..translate(x, y)
        ..rotate(phase + p * 8);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}

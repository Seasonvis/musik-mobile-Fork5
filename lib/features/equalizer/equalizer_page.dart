import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../providers/equalizer_provider.dart';
import '../../services/musik_equalizer.dart';
import '../../widgets/nord.dart';

class EqualizerPage extends ConsumerWidget {
  const EqualizerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(equalizerControllerProvider);
    final controller = ref.read(equalizerControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Эквалайзер'),
        actions: [
          TextButton(
            onPressed: controller.reset,
            child: const Text('Сбросить'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          NordEntrance(
            child: NordSurface(
              padding: const EdgeInsets.all(16),
              highlight: state.enabled,
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: MusikMotion.normal,
                    child: Icon(
                      state.enabled
                          ? Icons.graphic_eq_rounded
                          : Icons.graphic_eq_outlined,
                      key: ValueKey(state.enabled),
                      size: 34,
                      color: state.enabled
                          ? MusikColors.accent2
                          : MusikColors.muted,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Обработка звука',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Применяется ко всем Android-плеерам',
                          style: TextStyle(
                            color: MusikColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: state.enabled,
                    onChanged: controller.setEnabled,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          NordSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Пресет', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: equalizerPresets.containsKey(state.preset)
                      ? state.preset
                      : null,
                  hint: Text(state.preset),
                  items: equalizerPresets.keys
                      .map(
                        (name) =>
                            DropdownMenuItem(value: name, child: Text(name)),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) controller.applyPreset(value);
                  },
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Text('Предусиление'),
                    const Spacer(),
                    Text(
                      '${state.preamp >= 0 ? '+' : ''}${state.preamp.toStringAsFixed(1)} dB',
                      style: const TextStyle(
                        color: MusikColors.accent2,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: state.preamp,
                  min: -12,
                  max: 12,
                  divisions: 48,
                  onChanged: state.enabled ? controller.setPreamp : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NordSurface(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'Полосы',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 245,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(10, (index) {
                        final hz = MusikEqualizerEngine.frequencies[index];
                        return SizedBox(
                          width: 58,
                          child: Column(
                            children: [
                              Text(
                                '${state.bands[index] >= 0 ? '+' : ''}${state.bands[index].toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: MusikColors.accent2,
                                  fontSize: 11,
                                ),
                              ),
                              Expanded(
                                child: RotatedBox(
                                  quarterTurns: 3,
                                  child: Slider(
                                    value: state.bands[index],
                                    min: -12,
                                    max: 12,
                                    divisions: 48,
                                    onChanged: state.enabled
                                        ? (value) =>
                                              controller.setBand(index, value)
                                        : null,
                                  ),
                                ),
                              ),
                              Text(
                                _frequency(hz),
                                style: const TextStyle(
                                  color: MusikColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NordSurface(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              height: 150,
              child: CustomPaint(
                painter: _EqualizerCurvePainter(
                  bands: state.bands,
                  enabled: state.enabled,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Эквалайзер применяется нативным Android AudioEffect. На отдельных устройствах аппаратный audio offload может временно обходить эффекты.',
            style: TextStyle(color: MusikColors.muted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _frequency(double value) => value >= 1000
      ? '${(value / 1000).toStringAsFixed(0)}k'
      : '${value.round()}';
}

class _EqualizerCurvePainter extends CustomPainter {
  const _EqualizerCurvePainter({required this.bands, required this.enabled});

  final List<double> bands;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = MusikColors.line
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (var i = 0; i < bands.length; i++) {
      final x = size.width * i / (bands.length - 1);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    final path = Path();
    for (var i = 0; i < bands.length; i++) {
      final x = size.width * i / (bands.length - 1);
      final y = size.height * (0.5 - bands[i] / 28);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final previousX = size.width * (i - 1) / (bands.length - 1);
        final previousY = size.height * (0.5 - bands[i - 1] / 28);
        path.cubicTo(
          (previousX + x) / 2,
          previousY,
          (previousX + x) / 2,
          y,
          x,
          y,
        );
      }
    }
    final line = Paint()
      ..color = enabled ? MusikColors.accent2 : MusikColors.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, line);
    for (var i = 0; i < bands.length; i++) {
      final x = size.width * i / math.max(1, bands.length - 1);
      final y = size.height * (0.5 - bands[i] / 28);
      canvas.drawCircle(
        Offset(x, y),
        3.5,
        Paint()..color = enabled ? MusikColors.accent : MusikColors.muted,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerCurvePainter oldDelegate) =>
      oldDelegate.enabled != enabled || oldDelegate.bands != bands;
}

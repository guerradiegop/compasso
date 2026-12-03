import 'package:flutter/material.dart';

/// The presentation view has no clock of its own. Its parent supplies the
/// same reading used by the regular timer, including pauses and overtime.
class FullscreenTimer extends StatelessWidget {
  const FullscreenTimer({
    super.key,
    required this.title,
    required this.time,
    required this.stages,
    required this.total,
    required this.background,
    required this.foreground,
    required this.onExit,
  });

  final String title, time, stages, total;
  final Color background, foreground;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) onExit();
    },
    child: Scaffold(
      backgroundColor: background,
      body: Semantics(
        hint: 'Toque para sair da tela cheia',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onExit,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, bounds) {
                final wide = bounds.maxWidth > bounds.maxHeight;
                final inset = bounds.biggest.shortestSide * .06;
                final width = bounds.maxWidth - 2 * inset;
                final stats = [
                  Text(stages, textAlign: TextAlign.center),
                  Text(total, textAlign: TextAlign.center),
                ];
                return Padding(
                  padding: EdgeInsets.all(inset),
                  child: DefaultTextStyle(
                    style: TextStyle(color: foreground, fontSize: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: wide ? 3 : 4,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: width,
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: width.clamp(250, 800) * .095,
                                  height: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 7,
                          child: FittedBox(
                            child: Text(
                              time,
                              style: const TextStyle(
                                fontSize: 100,
                                height: 1.12,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          flex: wide ? 2 : 3,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child:
                                wide
                                    ? Row(
                                      children: [
                                        stats.first,
                                        const SizedBox(width: 32),
                                        stats.last,
                                      ],
                                    )
                                    : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        stats.first,
                                        const SizedBox(height: 6),
                                        stats.last,
                                      ],
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

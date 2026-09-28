import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:flutter/material.dart';
import '../../style/constants/app_colors.dart';
import '../../style/constants/custom_text_style.dart';
import '../../utils/image_loader.dart';

/// Empty-state widget with an "around you" radar animation.
///
/// Concentric rings pulse outward from the app logo — as if the app is
/// scanning the area around the user for nearby posts — while the logo gently
/// floats and the message fades in.
class EmptyDataWidget extends StatefulWidget {
  final String? title;
  final TextStyle? titleStyle;
  const EmptyDataWidget({super.key, this.title, this.titleStyle});

  @override
  State<EmptyDataWidget> createState() => _EmptyDataWidgetState();
}

class _EmptyDataWidgetState extends State<EmptyDataWidget>
    with TickerProviderStateMixin {
  late final AnimationController _rippleController;
  late final AnimationController _floatController;

  static const int _ringCount = 3;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _rippleController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color accent = AppColors.primary01;
    final double radarSize = 200.heightMultiplier;
    final double logoSize = 96.widthMultiplier;

    return SizedBox(
      width: double.infinity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: radarSize,
            height: radarSize,
            child: AnimatedBuilder(
              animation: Listenable.merge([_rippleController, _floatController]),
              builder: (context, _) {
                final List<Widget> rings = List.generate(_ringCount, (i) {
                  final double phase =
                      (_rippleController.value + i / _ringCount) % 1.0;
                  return _radarRing(phase, radarSize, accent);
                });

                // Gentle vertical bob for the logo (-6 .. +6 px).
                final double floatOffset =
                    (_floatController.value - 0.5) * 12.heightMultiplier;

                return Stack(
                  alignment: Alignment.center,
                  children: [
                    ...rings,
                    // Soft glowing core behind the logo.
                    Container(
                      width: logoSize * 1.25,
                      height: logoSize * 1.25,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: 0.18),
                            accent.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, floatOffset),
                      child: ImageLoader.asset(
                        ImagePath.logo,
                        height: logoSize,
                        width: logoSize,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          16.toVerticalSizedBox,
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.translate(
                  offset: Offset(0, (1 - value) * 12),
                  child: child,
                ),
              );
            },
            child: Center(
              child: Text(
                widget.title ?? '',
                textAlign: TextAlign.center,
                style:
                    widget.titleStyle ??
                    CustomTextStyle.heading5SemiBold(
                      color: AppColors.neutral04,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A single expanding/fading radar ring. [phase] runs 0 → 1.
  Widget _radarRing(double phase, double maxSize, Color color) {
    final double scale = 0.28 + phase * 0.72; // grows outward
    final double opacity = (1.0 - phase).clamp(0.0, 1.0) * 0.55; // fades out
    final double size = maxSize * scale;

    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color,
            width: 1.6,
          ),
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.04),
              color.withValues(alpha: 0.0),
            ],
          ),
        ),
      ),
    );
  }
}

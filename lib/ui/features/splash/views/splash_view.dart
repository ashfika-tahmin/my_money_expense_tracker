import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/shell/app_shell.dart';

/// Branded launch screen matching the soft mint-glow aesthetic, centered app
/// icon, and bottom pill progress indicator before fading into [AppShell].
class SplashView extends StatefulWidget {
  const SplashView({
    super.key,
    this.duration = const Duration(milliseconds: 1400),
    this.nextBuilder,
  });

  /// Total time the splash progress bar takes to fill before navigating.
  final Duration duration;

  /// Destination widget builder; defaults to [AppShell].
  final WidgetBuilder? nextBuilder;

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView>
    with SingleTickerProviderStateMixin {
  static const String _iconAsset = 'assets/images/app_icon.png';

  late final AnimationController _controller;
  late final Animation<double> _progress;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _iconScale;

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _iconOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );
    _iconScale = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goHome();
      }
    });
    _controller.forward();
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;

    final builder = widget.nextBuilder ?? (_) => const AppShell();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Semantics(
        label: 'My Money',
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              // ── Soft cool-white to mint-white canvas
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFFF1F8FD),
                      Color(0xFFFBFEFE),
                      Color(0xFFF3FBF6),
                    ],
                    stops: [0.0, 0.52, 1.0],
                  ),
                ),
              ),

              // ── Centered mint-emerald radial aura behind the icon
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.0, -0.06),
                    radius: 0.72,
                    colors: [
                      Color(0x9E87ECC3),
                      Color(0x52A7F3D0),
                      Color(0x14BDF7DF),
                      Color(0x00BDF7DF),
                    ],
                    stops: [0.0, 0.42, 0.72, 1.0],
                  ),
                ),
              ),

              // ── Subtle secondary soft mint wash in lower-right
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0.42, 0.55),
                    radius: 0.85,
                    colors: [
                      Color(0x2299F2CD),
                      Color(0x0099F2CD),
                    ],
                  ),
                ),
              ),

              // ── Centered My Money app icon
              Align(
                alignment: const Alignment(0.0, -0.06),
                child: FadeTransition(
                  opacity: _iconOpacity,
                  child: ScaleTransition(
                    scale: _iconScale,
                    child: Container(
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF105B3B).withValues(alpha: 0.16),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        _iconAsset,
                        width: 108,
                        height: 108,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              color: const Color(0xFF105B3B),
                              borderRadius: BorderRadius.circular(26),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 54,
                              color: Colors.white,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              // ── Bottom pill-shaped progress bar
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 34),
                    child: _SplashProgressBar(progress: _progress),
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

class _SplashProgressBar extends StatelessWidget {
  const _SplashProgressBar({required this.progress});

  final Animation<double> progress;

  static const double _width = 96;
  static const double _height = 4.5;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _width,
      height: _height,
      decoration: BoxDecoration(
        color: const Color(0xFFE1E8E4),
        borderRadius: BorderRadius.circular(999),
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          // Keep a tiny rounded lead pill visible even at the start, then grow
          // smoothly to full width as initialization completes.
          final factor = (0.14 + progress.value * 0.86).clamp(0.0, 1.0);
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: factor,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF0E7C52),
                    Color(0xFF10B981),
                    Color(0xFF5EEAD4),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

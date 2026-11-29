import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import '../viewmodels/splash_viewmodel.dart';
import '../theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const String _lottieAsset = 'assets/lottie/splash.json';

  final SplashViewModel _viewModel = SplashViewModel();
  final Completer<void> _animationCompleter = Completer<void>();
  late final AnimationController _lottieController;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
    _initNavigation();
  }

  @override
  void dispose() {
    _lottieController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _completeAnimation() {
    if (!_animationCompleter.isCompleted) {
      _animationCompleter.complete();
    }
  }

  Future<void> _initNavigation() async {
    final authFuture = _viewModel.checkAuthStatus(minDelay: Duration.zero);
    final animationFuture = _animationCompleter.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );

    final results = await Future.wait<Object?>([authFuture, animationFuture]);
    if (!mounted) return;

    final nextRoute = results[0] as String;
    Navigator.pushReplacementNamed(context, nextRoute);
  }

  Widget _buildFallbackLogo() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.card,
        border: Border.all(color: AppColors.primary, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(
        Icons.storefront_rounded,
        size: 54,
        color: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Lottie.asset(
                      _lottieAsset,
                      controller: _lottieController,
                      fit: BoxFit.contain,
                      onLoaded: (composition) {
                        if (!mounted) return;
                        final duration = composition.duration > Duration.zero
                            ? composition.duration
                            : const Duration(seconds: 2);
                        _lottieController
                          ..duration = duration
                          ..forward().whenComplete(_completeAnimation);
                      },
                      errorBuilder: (context, error, stackTrace) {
                        Future.delayed(
                          const Duration(seconds: 2),
                          _completeAnimation,
                        );
                        return Center(child: _buildFallbackLogo());
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Nama Aplikasi
                  const Text(
                    'Jejak Rasa',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Eksplorasi Kuliner & Resep Pilihan',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Loading Indicator Emas
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
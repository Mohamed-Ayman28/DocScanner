import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';

/// PHASE FOUR - WEEK 2: SPLASH SCREEN
/// ===================================
/// Professional splash screen with animation.
/// Displays on app launch before main navigation.
///
/// Features:
/// • Logo animation (fade-in)
/// • App name with tagline
/// • Loading indicator
/// • Smooth transitions
/// • Branding consistency

/// Splash screen widget displayed on app launch
class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const SplashScreen({Key? key, required this.onComplete}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _setupAnimation();
    _initializeApp();
  }

  /// Setup fade-in animation for logo
  void _setupAnimation() {
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();
  }

  /// Initialize app and navigate after delay
  Future<void> _initializeApp() async {
    // Simulate initialization work
    await Future.delayed(const Duration(seconds: 3));

    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = ResponsiveHelper.getWidth(context);
    final logoSize = (screenWidth * 0.22).clamp(82.0, 140.0);
    final iconSize = (logoSize * 0.58).clamp(44.0, 82.0);
    final horizontalPadding = ResponsiveHelper.getResponsivePadding(context);

    return Scaffold(
      backgroundColor: AppColors.primaryColor,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: horizontalPadding,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo with fade animation
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    width: logoSize,
                    height: logoSize,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(logoSize * 0.2),
                    ),
                    child: Icon(
                      Icons.document_scanner_outlined,
                      size: iconSize,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(height: AppConstants.paddingLarge),

                // App name
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: AppConstants.paddingSmall),

                // Tagline
                Text(
                  'Smart Document Processing',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
                const SizedBox(height: AppConstants.paddingXLarge),

                // Loading indicator
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),

                const SizedBox(height: AppConstants.paddingLarge),

                // Loading text
                Text(
                  'Initializing...',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';

import '../services/onboarding_service.dart';
import '../widgets/custom_button.dart';

/// PHASE FOUR - WEEK 2: ONBOARDING SCREEN
/// =======================================
/// Skip-able tutorial for first-time users.
/// Shows key app features step-by-step with visual guides.
///
/// Features:
/// • Multi-step tutorial flow
/// • Skip anywhere option
/// • Visual indicators for progress
/// • Smooth page transitions
/// • Persistent completion tracking

/// Onboarding screen for first-time user tutorial
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onCompleted;

  const OnboardingScreen({Key? key, required this.onCompleted})
      : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late PageController _pageController;
  int _currentPage = 0;
  late OnboardingService _onboardingService;

  // Onboarding steps
  static const List<_OnboardingStep> steps = [
    _OnboardingStep(
      title: 'Welcome to DocScanner',
      description:
          'Digitize your paper documents instantly with AI-powered OCR',
      icon: Icons.document_scanner_outlined,
      color: Color(0xFF007AFF),
    ),
    _OnboardingStep(
      title: 'Capture Documents',
      description:
          'Use your phone camera to capture high-quality document images',
      icon: Icons.camera_alt,
      color: Color(0xFF34C759),
    ),
    _OnboardingStep(
      title: 'Extract Text with AI',
      description:
          'Automatic OCR converts images to editable text in English & Arabic',
      icon: Icons.auto_awesome,
      color: Color(0xFFFF9500),
    ),
    _OnboardingStep(
      title: 'Edit & Format',
      description:
          'Edit text, add formatting (bold, color, styles), and organize content',
      icon: Icons.edit,
      color: Color(0xFFFF3B30),
    ),
    _OnboardingStep(
      title: 'Export & Share',
      description:
          'Export to PDF or Word format. Share via email, messaging, or cloud',
      icon: Icons.share,
      color: Color(0xFF5856D6),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _onboardingService = OnboardingService.getInstance();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Handle completion of onboarding
  Future<void> _completeOnboarding() async {
    await _onboardingService.completeOnboarding();
    if (mounted) {
      widget.onCompleted();
    }
  }

  /// Handle skip onboarding
  Future<void> _skipOnboarding() async {
    await _onboardingService.skipOnboarding();
    if (mounted) {
      widget.onCompleted();
    }
  }

  /// Move to next page
  void _nextPage() {
    if (_currentPage < steps.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  /// Jump to specific page
  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = ResponsiveHelper.isPhone(context);
    final maxWidth = ResponsiveHelper.isDesktop(context)
        ? 900.0
        : (ResponsiveHelper.isTablet(context) ? 760.0 : double.infinity);
    final horizontalPadding =
        isPhone ? AppConstants.paddingMedium : AppConstants.paddingLarge;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                children: [
                  // Skip button
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: const EdgeInsets.only(
                        top: AppConstants.paddingSmall,
                      ),
                      child: TextButton(
                        onPressed: _skipOnboarding,
                        child: const Text('Skip'),
                      ),
                    ),
                  ),

                  // Pages
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (page) {
                        setState(() => _currentPage = page);
                      },
                      itemCount: steps.length,
                      itemBuilder: (context, index) => _buildPage(steps[index]),
                    ),
                  ),

                  // Progress indicators
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.paddingMedium,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        steps.length,
                        (index) {
                          final selectedWidth = isPhone ? 26.0 : 34.0;
                          final normalWidth = isPhone ? 8.0 : 10.0;
                          return GestureDetector(
                            onTap: () => _goToPage(index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: _currentPage == index
                                  ? selectedWidth
                                  : normalWidth,
                              height: normalWidth,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                color: _currentPage == index
                                    ? AppColors.primaryColor
                                    : AppColors.primaryColor.withOpacity(0.3),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Bottom buttons
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppConstants.paddingLarge,
                    ),
                    child: Row(
                      children: [
                        if (_currentPage > 0)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                _pageController.previousPage(
                                  duration: const Duration(milliseconds: 300),
                                  curve: Curves.easeInOut,
                                );
                              },
                              child: const Text('Back'),
                            ),
                          ),
                        if (_currentPage > 0)
                          const SizedBox(width: AppConstants.paddingMedium),
                        Expanded(
                          child: CustomButton(
                            label: _currentPage == steps.length - 1
                                ? 'Get Started'
                                : 'Next',
                            onPressed: _nextPage,
                            backgroundColor: steps[_currentPage].color,
                          ),
                        ),
                      ],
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

  /// Build individual onboarding page
  Widget _buildPage(_OnboardingStep step) {
    final width = ResponsiveHelper.getWidth(context);
    final iconBoxSize = (width * 0.28).clamp(104.0, 160.0);
    final iconSize = (iconBoxSize * 0.54).clamp(48.0, 82.0);
    final horizontalPadding = width < ScreenBreakpoints.lg
        ? AppConstants.paddingMedium
        : AppConstants.paddingXLarge;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon
              Container(
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: step.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(iconBoxSize * 0.26),
                ),
                child: Icon(step.icon, size: iconSize, color: step.color),
              ),
              const SizedBox(height: AppConstants.paddingXLarge),

              // Title
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Text(
                  step.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: AppConstants.paddingMedium),

              // Description
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Text(
                  step.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                        height: 1.5,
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

/// Model for onboarding step
class _OnboardingStep {
  final String title;
  final String description;
  final IconData icon;
  final Color color;

  const _OnboardingStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });
}

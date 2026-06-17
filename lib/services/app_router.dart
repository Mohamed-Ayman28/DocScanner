import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/document.dart';
import '../screens/home_screen.dart';
import '../screens/camera_screen.dart';
import '../screens/rich_text_editor_screen.dart';
import '../screens/export_screen.dart';

/// Route names for navigation
class AppRoutes {
  // Private constructor to prevent instantiation
  AppRoutes._();

  // Route paths
  static const String home = '/home';
  static const String camera = '/camera';
  static const String editor = '/editor';
  static const String export = '/export';

  // Splash/Initial route
  static const String splash = '/';
}

/// GoRouter configuration for the application
/// Provides named routing and navigation management
class AppRouter {
  static final GoRouter _router = GoRouter(
    initialLocation: AppRoutes.home,
    errorBuilder: (context, state) {
      return ErrorScreen(error: state.error.toString());
    },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomeScreen(),
        routes: [
          // Nested route: Camera screen
          GoRoute(
            path: 'camera',
            builder: (context, state) => const CameraScreen(),
          ),
          // Nested route: Editor screen
          GoRoute(
            path: 'editor',
            builder: (context, state) {
              // Can pass data via state.extra if needed
              return const RichTextEditorScreen();
            },
          ),
          // Nested route: Export screen
          GoRoute(
            path: 'export',
            builder: (context, state) {
              final document = state.extra as Document?;
              if (document != null) {
                return ExportScreen(document: document);
              }
              return const Scaffold(
                body: Center(child: Text('No document selected')),
              );
            },
          ),
        ],
      ),
    ],
  );

  /// Get the router instance
  static GoRouter get router => _router;

  /// Navigation methods for cleaner code

  /// Navigate to home
  static void toHome(context) => _router.go(AppRoutes.home);

  /// Navigate to camera
  static void toCamera(context) => _router.go('${AppRoutes.home}/camera');

  /// Navigate to editor
  static void toEditor(context) => _router.go('${AppRoutes.home}/editor');

  /// Navigate to export
  static void toExport(context) => _router.go('${AppRoutes.home}/export');

  /// Navigate back
  static void goBack(context) => _router.pop();
}

/// Error screen for routing errors
class ErrorScreen extends StatelessWidget {
  final String error;

  const ErrorScreen({Key? key, required this.error}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Error')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Navigation Error',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }
}

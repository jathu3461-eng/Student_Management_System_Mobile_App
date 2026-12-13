import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/config.dart';
import 'data/academic_repository.dart';
import 'data/api_client.dart';
import 'data/embedded_mock_http_client.dart';
import 'data/local_cache_store.dart';
import 'data/secure_token_store.dart';
import 'state/app_controller.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/main_shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final repository = AcademicRepository(
    apiClient: ApiClient(
      baseUrl: AppConfig.defaultBaseUrl,
      httpClient: AppConfig.useEmbeddedMock ? EmbeddedMockHttpClient() : null,
    ),
    tokenStore: FlutterSecureTokenStore(),
    cacheStore: LocalCacheStore(prefs),
  );
  final controller = AppController(repository: repository);
  runApp(AcademicCompanionApp(controller: controller));
}

class AcademicCompanionApp extends StatefulWidget {
  const AcademicCompanionApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<AcademicCompanionApp> createState() => _AcademicCompanionAppState();
}

class _AcademicCompanionAppState extends State<AcademicCompanionApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Academic Student Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          if (widget.controller.isInitializing) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (!widget.controller.isAuthenticated) {
            return LoginScreen(controller: widget.controller);
          }

          // Keyed by userId so switching accounts mounts a completely fresh widget subtree.
          return MainShell(
            key: ValueKey<String>(widget.controller.currentUser!.userId),
            controller: widget.controller,
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: SmartFacadeApp()));
}

class SmartFacadeApp extends ConsumerStatefulWidget {
  const SmartFacadeApp({super.key, this.initialLocation = '/welcome'});

  final String initialLocation;

  @override
  ConsumerState<SmartFacadeApp> createState() => _SmartFacadeAppState();
}

class _SmartFacadeAppState extends ConsumerState<SmartFacadeApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(initialLocation: widget.initialLocation);
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      smartFacadeProvider.select((state) => state.themeMode),
    );

    return MaterialApp.router(
      title: 'Smart Facade',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: _router,
    );
  }
}

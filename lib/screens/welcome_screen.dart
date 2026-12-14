import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_widgets.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(smartFacadeProvider);
    final s = AppStrings.of(state.language);
    final colors = context.colors;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final heroHeight = (constraints.maxHeight * 0.42).clamp(220.0, 340.0);
            final minHeight = constraints.maxHeight.isFinite
                ? (constraints.maxHeight - 40.0).clamp(0.0, double.infinity)
                : 0.0;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: minHeight,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BrandHeaderRow(title: s.appName),
                      const SizedBox(height: 22),
                      LouverHeroImage(height: heroHeight, borderRadius: 20),
                      const SizedBox(height: 28),
                      Text(
                        s.welcomeHeadline,
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        s.welcomeSubtitle,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.5,
                          color: colors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 28),
                      PrimaryActionButton(
                        label: s.getStarted,
                        onPressed: () => context.go('/signup'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

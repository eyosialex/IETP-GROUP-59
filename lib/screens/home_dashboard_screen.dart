import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_widgets.dart';

class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(smartFacadeProvider);
    final s = AppStrings.of(state.language);
    final colors = context.colors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BrandHeaderRow(title: s.appName),
            const SizedBox(height: 18),
            Text(
              s.welcomeGreeting,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.homeSubtitle,
              style: TextStyle(
                fontSize: 13.5,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            SurfaceCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LouverHeroImage(height: 165, borderRadius: 14),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionMicroLabel(s.currentLouverPosition),
                            const SizedBox(height: 4),
                            Text(
                              s.optimizedForDaylighting,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${state.louverAngle.round()}°',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SectionMicroLabel(s.operatingMode),
                      const Spacer(),
                      StatusPillBadge(
                        label: state.isAutomatic ? s.automatic : s.manual,
                        showDot: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    state.isAutomatic
                        ? s.automaticDescription
                        : s.manualDescription,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _SensorMetricCard(
              icon: Icons.thermostat,
              label: s.temperature,
              value: state.formattedTemperature,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SensorMetricCard(
                    icon: Icons.water_drop_outlined,
                    label: s.humidity,
                    value: state.formattedHumidity,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SensorMetricCard(
                    icon: Icons.wb_sunny_outlined,
                    label: s.lightIntensity,
                    value: state.lightIntensity != null
                        ? '${state.lightIntensity}'
                        : '--',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SurfaceCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        s.systemStatus,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      if (state.isConnected && !state.isReconnecting) ...[
                        Text(
                          '${s.esp32Device}: ${state.deviceAvailable ? 'Online' : (state.deviceStatus == 'waiting' ? s.waiting : s.offline)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: state.isConnected
                              ? colors.accentGreen
                              : colors.destructive,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        state.isReconnecting
                            ? s.reconnecting
                            : (state.isConnected ? s.connected : s.offline),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (!state.isConnected && state.lastError != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${state.lastError} (${state.deviceIp})',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.destructive,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SensorMetricCard extends StatelessWidget {
  const _SensorMetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: colors.softMintBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

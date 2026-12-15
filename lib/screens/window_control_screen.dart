import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_widgets.dart';

class WindowControlScreen extends ConsumerWidget {
  const WindowControlScreen({super.key});

  String _movementLabel(AppStrings s, String status) {
    switch (status.toLowerCase()) {
      case 'positioned':
        return s.servoPositioned;
      case 'moving':
        return s.servoMoving;
      default:
        return s.servoIdle;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(smartFacadeProvider);
    final notifier = ref.read(smartFacadeProvider.notifier);
    final s = AppStrings.of(state.language);
    final colors = context.colors;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.windowControl,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.windowControlSubtitle,
              style: TextStyle(
                fontSize: 13.5,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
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
                        label: state.isAutomatic
                            ? s.automaticActive
                            : s.manualActive,
                        showDot: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.wb_sunny_outlined,
                            title: s.automatic,
                            description: s.automaticDescription,
                            selected: state.isAutomatic,
                            onTap: () => notifier.setOperatingMode(
                              OperatingMode.automatic,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModeOptionCard(
                            icon: Icons.tune,
                            title: s.manual,
                            description: s.manualDescription,
                            selected: !state.isAutomatic,
                            onTap: () => notifier.setOperatingMode(
                              OperatingMode.manual,
                            ),
                          ),
                        ),
                      ],
                    ),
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
                      SectionMicroLabel(s.currentPosition),
                      const Spacer(),
                      StatusPillBadge(label: s.smartFacadePrototype),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const LouverHeroImage(height: 165, borderRadius: 14),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.currentLouverAngle,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              s.optimizedForDaylightReg,
                              style: TextStyle(
                                fontSize: 12,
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
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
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
                      Expanded(
                        child: SectionMicroLabel(s.sensorRegulation),
                      ),
                      const SizedBox(width: 8),
                      StatusPillBadge(
                        label: _movementLabel(s, state.movementStatus),
                        showDot: true,
                        muted: state.movementStatus == 'idle',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _RegulationMetricTile(
                          icon: Icons.thermostat,
                          label: s.temperature,
                          value: state.formattedTemperature,
                          hint: s.tempOpensHint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RegulationMetricTile(
                          icon: Icons.wb_sunny_outlined,
                          label: s.lightIntensity,
                          value: state.lightIntensity != null
                              ? '${state.lightIntensity}'
                              : '--',
                          hint: s.lightReducesHint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _RegulationMetricTile(
                          icon: Icons.auto_awesome_outlined,
                          label: s.calculatedAngle,
                          value: state.calculatedAngle != null
                              ? '${state.calculatedAngle}°'
                              : '--',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _RegulationMetricTile(
                          icon: Icons.settings_input_component_outlined,
                          label: s.actualServoPosition,
                          value: state.actualServoPosition != null
                              ? '${state.actualServoPosition}°'
                              : '--',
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
                      Expanded(
                        child: Text(
                          s.adjustLouverAngle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      StatusPillBadge(
                        label: state.isAutomatic
                            ? s.autoLocked
                            : s.manualActive,
                        muted: state.isAutomatic,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.isAutomatic
                        ? s.switchToManualHint
                        : s.dragSliderHint,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: colors.textSecondary,
                    ),
                  ),
                  if (!state.isAutomatic) ...[
                    const SizedBox(height: 12),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 7,
                        activeTrackColor: colors.primary,
                        inactiveTrackColor: state.isDark
                            ? colors.surfaceElevated
                            : colors.softMintBg,
                        thumbColor: colors.primary,
                        overlayColor: colors.primary.withValues(alpha: 0.14),
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 9,
                        ),
                      ),
                      child: Slider(
                        value: state.louverAngle.clamp(0, 180),
                        min: 0,
                        max: 180,
                        divisions: 180,
                        onChanged: notifier.setLouverAnglePreview,
                        onChangeEnd: notifier.commitLouverAngle,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _AngleTick(degree: '0°', label: s.closedLabel),
                          _AngleTick(
                            degree: '90°',
                            label: s.balancedLabel,
                            centered: true,
                          ),
                          _AngleTick(
                            degree: '180°',
                            label: s.fullOpenLabel,
                            alignEnd: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _PresetAngleButton(
                            label: '${s.closedLabel} 0°',
                            selected: state.louverAngle.round() == 0,
                            onTap: () => notifier.commitLouverAngle(0),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PresetAngleButton(
                            label: '${s.balancedLabel} 90°',
                            selected: state.louverAngle.round() == 90,
                            onTap: () => notifier.commitLouverAngle(90),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _PresetAngleButton(
                            label: '${s.fullOpenLabel} 180°',
                            selected: state.louverAngle.round() == 180,
                            onTap: () => notifier.commitLouverAngle(180),
                          ),
                        ),
                      ],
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

class _ModeOptionCard extends StatelessWidget {
  const _ModeOptionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: selected ? colors.selectedModeBg : colors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? colors.primary : colors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.brandBadgeBg
                          : colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      icon,
                      size: 18,
                      color: selected
                          ? colors.brandBadgeFg
                          : colors.textSecondary,
                    ),
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(
                      Icons.check_circle,
                      size: 19,
                      color: colors.primary,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.38,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AngleTick extends StatelessWidget {
  const _AngleTick({
    required this.degree,
    required this.label,
    this.centered = false,
    this.alignEnd = false,
  });

  final String degree;
  final String label;
  final bool centered;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final alignment = centered
        ? CrossAxisAlignment.center
        : (alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start);

    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          degree,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: colors.textPrimary,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RegulationMetricTile extends StatelessWidget {
  const _RegulationMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.hint,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: colors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: colors.textPrimary,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 3),
            Text(
              hint!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.25,
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PresetAngleButton extends StatelessWidget {
  const _PresetAngleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        backgroundColor: selected ? colors.selectedModeBg : colors.surface,
        foregroundColor: selected ? colors.primary : colors.textPrimary,
        side: BorderSide(
          color: selected ? colors.primary : colors.border,
          width: selected ? 1.4 : 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    );
  }
}

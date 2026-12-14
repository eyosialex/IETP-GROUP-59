import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_strings.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_widgets.dart';
import 'logout_dialog.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _showEditIpDialog(
    BuildContext context,
    WidgetRef ref,
    AppStrings s,
    String currentIp,
  ) async {
    final updatedIp = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _EditIpDialog(
        title: s.deviceIpLabel,
        initialIp: currentIp,
        cancelLabel: s.cancel,
        saveLabel: s.save,
      ),
    );

    if (updatedIp != null && updatedIp.trim().isNotEmpty) {
      final ok = await ref
          .read(smartFacadeProvider.notifier)
          .updateDeviceIp(updatedIp);
      if (context.mounted) {
        final nextState = ref.read(smartFacadeProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? '${s.nodeMcuName} (${nextState.deviceIp}) — ${s.connected}'
                  : (nextState.lastError ?? s.offline),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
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
              s.settings,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              s.settingsSubtitle,
              style: TextStyle(
                fontSize: 13.5,
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                SectionMicroLabel(s.deviceConnection),
                const Spacer(),
                StatusPillBadge(
                  label: state.isReconnecting
                      ? s.reconnecting
                      : (state.isConnected ? s.connected : s.offline),
                  showDot: true,
                  muted: !state.isConnected && !state.isReconnecting,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.softMintBg,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          state.isConnected ? Icons.wifi : Icons.wifi_off,
                          size: 20,
                          color: state.isConnected
                              ? colors.primary
                              : colors.destructive,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.nodeMcuName,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${state.isConnected ? s.localWifiOnline : s.localWifiOffline} • ${state.deviceIp}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: s.deviceIpLabel,
                        onPressed: () =>
                            _showEditIpDialog(context, ref, s, state.deviceIp),
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: state.isReconnecting
                          ? null
                          : () async {
                              final ok = await notifier.reconnectDevice();
                              if (context.mounted) {
                                final nextState = ref.read(smartFacadeProvider);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? '${s.nodeMcuName} (${nextState.deviceIp}) — ${s.connected}'
                                          : (nextState.lastError ?? s.offline),
                                    ),
                                    duration: const Duration(seconds: 2),
                                  ),
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.textPrimary,
                        backgroundColor: state.isDark
                            ? colors.surfaceElevated
                            : colors.surface,
                        side: BorderSide(color: colors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: state.isReconnecting
                          ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.primary,
                              ),
                            )
                          : const Icon(Icons.refresh, size: 17),
                      label: Text(
                        state.isReconnecting
                            ? s.reconnecting
                            : s.reconnectDevice,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionMicroLabel(s.languageSection),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        s.appLanguage,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${s.selected}: ${state.language.label}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SegmentedPillTrack(
                    children: AppLanguage.values.map((lang) {
                      final active = state.language == lang;
                      return Expanded(
                        child: _SegmentButton(
                          label: lang.label,
                          selected: active,
                          onTap: () => notifier.setLanguage(lang),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionMicroLabel(s.appearance),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        s.themeMode,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${s.selected}: ${state.isDark ? s.darkShort : s.lightShort}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SegmentedPillTrack(
                    children: [
                      Expanded(
                        child: _SegmentButton(
                          icon: Icons.light_mode_outlined,
                          label: s.lightMode,
                          selected: !state.isDark,
                          onTap: () => notifier.setThemeMode(ThemeMode.light),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _SegmentButton(
                          icon: Icons.dark_mode_outlined,
                          label: s.darkMode,
                          selected: state.isDark,
                          onTap: () => notifier.setThemeMode(ThemeMode.dark),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SectionMicroLabel(s.about),
            const SizedBox(height: 8),
            SurfaceCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandWindowIcon(size: 26, borderRadius: 7),
                      const SizedBox(width: 10),
                      Text(
                        s.appName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      StatusPillBadge(label: s.versionTag),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.aboutDescription,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final confirmed = await showLogoutConfirmationDialog(context);
                  if (confirmed == true && context.mounted) {
                    notifier.logOut();
                    context.go('/login');
                  }
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: colors.surface,
                  foregroundColor: colors.destructive,
                  side: BorderSide(color: colors.destructiveBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: Text(
                  s.logOut,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedPillTrack extends StatelessWidget {
  const _SegmentedPillTrack({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark
            ? colors.surfaceElevated
            : colors.softMintBg.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: children),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: selected ? colors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15,
                  color: selected ? colors.onPrimary : colors.textSecondary,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? colors.onPrimary : colors.textSecondary,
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

class _EditIpDialog extends StatefulWidget {
  const _EditIpDialog({
    required this.title,
    required this.initialIp,
    required this.cancelLabel,
    required this.saveLabel,
  });

  final String title;
  final String initialIp;
  final String cancelLabel;
  final String saveLabel;

  @override
  State<_EditIpDialog> createState() => _EditIpDialogState();
}

class _EditIpDialogState extends State<_EditIpDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialIp);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.url,
        autofocus: true,
        decoration: const InputDecoration(
          hintText: '10.2.47.84:8000',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(widget.saveLabel),
        ),
      ],
    );
  }
}

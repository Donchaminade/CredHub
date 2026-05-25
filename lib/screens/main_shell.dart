import 'package:flutter/material.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/screens/credentials_tab.dart';
import 'package:moovmoney_refonte/screens/home_tab.dart';
import 'package:moovmoney_refonte/screens/settings_tab.dart';
import 'package:moovmoney_refonte/widgets/export/export_reminder_dialog.dart';
import 'package:provider/provider.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool _exportDialogScheduled = false;

  static const _tabs = [
    (icon: Icons.dashboard_rounded, label: 'Accueil'),
    (icon: Icons.key_rounded, label: 'Identifiants'),
    (icon: Icons.settings_rounded, label: 'Réglages'),
  ];

  void _scheduleExportReminderIfNeeded(AppState state) {
    if (!state.exportReminderPending || _exportDialogScheduled) return;
    _exportDialogScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await handleExportReminderIfNeeded(context);
      if (mounted) {
        context.read<AppState>().clearExportReminderPending();
        _exportDialogScheduled = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    _scheduleExportReminderIfNeeded(state);

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        minimum: const EdgeInsets.only(top: 12),
        child: IndexedStack(
          index: _index,
          children: const [
            HomeTab(),
            CredentialsTab(),
            SettingsTab(),
          ],
        ),
      ),
      floatingActionButton: _index == 1 ? const CredentialsFab() : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset > 0 ? bottomInset : 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: NavigationBar(
              selectedIndex: _index,
              height: 72,
              backgroundColor: AppTheme.cardDark,
              surfaceTintColor: Colors.transparent,
              indicatorColor: AppTheme.primary.withValues(alpha: 0.2),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final tab in _tabs)
                  NavigationDestination(
                    icon: Icon(tab.icon),
                    label: tab.label,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/screens/credential_detail_screen.dart';
import 'package:moovmoney_refonte/screens/credential_form_screen.dart';
import 'package:provider/provider.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';

class CredentialsTab extends StatefulWidget {
  const CredentialsTab({super.key});

  @override
  State<CredentialsTab> createState() => _CredentialsTabState();
}

class _CredentialsTabState extends State<CredentialsTab> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = state.vault.where((c) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return c.projectName.toLowerCase().contains(q) ||
          c.email.toLowerCase().contains(q) ||
          (c.url?.toLowerCase().contains(q) ?? false);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Identifiants',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ).animate().fadeIn().slideX(begin: -0.08),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Rechercher un projet, email...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => setState(() => _query = ''),
                        )
                      : null,
                ),
              ).animate().fadeIn(delay: 100.ms),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.key_off_rounded, size: 56, color: Colors.white.withValues(alpha: 0.25)),
                      const SizedBox(height: 12),
                      Text(
                        _query.isEmpty
                            ? 'Ajoutez votre premier identifiant'
                            : 'Aucun résultat',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _CredentialCard(
                      credential: item,
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => CredentialDetailScreen(credential: item),
                          ),
                        );
                      },
                    ).animate().fadeIn(delay: (index * 60).ms).slideY(begin: 0.08);
                  },
                ),
        ),
      ],
    );
  }
}

class _CredentialCard extends StatelessWidget {
  const _CredentialCard({required this.credential, required this.onTap});

  final Credential credential;
  final VoidCallback onTap;

  IconData get _platformIcon => switch (credential.platform) {
        PlatformType.mobile => Icons.phone_iphone_rounded,
        PlatformType.web => Icons.language_rounded,
        PlatformType.desktop => Icons.desktop_windows_rounded,
        PlatformType.other => Icons.devices_other_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: AppTheme.glassCard(),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_platformIcon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        credential.projectName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        credential.email,
                        style: const TextStyle(color: Colors.white54, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        credential.platformLabel,
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Icon(Icons.chevron_right_rounded, color: Colors.white38),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CredentialsFab extends StatelessWidget {
  const CredentialsFab({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CredentialFormScreen()),
        );
      },
      icon: const Icon(Icons.add_rounded),
      label: const Text('Ajouter'),
    );
  }
}

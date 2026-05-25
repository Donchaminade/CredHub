import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moovmoney_refonte/core/theme/app_theme.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:moovmoney_refonte/screens/credential_form_screen.dart';
import 'package:provider/provider.dart';

class CredentialDetailScreen extends StatelessWidget {
  const CredentialDetailScreen({super.key, required this.credential});

  final Credential credential;

  void _copy(BuildContext context, String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copié')),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer "${credential.projectName}" définitivement ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await context.read<AppState>().deleteCredential(credential.id);
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final current = state.vault.firstWhere(
      (c) => c.id == credential.id,
      orElse: () => credential,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(current.projectName),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CredentialFormScreen(credential: current),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _HeaderCard(credential: current),
          const SizedBox(height: 16),
          _DetailTile(
            label: 'Email',
            value: current.email,
            icon: Icons.email_outlined,
            onCopy: () => _copy(context, 'Email', current.email),
          ),
          _DetailTile(
            label: 'Mot de passe',
            value: current.password,
            icon: Icons.lock_outline_rounded,
            obscure: true,
            onCopy: () => _copy(context, 'Mot de passe', current.password),
          ),
          if (current.username != null && current.username!.isNotEmpty)
            _DetailTile(
              label: 'Nom d\'utilisateur',
              value: current.username!,
              icon: Icons.person_outline_rounded,
              onCopy: () => _copy(context, 'Utilisateur', current.username!),
            ),
          if (current.url != null && current.url!.isNotEmpty)
            _DetailTile(
              label: 'URL',
              value: current.url!,
              icon: Icons.link_rounded,
              onCopy: () => _copy(context, 'URL', current.url!),
            ),
          if (current.storageFolder != null && current.storageFolder!.isNotEmpty)
            _DetailTile(
              label: 'Dossier de stockage',
              value: current.storageFolder!,
              icon: Icons.folder_outlined,
              onCopy: () => _copy(context, 'Dossier', current.storageFolder!),
            ),
          if (current.notes != null && current.notes!.isNotEmpty)
            _DetailTile(
              label: 'Notes',
              value: current.notes!,
              icon: Icons.notes_rounded,
              multiline: true,
              onCopy: () => _copy(context, 'Notes', current.notes!),
            ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.credential});

  final Credential credential;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.glassCard().copyWith(
        gradient: LinearGradient(
          colors: [
            AppTheme.primary.withValues(alpha: 0.25),
            AppTheme.secondary.withValues(alpha: 0.15),
          ],
        ),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppTheme.primary.withValues(alpha: 0.2),
            child: Text(
              credential.projectName.isNotEmpty
                  ? credential.projectName[0].toUpperCase()
                  : '?',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primary),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            credential.projectName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(credential.platformLabel),
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatefulWidget {
  const _DetailTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onCopy,
    this.obscure = false,
    this.multiline = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onCopy;
  final bool obscure;
  final bool multiline;

  @override
  State<_DetailTile> createState() => _DetailTileState();
}

class _DetailTileState extends State<_DetailTile> {
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    final display = widget.obscure && !_visible ? '•' * widget.value.length.clamp(8, 16) : widget.value;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.glassCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.icon, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Text(widget.label, style: const TextStyle(color: Colors.white54, fontSize: 13)),
              const Spacer(),
              if (widget.obscure)
                IconButton(
                  icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  onPressed: () => setState(() => _visible = !_visible),
                ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: widget.onCopy,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            display,
            style: TextStyle(
              fontSize: widget.multiline ? 14 : 16,
              fontWeight: FontWeight.w600,
              height: widget.multiline ? 1.4 : null,
            ),
          ),
        ],
      ),
    );
  }
}

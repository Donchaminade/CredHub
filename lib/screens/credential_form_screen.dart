import 'package:flutter/material.dart';
import 'package:moovmoney_refonte/models/credential.dart';
import 'package:moovmoney_refonte/providers/app_state.dart';
import 'package:provider/provider.dart';

class CredentialFormScreen extends StatefulWidget {
  const CredentialFormScreen({super.key, this.credential});

  final Credential? credential;

  @override
  State<CredentialFormScreen> createState() => _CredentialFormScreenState();
}

class _CredentialFormScreenState extends State<CredentialFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _projectCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _folderCtrl;
  late final TextEditingController _notesCtrl;
  late PlatformType _platform;
  bool _obscurePassword = true;
  bool _saving = false;

  bool get _isEditing => widget.credential != null;

  @override
  void initState() {
    super.initState();
    final c = widget.credential;
    _projectCtrl = TextEditingController(text: c?.projectName ?? '');
    _emailCtrl = TextEditingController(text: c?.email ?? '');
    _passwordCtrl = TextEditingController(text: c?.password ?? '');
    _usernameCtrl = TextEditingController(text: c?.username ?? '');
    _urlCtrl = TextEditingController(text: c?.url ?? '');
    _folderCtrl = TextEditingController(text: c?.storageFolder ?? '');
    _notesCtrl = TextEditingController(text: c?.notes ?? '');
    _platform = c?.platform ?? PlatformType.web;
  }

  @override
  void dispose() {
    _projectCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _usernameCtrl.dispose();
    _urlCtrl.dispose();
    _folderCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final state = context.read<AppState>();
    final draft = Credential(
      id: widget.credential?.id ?? '',
      projectName: _projectCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      username: _usernameCtrl.text.trim().isEmpty ? null : _usernameCtrl.text.trim(),
      url: _urlCtrl.text.trim().isEmpty ? null : _urlCtrl.text.trim(),
      storageFolder: _folderCtrl.text.trim().isEmpty ? null : _folderCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      platform: _platform,
      createdAt: widget.credential?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    if (_isEditing) {
      await state.updateCredential(draft);
    } else {
      await state.addCredential(draft);
    }

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Modifier' : 'Nouvel identifiant'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _projectCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom du projet *',
                prefixIcon: Icon(Icons.work_outline_rounded),
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (v) => v == null || v.trim().isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: 14),
            Text('Plateforme', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<PlatformType>(
              segments: const [
                ButtonSegment(value: PlatformType.mobile, label: Text('Mobile'), icon: Icon(Icons.phone_iphone_rounded)),
                ButtonSegment(value: PlatformType.web, label: Text('Web'), icon: Icon(Icons.language_rounded)),
                ButtonSegment(value: PlatformType.desktop, label: Text('Desktop'), icon: Icon(Icons.desktop_windows_rounded)),
              ],
              selected: {_platform},
              onSelectionChanged: (s) => setState(() => _platform = s.first),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailCtrl,
              decoration: const InputDecoration(
                labelText: 'Email *',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (v) => v == null || v.trim().isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordCtrl,
              decoration: InputDecoration(
                labelText: 'Mot de passe *',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              obscureText: _obscurePassword,
              validator: (v) => v == null || v.isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _usernameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom d\'utilisateur',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _urlCtrl,
              decoration: const InputDecoration(
                labelText: 'URL / Lien',
                prefixIcon: Icon(Icons.link_rounded),
              ),
              keyboardType: TextInputType.url,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _folderCtrl,
              decoration: const InputDecoration(
                labelText: 'Dossier de stockage',
                prefixIcon: Icon(Icons.folder_outlined),
                hintText: 'Ex: Google Drive / Projets / Client X',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notes',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEditing ? 'Enregistrer' : 'Ajouter l\'identifiant'),
            ),
          ],
        ),
      ),
    );
  }
}

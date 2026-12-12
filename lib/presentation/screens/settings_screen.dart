import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/category_style.dart';
import '../../data/services/backup_service.dart';
import '../state/finance_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/dialogs.dart';
import 'manage_categories_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _editName(BuildContext context, FinanceController c) async {
    final name = await textDialog(
      context,
      title: 'Wallet name',
      initial: c.profileName,
    );
    if (name == null || !context.mounted) return;
    final error = await c.setProfileName(name);
    if (error != null && context.mounted) showMessage(context, error);
  }

  Future<void> _pickCurrency(BuildContext context, FinanceController c) async {
    final selected = await showDialog<Currency>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Currency'),
        children: [
          for (final cur in Currencies.all)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(cur),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(cur.symbol.trim(),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Expanded(child: Text('${cur.code} - ${cur.name}')),
                  if (cur.symbol == c.currencySymbol)
                    const Icon(Icons.check, size: 18),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;
    final error = await c.setCurrency(selected.symbol);
    if (error != null && context.mounted) showMessage(context, error);
  }

  Future<void> _backup(BuildContext context, FinanceController c) async {
    if (kIsWeb) {
      showMessage(context, 'Backup is available in the Android app.');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      final json = await c.exportBackup();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      await BackupService.shareJson(json, 'spendly_backup_$stamp.json');
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Backup failed: $e')));
    }
  }

  Future<void> _restore(BuildContext context, FinanceController c) async {
    if (kIsWeb) {
      showMessage(context, 'Restore is available in the Android app.');
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Restore backup?',
      message: 'This replaces ALL current transactions, categories and settings.',
      confirmLabel: 'Choose file',
    );
    if (!ok || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      final content = await BackupService.pickJson();
      if (content == null) return;
      final error = await c.importBackup(content);
      messenger.showSnackBar(
        SnackBar(content: Text(error ?? 'Backup restored successfully')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final currencyLabel = c.currencySymbol.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            AppCard(
              onTap: () => _editName(context, c),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: scheme.primary,
                    child: Icon(Icons.person, color: scheme.onPrimary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(c.profileName,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  Icon(Icons.edit_outlined, color: scheme.outline),
                ],
              ),
            ),
            const _SectionLabel('GENERAL'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.category,
                    color: const Color(0xFFF59E0B),
                    title: 'Manage Categories',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ManageCategoriesScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  _Tile(
                    icon: Icons.payments,
                    color: const Color(0xFFEAB308),
                    title: 'Currency',
                    trailing: Chip(label: Text(currencyLabel)),
                    onTap: () => _pickCurrency(context, c),
                  ),
                ],
              ),
            ),
            const _SectionLabel('APPEARANCE'),
            AppCard(
              padding: EdgeInsets.zero,
              child: _Tile(
                icon: Icons.dark_mode,
                color: const Color(0xFF8B5CF6),
                title: 'Dark Mode',
                trailing: Switch(
                  value: c.darkMode,
                  onChanged: (v) => c.setDarkMode(v),
                ),
                onTap: () => c.setDarkMode(!c.darkMode),
              ),
            ),
            const _SectionLabel('DATA MANAGEMENT'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _Tile(
                    icon: Icons.file_upload_outlined,
                    color: const Color(0xFF0EA5E9),
                    title: 'Backup Data',
                    subtitle: 'Save to JSON file',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _backup(context, c),
                  ),
                  const Divider(height: 1),
                  _Tile(
                    icon: Icons.file_download_outlined,
                    color: const Color(0xFF10B981),
                    title: 'Restore Data',
                    subtitle: 'Import from JSON file',
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _restore(context, c),
                  ),
                ],
              ),
            ),
            if (kIsWeb) ...[
              const SizedBox(height: 20),
              Text(
                'Web preview: sqflite is not available in the browser, so sample data '
                'is kept in memory. Run on an Android phone for real storage.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.trailing,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: trailing,
    );
  }
}

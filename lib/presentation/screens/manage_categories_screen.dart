import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/category_style.dart';
import '../../data/models/category.dart';
import '../../data/models/tx_type.dart';
import '../state/finance_controller.dart';
import '../widgets/category_avatar.dart';
import '../widgets/dialogs.dart';
import '../widgets/empty_state.dart';

class ManageCategoriesScreen extends StatefulWidget {
  const ManageCategoriesScreen({super.key});

  @override
  State<ManageCategoriesScreen> createState() => _ManageCategoriesScreenState();
}

class _ManageCategoriesScreenState extends State<ManageCategoriesScreen> {
  TxType _type = TxType.expense;

  Future<void> _openEditor({Category? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CategoryEditor(type: _type, existing: existing),
    );
  }

  Future<void> _delete(FinanceController c, Category category) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete "${category.name}"?',
      message:
          'Its transactions will be moved to "${_type == TxType.expense ? 'Other' : 'Other Income'}".',
    );
    if (!ok || category.id == null || !mounted) return;
    final error = await c.deleteCategory(category.id!);
    if (error != null && mounted) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final items = c.categoriesOf(_type);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage Categories')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('New category'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SegmentedButton<TxType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: TxType.expense, label: Text('Expense')),
                  ButtonSegment(value: TxType.income, label: Text('Income')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? const EmptyState(
                      icon: Icons.category_outlined,
                      message: 'No categories yet.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final cat = items[i];
                        return Container(
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: scheme.outlineVariant.withValues(alpha: 0.5),
                            ),
                          ),
                          child: ListTile(
                            leading: CategoryAvatar(category: cat, size: 40),
                            title: Text(cat.name,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: cat.isFallback ? const Text('Default') : null,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _openEditor(existing: cat),
                                ),
                                if (!cat.isFallback)
                                  IconButton(
                                    tooltip: 'Delete',
                                    icon: Icon(Icons.delete_outline, color: scheme.error),
                                    onPressed: () => _delete(c, cat),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryEditor extends StatefulWidget {
  const _CategoryEditor({required this.type, this.existing});

  final TxType type;
  final Category? existing;

  @override
  State<_CategoryEditor> createState() => _CategoryEditorState();
}

class _CategoryEditorState extends State<_CategoryEditor> {
  late final TextEditingController _name;
  late String _iconKey;
  late int _color;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _iconKey = e?.iconKey ?? CategoryStyle.icons.keys.first;
    _color = e?.colorValue ?? CategoryStyle.colors.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final e = widget.existing;
    final category = Category(
      id: e?.id,
      name: _name.text.trim(),
      iconKey: _iconKey,
      colorValue: _color,
      type: e?.type ?? widget.type,
      budgetLimit: e?.budgetLimit ?? 0,
      isFallback: e?.isFallback ?? false,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await context.read<FinanceController>().saveCategory(category);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isEditing = widget.existing != null;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isEditing ? 'Edit category' : 'New category',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          TextField(
            controller: _name,
            maxLength: 24,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: 'Name', errorText: _error),
          ),
          const SizedBox(height: 8),
          const Text('Icon', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final entry in CategoryStyle.icons.entries)
                InkWell(
                  onTap: () => setState(() => _iconKey = entry.key),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: _iconKey == entry.key
                          ? Color(_color).withValues(alpha: 0.2)
                          : scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _iconKey == entry.key ? Color(_color) : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(entry.value,
                        color: _iconKey == entry.key ? Color(_color) : scheme.onSurfaceVariant),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Colour', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final value in CategoryStyle.colors)
                InkWell(
                  onTap: () => setState(() => _color = value),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(value),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == value ? scheme.onSurface : Colors.transparent,
                        width: 3,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(isEditing ? 'Save changes' : 'Add category'),
          ),
        ],
      ),
    );
  }
}

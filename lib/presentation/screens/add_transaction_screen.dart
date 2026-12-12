import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/money_transaction.dart';
import '../../data/models/tx_type.dart';
import '../../domain/validators.dart';
import '../state/finance_controller.dart';
import '../widgets/dialogs.dart';

class AddTransactionScreen extends StatefulWidget {
  const AddTransactionScreen({
    super.key,
    this.existing,
    this.initialType = TxType.expense,
  });

  final MoneyTransaction? existing;
  final TxType initialType;

  static Future<void> open(
    BuildContext context, {
    MoneyTransaction? existing,
    TxType initialType = TxType.expense,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AddTransactionScreen(existing: existing, initialType: initialType),
      ),
    );
  }

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _name;
  late final TextEditingController _note;
  late TxType _type;
  late DateTime _date;
  int? _categoryId;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? widget.initialType;
    _date = e?.date ?? DateTime.now();
    _categoryId = e?.categoryId;
    _amount = TextEditingController(
      text: e == null ? '' : e.amount.toStringAsFixed(2),
    );
    _name = TextEditingController(text: e?.title ?? '');
    _note = TextEditingController(text: e?.note ?? '');
  }

  @override
  void dispose() {
    _amount.dispose();
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final controller = context.read<FinanceController>();
    final categories = controller.categoriesOf(_type);
    final categoryId = _categoryId != null &&
            categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    if (categoryId == null) {
      showMessage(context, 'Pick a category');
      return;
    }

    final parsedAmount = Validators.parseAmount(_amount.text);
    if (parsedAmount == null || parsedAmount <= 0) {
      showMessage(context, 'Enter a valid amount');
      return;
    }

    setState(() => _saving = true);
    final transaction = MoneyTransaction(
      id: widget.existing?.id,
      title: _name.text.trim(),
      note: _note.text.trim(),
      amount: Validators.roundMoney(parsedAmount),
      type: _type,
      categoryId: categoryId,
      date: _date,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    final error = await controller.saveTransaction(transaction);
    if (!mounted) return;
    if (error != null) {
      setState(() => _saving = false);
      showMessage(context, error);
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final categories = controller.categoriesOf(_type);
    final selectedId = categories.any((c) => c.id == _categoryId)
        ? _categoryId
        : (categories.isNotEmpty ? categories.first.id : null);
    final isExpense = _type == TxType.expense;
    final title = _isEditing
        ? 'Edit Transaction'
        : (isExpense ? 'Add Expense' : 'Add Income');
    final buttonLabel =
        _isEditing ? 'Save Changes' : (isExpense ? 'Add Expense' : 'Add Income');

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              SegmentedButton<TxType>(
                segments: const [
                  ButtonSegment(
                    value: TxType.expense,
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                  ButtonSegment(
                    value: TxType.income,
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (s) {
                  if (s.isEmpty) return;
                  setState(() {
                    _type = s.first;
                    _categoryId = null;
                  });
                },
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Amount',
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ),
              TextFormField(
                controller: _amount,
                textAlign: TextAlign.center,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w700,
                  color: isExpense ? AppColors.expense : AppColors.income,
                ),
                decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  prefixText: controller.currencySymbol,
                  prefixStyle: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    color: scheme.outline,
                  ),
                  hintText: '0.00',
                  hintStyle: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    color: scheme.outlineVariant,
                  ),
                ),
                validator: Validators.amountField,
              ),
              const Divider(height: 28),
              _label('Name'),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 60,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.edit_note),
                  hintText: 'e.g. Lunch, Uber, Groceries',
                  counterText: '',
                ),
                validator: Validators.titleField,
              ),
              const SizedBox(height: 16),
              _label('Description (Optional)'),
              TextFormField(
                controller: _note,
                maxLines: 3,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Add a note...'),
              ),
              const SizedBox(height: 8),
              _label('Date'),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(Fmt.formDate(_date))),
                      Icon(Icons.chevron_right, color: scheme.outline),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _label('Category'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in categories)
                    ChoiceChip(
                      avatar: Icon(
                        c.icon,
                        size: 18,
                        color: selectedId == c.id ? scheme.onPrimary : c.color,
                      ),
                      label: Text(c.name),
                      showCheckmark: false,
                      selected: selectedId == c.id,
                      selectedColor: scheme.primary,
                      labelStyle: TextStyle(
                        color: selectedId == c.id
                            ? scheme.onPrimary
                            : scheme.onSurface,
                      ),
                      onSelected: (_) => setState(() => _categoryId = c.id),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(_isEditing ? Icons.check : Icons.add_circle_outline),
                label: Text(buttonLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
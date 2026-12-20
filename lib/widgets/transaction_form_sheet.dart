import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icon_catalog.dart';

class TransactionFormSheet extends StatefulWidget {
  const TransactionFormSheet({super.key, this.existing});

  final TransactionItem? existing;

  static Future<void> show(BuildContext context, {TransactionItem? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionFormSheet(existing: existing),
    );
  }

  @override
  State<TransactionFormSheet> createState() => _TransactionFormSheetState();
}

class _TransactionFormSheetState extends State<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  late TransactionType _type;
  late DateTime _date;
  String? _categoryId;
  bool _submitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _type = ex.type;
      _date = Formatters.parseDate(ex.date);
      _categoryId = ex.categoryId;
      _amountCtrl.text = ex.amount == ex.amount.truncateToDouble()
          ? ex.amount.toInt().toString()
          : ex.amount.toString();
      _noteCtrl.text = ex.note;
    } else {
      _type = TransactionType.expense;
      _date = DateTime.now();
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'เลือกวันที่',
      cancelText: 'ยกเลิก',
      confirmText: 'ตกลง',
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final categories = provider.activeCategoriesByType(_type);
    final selectedCatId = (_categoryId != null &&
            categories.any((c) => c.id == _categoryId))
        ? _categoryId!
        : (categories.isNotEmpty ? categories.first.id : '');

    if (selectedCatId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาสร้างหมวดหมู่ก่อนบันทึกรายการ')),
      );
      return;
    }

    final amount = double.parse(_amountCtrl.text.replaceAll(',', '').trim());
    setState(() => _submitting = true);
    try {
      if (_isEditing) {
        final ex = widget.existing!;
        await provider.updateTransaction(TransactionItem(
          id: ex.id,
          date: Formatters.dateKey(_date),
          type: _type,
          amount: amount,
          categoryId: selectedCatId,
          note: _noteCtrl.text.trim(),
          createdAt: ex.createdAt,
        ));
      } else {
        await provider.addTransaction(
          date: _date,
          type: _type,
          amount: amount,
          categoryId: selectedCatId,
          note: _noteCtrl.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'แก้ไขรายการเรียบร้อย'
                : (provider.isDemoMode
                    ? 'บันทึกรายการเรียบร้อย (โหมดตัวอย่าง)'
                    : 'บันทึกลง Google Sheets เรียบร้อย'),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _delete() async {
    final ex = widget.existing;
    if (ex == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ลบรายการนี้?'),
        content: Text('ต้องการลบรายการ ${Formatters.currency(ex.amount)} ออกจาก Google Sheets ใช่ไหมครับ'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerColor),
            child: const Text('ลบรายการ'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _submitting = true);
    try {
      await context.read<AppProvider>().deleteTransaction(ex.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ลบรายการเรียบร้อย')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ลบไม่สำเร็จ: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<AppProvider>();
    final categories = provider.activeCategoriesByType(_type);
    final effectiveCatId = (_categoryId != null &&
            categories.any((c) => c.id == _categoryId))
        ? _categoryId
        : (categories.isNotEmpty ? categories.first.id : null);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final typeColor = _type == TransactionType.income
        ? AppTheme.income(context)
        : AppTheme.expense(context);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    _isEditing ? 'แก้ไขรายการ' : 'บันทึกรายการใหม่',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  if (_isEditing)
                    IconButton(
                      onPressed: _submitting ? null : _delete,
                      icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.dangerColor),
                      tooltip: 'ลบรายการ',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('รายจ่าย'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('รายรับ'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 18),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (set) {
                  setState(() {
                    _type = set.first;
                    _categoryId = null;
                  });
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return typeColor.withValues(alpha: 0.16);
                    }
                    return null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return typeColor;
                    }
                    return null;
                  }),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                autofocus: !_isEditing,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: typeColor,
                ),
                decoration: InputDecoration(
                  labelText: 'จำนวนเงิน (บาท)',
                  prefixText: '฿ ',
                  prefixStyle: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: typeColor,
                  ),
                ),
                validator: (value) {
                  final parsed = double.tryParse((value ?? '').replaceAll(',', '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'กรุณากรอกจำนวนเงินที่มากกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text(
                'หมวดหมู่',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              if (categories.isEmpty)
                Text(
                  'ยังไม่มีหมวดหมู่สำหรับ${_type.labelThai}',
                  style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((cat) {
                    final selected = cat.id == effectiveCatId;
                    final color = Formatters.colorFromHex(cat.color);
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => setState(() => _categoryId = cat.id),
                      avatar: Icon(
                        IconCatalog.get(cat.icon),
                        size: 16,
                        color: selected ? color : cs.onSurfaceVariant,
                      ),
                      label: Text(cat.name),
                      selectedColor: color.withValues(alpha: 0.18),
                      side: BorderSide(
                        color: selected ? color : cs.outlineVariant.withValues(alpha: 0.6),
                      ),
                      labelStyle: TextStyle(
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? color : cs.onSurface,
                        fontSize: 13,
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'วันที่',
                          prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          Formatters.thaiDateLabel(Formatters.dateKey(_date)),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteCtrl,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'บันทึกเพิ่มเติม (ไม่บังคับ)',
                  prefixIcon: Icon(Icons.notes_rounded, size: 20),
                  hintText: 'เช่น ข้าวกลางวัน, ค่ารถไฟฟ้า',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                      )
                    : Text(
                        _isEditing ? 'บันทึกการแก้ไข' : 'บันทึกรายการ',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icon_catalog.dart';

class BudgetFormSheet extends StatefulWidget {
  const BudgetFormSheet({super.key, this.existing, this.initialCategoryId});

  final BudgetItem? existing;
  final String? initialCategoryId;

  static Future<void> show(
    BuildContext context, {
    BudgetItem? existing,
    String? initialCategoryId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BudgetFormSheet(
        existing: existing,
        initialCategoryId: initialCategoryId,
      ),
    );
  }

  @override
  State<BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends State<BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _limitCtrl = TextEditingController();
  String? _categoryId;
  bool _submitting = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existing;
    if (ex != null) {
      _categoryId = ex.categoryId;
      _limitCtrl.text = ex.monthlyLimit == ex.monthlyLimit.truncateToDouble()
          ? ex.monthlyLimit.toInt().toString()
          : ex.monthlyLimit.toString();
    } else {
      _categoryId = widget.initialCategoryId;
    }
  }

  @override
  void dispose() {
    _limitCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final expenseCats = provider.activeCategoriesByType(
      TransactionType.expense,
    );
    final selectedCatId = (_categoryId != null && _categoryId!.isNotEmpty)
        ? _categoryId!
        : (expenseCats.isNotEmpty ? expenseCats.first.id : '');

    if (selectedCatId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('กรุณาสร้างหมวดหมู่รายจ่ายก่อนตั้งงบประมาณ'),
        ),
      );
      return;
    }

    final limit = double.parse(_limitCtrl.text.replaceAll(',', '').trim());
    setState(() => _submitting = true);
    try {
      await provider.upsertBudget(
        categoryId: selectedCatId,
        monthlyLimit: limit,
        month: provider.selectedMonthKey,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('บันทึกงบประมาณเรียบร้อย')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _delete() async {
    final ex = widget.existing;
    if (ex == null) return;
    setState(() => _submitting = true);
    try {
      await context.read<AppProvider>().deleteBudget(ex.id);
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('ลบงบประมาณเรียบร้อย')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $e')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final provider = context.watch<AppProvider>();
    final expenseCats = provider.activeCategoriesByType(
      TransactionType.expense,
    );
    final effectiveCatId =
        (_categoryId != null && expenseCats.any((c) => c.id == _categoryId))
        ? _categoryId
        : (expenseCats.isNotEmpty ? expenseCats.first.id : null);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isEditing ? 'แก้ไขงบประมาณ' : 'ตั้งงบประมาณต่อหมวด',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'ประจำเดือน ${Formatters.thaiMonthYear(provider.selectedMonth)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isEditing && !widget.existing!.isInherited)
                    IconButton(
                      onPressed: _submitting ? null : _delete,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.dangerColor,
                      ),
                      tooltip: 'ลบงบประมาณ',
                    ),
                ],
              ),
              if (widget.existing?.isInherited == true) ...[
                const SizedBox(height: 8),
                Text(
                  'งบนี้สืบทอดจาก ${widget.existing!.month} การบันทึกจะเริ่มใช้ค่าใหม่ตั้งแต่เดือนนี้',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'หมวดหมู่รายจ่าย',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: expenseCats.map((cat) {
                  final selected = cat.id == effectiveCatId;
                  final color = Formatters.colorFromHex(cat.color);
                  return ChoiceChip(
                    selected: selected,
                    onSelected: _isEditing
                        ? null
                        : (_) => setState(() => _categoryId = cat.id),
                    avatar: Icon(
                      IconCatalog.get(cat.icon),
                      size: 16,
                      color: selected ? color : cs.onSurfaceVariant,
                    ),
                    label: Text(cat.name),
                    selectedColor: color.withValues(alpha: 0.18),
                    side: BorderSide(
                      color: selected
                          ? color
                          : cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _limitCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  labelText: 'งบประมาณต่อเดือน (บาท)',
                  prefixText: '฿ ',
                ),
                validator: (value) {
                  final parsed = double.tryParse(
                    (value ?? '').replaceAll(',', '').trim(),
                  );
                  if (parsed == null || parsed <= 0) {
                    return 'กรุณากรอกงบประมาณที่มากกว่า 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Text(
                'งบนี้ใช้ต่อเนื่องตั้งแต่เดือนนี้ การแก้ไขจะไม่เปลี่ยนเดือนก่อนหน้า\nระบบจะเตือนสีเหลืองเมื่อใช้ถึง ${provider.warningThreshold}% และเตือนสีแดงเมื่อครบ 100%',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'บันทึกงบประมาณ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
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

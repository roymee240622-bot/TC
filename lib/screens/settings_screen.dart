import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.select<
      AppProvider,
      ({ThemeMode themeMode, int warningThreshold, String scriptUrl})
    >(
      (provider) => (
        themeMode: provider.themeMode,
        warningThreshold: provider.warningThreshold,
        scriptUrl: provider.scriptUrl,
      ),
    );
    final provider = context.read<AppProvider>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('ตั้งค่า')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          // Appearance
          _SectionTitle(label: 'หน้าตาแอป (Theme)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('ตามระบบ'),
                    icon: Icon(Icons.brightness_auto_rounded, size: 17),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('สว่าง'),
                    icon: Icon(Icons.light_mode_rounded, size: 17),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('มืด'),
                    icon: Icon(Icons.dark_mode_rounded, size: 17),
                  ),
                ],
                selected: {provider.themeMode},
                onSelectionChanged: (set) => provider.setThemeMode(set.first),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Budget Warning Threshold
          _SectionTitle(label: 'การแจ้งเตือนงบประมาณ'),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'เตือนสีเหลืองเมื่อใช้งบถึง',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.warningColor.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${provider.warningThreshold}%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.warningColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: provider.warningThreshold.toDouble(),
                    min: 50,
                    max: 95,
                    divisions: 9,
                    label: '${provider.warningThreshold}%',
                    onChanged: (v) => provider.setWarningThreshold(v.round()),
                  ),
                  Text(
                    'และจะเปลี่ยนเป็นสีแดงเมื่อใช้ครบ 100% หรือเกินงบประมาณ',
                    style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Advanced
          const _SectionTitle(label: 'ขั้นสูง'),
          Card(
            child: ExpansionTile(
              leading: Icon(Icons.table_chart_rounded, color: cs.primary),
              title: const Text('Google Sheets'),
              subtitle: Text(
                provider.hasScriptUrl
                    ? 'บันทึก URL แล้ว'
                    : 'ยังไม่ได้ตั้งค่า URL',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
              initiallyExpanded: false,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                _GoogleSheetsConnectionControls(
                  scriptUrl: provider.scriptUrl,
                  hasScriptUrl: provider.hasScriptUrl,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // About
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline_rounded, color: cs.primary),
              title: const Text(
                'แอพรายรับ-รายจ่าย (Google Sheets)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'เวอร์ชัน 1.0.0 • เชื่อมต่อออนไลน์โดยตรงกับ Google Sheets ผ่าน Apps Script',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleSheetsConnectionControls extends StatefulWidget {
  const _GoogleSheetsConnectionControls({
    required this.scriptUrl,
    required this.hasScriptUrl,
  });

  final String scriptUrl;
  final bool hasScriptUrl;

  @override
  State<_GoogleSheetsConnectionControls> createState() =>
      _GoogleSheetsConnectionControlsState();
}

class _GoogleSheetsConnectionControlsState
    extends State<_GoogleSheetsConnectionControls> {
  late final TextEditingController _urlController;
  bool _testing = false;
  bool _saving = false;
  String? _statusMessage;
  bool _statusOk = false;

  bool get _busy => _testing || _saving;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.scriptUrl);
  }

  @override
  void didUpdateWidget(covariant _GoogleSheetsConnectionControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scriptUrl != widget.scriptUrl) {
      _urlController.value = TextEditingValue(
        text: widget.scriptUrl,
        selection: TextSelection.collapsed(offset: widget.scriptUrl.length),
      );
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _statusMessage = null;
    });
    try {
      final message = await context.read<AppProvider>().testConnection(
        _urlController.text,
      );
      if (!mounted) return;
      setState(() {
        _statusOk = true;
        _statusMessage = message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusOk = false;
        _statusMessage = error.toString();
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _saveUrl() async {
    setState(() {
      _saving = true;
      _statusMessage = null;
    });
    try {
      final provider = context.read<AppProvider>();
      await provider.saveScriptUrlAndLoad(_urlController.text);
      if (!mounted) return;
      final errorMessage = provider.errorMessage;
      setState(() {
        _statusOk = errorMessage == null;
        _statusMessage = errorMessage ?? 'บันทึก URL แล้ว';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusOk = false;
        _statusMessage = error.toString();
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _disconnect() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ยกเลิกการเชื่อมต่อ Google Sheets?'),
        content: const Text('แอปจะหยุดใช้ชีตที่บันทึกไว้นี้'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('กลับ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ยกเลิกการเชื่อมต่อ'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    try {
      await context.read<AppProvider>().clearScriptUrl();
      if (!mounted) return;
      _urlController.clear();
      setState(() {
        _statusOk = true;
        _statusMessage = 'ยกเลิกการเชื่อมต่อแล้ว';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusOk = false;
        _statusMessage = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Google Apps Script Web App URL',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          maxLines: 2,
          minLines: 1,
          decoration: const InputDecoration(
            hintText: 'https://script.google.com/macros/s/.../exec',
            prefixIcon: Icon(Icons.link_rounded),
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _statusOk
                  ? AppTheme.incomeColor.withValues(alpha: 0.12)
                  : (isDark ? AppTheme.dangerBgDark : AppTheme.dangerBgLight),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  _statusOk
                      ? Icons.check_circle_outline_rounded
                      : Icons.error_outline_rounded,
                  color: _statusOk
                      ? AppTheme.income(context)
                      : AppTheme.dangerColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _statusMessage!,
                    style: TextStyle(
                      fontSize: 13,
                      color: _statusOk
                          ? AppTheme.income(context)
                          : AppTheme.dangerColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _testConnection,
                icon: _testing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.wifi_tethering_rounded, size: 18),
                label: const Text('ทดสอบเชื่อมต่อ'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : _saveUrl,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: const Text('บันทึก URL'),
              ),
            ),
          ],
        ),
        if (widget.hasScriptUrl) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _disconnect,
            icon: const Icon(Icons.link_off_rounded, size: 18),
            label: const Text('ยกเลิกการเชื่อมต่อชีทนี้'),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

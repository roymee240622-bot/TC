import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    context.select<AppProvider, ({ThemeMode themeMode, int warningThreshold})>(
      (provider) => (
        themeMode: provider.themeMode,
        warningThreshold: provider.warningThreshold,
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

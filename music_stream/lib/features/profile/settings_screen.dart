import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../providers/download_provider.dart';
import '../../services/storage/hive_service.dart';
import '../../shared/widgets/aura_background.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late String _quality =
      HiveService.instance.getSetting(AppConstants.keyAudioQuality, 'High');
  bool _wifiOnly = true;
  bool _gaplessPlayback = true;
  bool _normalizeVolume = false;

  @override
  Widget build(BuildContext context) {
    final storage = ref.watch(storageUsedProvider).valueOrNull ?? 0;

    return AuraBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Settings'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 60),
          children: [
            _Group('Playback', [
              _Switch(
                label: 'Gapless playback',
                value: _gaplessPlayback,
                onChanged: (v) => setState(() => _gaplessPlayback = v),
              ),
              _Switch(
                label: 'Normalize volume',
                value: _normalizeVolume,
                onChanged: (v) => setState(() => _normalizeVolume = v),
              ),
              _Picker(
                label: 'Audio quality',
                value: _quality,
                options: const ['Low', 'Normal', 'High', 'Lossless'],
                onChanged: (v) {
                  setState(() => _quality = v);
                  HiveService.instance
                      .setSetting(AppConstants.keyAudioQuality, v);
                },
              ),
            ]),
            _Group('Downloads', [
              _Switch(
                label: 'Download over Wi-Fi only',
                value: _wifiOnly,
                onChanged: (v) => setState(() => _wifiOnly = v),
              ),
              ListTile(
                title: Text('Storage used', style: AppTextStyles.body),
                trailing: Text(Formatters.fileSize(storage),
                    style: AppTextStyles.cardSubtitle),
              ),
            ]),
            _Group('Storage & cache', [
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined,
                    color: AppColors.textSecondary),
                title: Text('Clear cache', style: AppTextStyles.body),
                subtitle: Text('Recently played & search history',
                    style: AppTextStyles.caption),
                onTap: () async {
                  await HiveService.instance.clearCache();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cache cleared')),
                    );
                  }
                },
              ),
            ]),
            _Group('About', [
              ListTile(
                title: Text('Backend URL', style: AppTextStyles.body),
                subtitle: Text(AppConstants.baseUrl,
                    style: AppTextStyles.caption),
              ),
              ListTile(
                title: Text('Version', style: AppTextStyles.body),
                trailing: Text('1.0.0', style: AppTextStyles.cardSubtitle),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Text(title,
              style: AppTextStyles.cardSubtitle
                  .copyWith(color: AppColors.primary)),
        ),
        ...children,
      ],
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(label, style: AppTextStyles.body),
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
    );
  }
}

class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label, style: AppTextStyles.body),
      trailing: DropdownButton<String>(
        value: value,
        dropdownColor: AppColors.surfaceHigh,
        underline: const SizedBox.shrink(),
        style: AppTextStyles.cardSubtitle,
        items: options
            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
            .toList(),
        onChanged: (v) => v == null ? null : onChanged(v),
      ),
    );
  }
}

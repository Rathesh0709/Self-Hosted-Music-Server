import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../providers/playlist_provider.dart';
import '../../../router/app_routes.dart';
import 'playlist_import_service.dart';

enum _Platform { spotify, ytMusic, unknown }

_Platform _detect(String url) {
  final u = url.toLowerCase();
  if (u.contains('open.spotify.com') || u.startsWith('spotify:')) {
    return _Platform.spotify;
  }
  if (u.contains('music.youtube.com') ||
      u.contains('youtube.com/playlist') ||
      u.contains('youtu.be') ||
      u.contains('list=')) {
    return _Platform.ytMusic;
  }
  return _Platform.unknown;
}

/// Opens the import-playlist bottom sheet.
Future<void> showPlaylistImportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _PlaylistImportSheet(),
  );
}

class _PlaylistImportSheet extends ConsumerStatefulWidget {
  const _PlaylistImportSheet();

  @override
  ConsumerState<_PlaylistImportSheet> createState() =>
      _PlaylistImportSheetState();
}

class _PlaylistImportSheetState extends ConsumerState<_PlaylistImportSheet> {
  final _controller = TextEditingController();
  _Platform _platform = _Platform.unknown;
  bool _importing = false;
  String _status = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final p = _detect(_controller.text.trim());
      if (p != _platform) setState(() => _platform = p);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final url = _controller.text.trim();
    final platform = _detect(url);
    if (url.isEmpty || platform == _Platform.unknown) {
      setState(() => _error = 'Paste a Spotify or YouTube Music playlist link.');
      return;
    }

    setState(() {
      _importing = true;
      _error = null;
      _status = 'Fetching playlist…';
    });

    try {
      final service = ref.read(playlistImportServiceProvider);
      final result = platform == _Platform.spotify
          ? await service.importFromSpotify(url)
          : await service.importFromYTMusic(url);

      if (result.tracks.isEmpty) {
        setState(() {
          _importing = false;
          _error = 'No tracks found in that playlist.';
        });
        return;
      }

      setState(() =>
          _status = 'Matched ${result.matched} of ${result.total} songs…');

      final pl = await ref
          .read(playlistsProvider.notifier)
          .create(result.name, tracks: result.tracks);

      if (!mounted) return;
      Navigator.pop(context);
      context.push(AppRoutes.playlist(pl.id));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.textSecondary.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Text('Import playlist', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 4),
          Text(
            'Paste a Spotify or YouTube Music playlist link.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            enabled: !_importing,
            autofocus: true,
            style: const TextStyle(color: AppColors.textPrimary),
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              hintText: 'https://open.spotify.com/playlist/…',
              hintStyle: const TextStyle(color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: _PlatformIcon(platform: _platform),
              suffixIcon: IconButton(
                icon: const Icon(Icons.paste_rounded,
                    color: AppColors.textSecondary),
                tooltip: 'Paste',
                onPressed: _importing
                    ? null
                    : () async {
                        final data =
                            await Clipboard.getData(Clipboard.kTextPlain);
                        if (data?.text != null) {
                          _controller.text = data!.text!.trim();
                        }
                      },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_platform != _Platform.unknown) ...[
            const SizedBox(height: 10),
            _PlatformLabel(platform: _platform),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.error)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _importing ? null : _import,
              icon: _importing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(_importing
                  ? (_status.isEmpty ? 'Importing…' : _status)
                  : 'Import'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlatformIcon extends StatelessWidget {
  const _PlatformIcon({required this.platform});
  final _Platform platform;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (platform) {
      _Platform.spotify => (Icons.music_note_rounded, const Color(0xFF1DB954)),
      _Platform.ytMusic => (Icons.smart_display_rounded, const Color(0xFFFF0000)),
      _Platform.unknown => (Icons.link_rounded, AppColors.textSecondary),
    };
    return Icon(icon, color: color);
  }
}

class _PlatformLabel extends StatelessWidget {
  const _PlatformLabel({required this.platform});
  final _Platform platform;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (platform) {
      _Platform.spotify => ('Spotify', const Color(0xFF1DB954)),
      _Platform.ytMusic => ('YouTube Music', const Color(0xFFFF0000)),
      _Platform.unknown => ('', AppColors.textSecondary),
    };
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text('Detected: $label', style: AppTextStyles.caption),
      ],
    );
  }
}

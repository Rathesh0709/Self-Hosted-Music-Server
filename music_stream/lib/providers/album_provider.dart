import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/album.dart';
import 'core_providers.dart';

/// Full album detail with track list (`GET /album/:id`).
final albumProvider =
    FutureProvider.autoDispose.family<Album, String>((ref, id) async {
  return ref.watch(albumRepositoryProvider).getAlbum(id);
});

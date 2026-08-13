import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/repository_providers.dart';
import '../../domain/entities/entities.dart';

part 'detail_providers.g.dart';

/// Watches a single product by [id], for the Detail screen.
///
/// Emits `null` both while the id does not (yet) exist and once it has been
/// soft-deleted, so the screen can show a single "not found" state for
/// either case without distinguishing them.
@riverpod
Stream<ProductItem?> watchProductById(Ref ref, String id) async* {
  final repository = await ref.watch(productItemsRepositoryProvider.future);
  yield* repository.watchById(id);
}

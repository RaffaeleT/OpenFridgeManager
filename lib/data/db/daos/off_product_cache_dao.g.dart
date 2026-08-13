// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'off_product_cache_dao.dart';

// ignore_for_file: type=lint
mixin _$OffProductCacheDaoMixin on DatabaseAccessor<AppDatabase> {
  $OffProductCacheTable get offProductCache => attachedDatabase.offProductCache;
  OffProductCacheDaoManager get managers => OffProductCacheDaoManager(this);
}

class OffProductCacheDaoManager {
  final _$OffProductCacheDaoMixin _db;
  OffProductCacheDaoManager(this._db);
  $$OffProductCacheTableTableManager get offProductCache =>
      $$OffProductCacheTableTableManager(
        _db.attachedDatabase,
        _db.offProductCache,
      );
}

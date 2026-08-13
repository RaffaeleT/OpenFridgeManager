// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'product_items_dao.dart';

// ignore_for_file: type=lint
mixin _$ProductItemsDaoMixin on DatabaseAccessor<AppDatabase> {
  $CategoriesTable get categories => attachedDatabase.categories;
  $LocationsTable get locations => attachedDatabase.locations;
  $ProductItemsTable get productItems => attachedDatabase.productItems;
  ProductItemsDaoManager get managers => ProductItemsDaoManager(this);
}

class ProductItemsDaoManager {
  final _$ProductItemsDaoMixin _db;
  ProductItemsDaoManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$LocationsTableTableManager get locations =>
      $$LocationsTableTableManager(_db.attachedDatabase, _db.locations);
  $$ProductItemsTableTableManager get productItems =>
      $$ProductItemsTableTableManager(_db.attachedDatabase, _db.productItems);
}

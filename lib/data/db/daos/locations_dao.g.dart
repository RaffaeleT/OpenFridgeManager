// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'locations_dao.dart';

// ignore_for_file: type=lint
mixin _$LocationsDaoMixin on DatabaseAccessor<AppDatabase> {
  $LocationsTable get locations => attachedDatabase.locations;
  $CategoriesTable get categories => attachedDatabase.categories;
  $ProductItemsTable get productItems => attachedDatabase.productItems;
  LocationsDaoManager get managers => LocationsDaoManager(this);
}

class LocationsDaoManager {
  final _$LocationsDaoMixin _db;
  LocationsDaoManager(this._db);
  $$LocationsTableTableManager get locations =>
      $$LocationsTableTableManager(_db.attachedDatabase, _db.locations);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$ProductItemsTableTableManager get productItems =>
      $$ProductItemsTableTableManager(_db.attachedDatabase, _db.productItems);
}

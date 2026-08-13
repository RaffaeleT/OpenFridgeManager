// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'status_rules_dao.dart';

// ignore_for_file: type=lint
mixin _$StatusRulesDaoMixin on DatabaseAccessor<AppDatabase> {
  $StatusRulesTable get statusRules => attachedDatabase.statusRules;
  StatusRulesDaoManager get managers => StatusRulesDaoManager(this);
}

class StatusRulesDaoManager {
  final _$StatusRulesDaoMixin _db;
  StatusRulesDaoManager(this._db);
  $$StatusRulesTableTableManager get statusRules =>
      $$StatusRulesTableTableManager(_db.attachedDatabase, _db.statusRules);
}

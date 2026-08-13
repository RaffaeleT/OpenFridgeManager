// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navOverview => 'Panoramica';

  @override
  String get navInventory => 'Inventario';

  @override
  String get navSettings => 'Impostazioni';

  @override
  String get statusFresh => 'Fresco';

  @override
  String get statusExpiring => 'In scadenza';

  @override
  String get statusExpired => 'Scaduto';

  @override
  String get locationFridge => 'Frigorifero';

  @override
  String get locationFreezer => 'Congelatore';

  @override
  String get locationPantry => 'Dispensa';

  @override
  String get locationCellar => 'Cantina';

  @override
  String get actionAdd => 'Aggiungi';

  @override
  String get actionRemove => 'Rimuovi';

  @override
  String get actionSave => 'Salva';

  @override
  String get actionCancel => 'Annulla';

  @override
  String get actionEdit => 'Modifica';
}

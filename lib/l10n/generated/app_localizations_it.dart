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
  String get navDetail => 'Dettaglio';

  @override
  String get navScan => 'Scansione';

  @override
  String get fabAdd => 'Aggiungi prodotto';

  @override
  String get fabExpiry => 'Scansiona data di scadenza';

  @override
  String get fabRemove => 'Rimuovi prodotto';

  @override
  String get routeNotFoundTitle => 'Pagina non trovata';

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

  @override
  String get settingsSectionDrive => 'Account Google Drive';

  @override
  String get settingsDriveNotConnected => 'Non connesso';

  @override
  String settingsDriveConnectedAs(String email) {
    return 'Connesso come $email';
  }

  @override
  String get settingsDriveConnect => 'Connetti';

  @override
  String get settingsDriveDisconnect => 'Disconnetti';

  @override
  String get settingsDriveConnectFailed =>
      'Impossibile connettersi a Google Drive.';

  @override
  String get settingsAutoBackup => 'Backup automatico';

  @override
  String settingsLastBackupAt(String dateTime) {
    return 'Ultimo backup: $dateTime';
  }

  @override
  String get settingsLastBackupNever => 'Nessun backup effettuato';

  @override
  String get settingsBackupNow => 'Esegui backup ora';

  @override
  String get settingsSectionStatusRules => 'Soglie di stato';

  @override
  String get settingsExpiringThresholdLabel => '\"In scadenza\" entro (giorni)';

  @override
  String get settingsExpiringThresholdHint =>
      'Gli articoli sono mostrati come in scadenza quando mancano questi giorni o meno alla data di scadenza.';

  @override
  String get settingsExpiringThresholdInvalid =>
      'Inserisci un numero intero di giorni maggiore o uguale a zero.';

  @override
  String get settingsSectionCategories => 'Categorie';

  @override
  String get settingsSectionLocations => 'Posizioni di conservazione';

  @override
  String get settingsAddCategory => 'Aggiungi categoria';

  @override
  String get settingsAddLocation => 'Aggiungi posizione';

  @override
  String get settingsEditCategory => 'Modifica categoria';

  @override
  String get settingsEditLocation => 'Modifica posizione';

  @override
  String get settingsNameLabel => 'Nome';

  @override
  String get settingsNameRequired => 'Inserisci un nome.';

  @override
  String get settingsOffTagLabel => 'Tag Open Food Facts (opzionale)';

  @override
  String get settingsBuiltInBadge => 'Predefinito';

  @override
  String settingsDeleteBuiltInDenied(String name) {
    return '\"$name\" è un elemento predefinito e non può essere eliminato.';
  }

  @override
  String settingsDeleteInUseDenied(String name, int count) {
    return '\"$name\" è utilizzato da $count prodotto/i e non può essere eliminato.';
  }

  @override
  String settingsDeleteConfirmTitle(String name) {
    return 'Eliminare \"$name\"?';
  }

  @override
  String get settingsDeleteConfirmBody =>
      'L\'operazione non può essere annullata.';

  @override
  String get settingsDeleteAction => 'Elimina';

  @override
  String get settingsSectionOff => 'Contribuzione a Open Food Facts';

  @override
  String get settingsContributeToOff =>
      'Contribuisci i nuovi prodotti a Open Food Facts';

  @override
  String get settingsOffUsernameLabel => 'Nome utente Open Food Facts';

  @override
  String get settingsOffPasswordLabel => 'Password Open Food Facts';

  @override
  String get settingsOffCredentialsSaved => 'Credenziali salvate.';

  @override
  String get settingsOffCredentialsSave => 'Salva credenziali';

  @override
  String get settingsOffCredentialsClear => 'Cancella credenziali';
}

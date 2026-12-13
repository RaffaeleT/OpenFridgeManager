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
  String get settingsSectionBackup => 'Backup';

  @override
  String get settingsBackupFolderNotChosen =>
      'Nessuna cartella di backup scelta';

  @override
  String settingsBackupFolderChosen(String folderName) {
    return 'Cartella di backup: $folderName';
  }

  @override
  String get settingsBackupChooseFolder => 'Scegli cartella';

  @override
  String get settingsBackupChangeFolder => 'Cambia';

  @override
  String get settingsBackupForgetFolder => 'Dimentica';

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
  String get settingsBackupRetentionLabel => 'Conserva i backup precedenti';

  @override
  String settingsBackupRetentionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mantieni gli ultimi $count backup',
      one: 'Mantieni l\'ultimo backup',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackupRetentionNever =>
      'Non eliminare mai i vecchi backup';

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
  String get settingsDefaultLocationLabel => 'Location predefinita';

  @override
  String get settingsDefaultLocationNone => 'Nessuna';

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
  String get settingsOffAccountUser =>
      'I contributi vengono inviati con il tuo account personale.';

  @override
  String get settingsOffAccountFallback =>
      'I contributi vengono inviati con l\'account condiviso dell\'app.';

  @override
  String get settingsOffAccountNone =>
      'Nessun account configurato: i contributi non possono essere inviati.';

  @override
  String get settingsOffCredentialsSaved => 'Credenziali salvate.';

  @override
  String get settingsOffCredentialsSave => 'Salva credenziali';

  @override
  String get settingsOffCredentialsClear => 'Cancella credenziali';

  @override
  String get homeEmptyTitle => 'Nessun prodotto in scadenza';

  @override
  String get homeErrorLoading => 'Impossibile caricare l\'inventario.';

  @override
  String homeDaysUntilExpiry(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Scade tra $days giorni',
      one: 'Scade tra 1 giorno',
      zero: 'Scade oggi',
    );
    return '$_temp0';
  }

  @override
  String homeDaysSinceExpiry(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Scaduto da $days giorni',
      one: 'Scaduto da 1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get overviewByLocation => 'Per posizione';

  @override
  String get overviewByStatus => 'Per stato';

  @override
  String get overviewErrorLoading =>
      'Impossibile caricare il riepilogo dell\'inventario.';

  @override
  String get inventoryFilterLocation => 'Posizione';

  @override
  String get inventoryFilterStatus => 'Stato';

  @override
  String get inventoryFilterCategory => 'Categoria';

  @override
  String get inventoryFilterAll => 'Tutti';

  @override
  String get inventoryClearFilters => 'Azzera filtri';

  @override
  String inventoryResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count prodotti',
      one: '1 prodotto',
      zero: 'Nessun prodotto',
    );
    return '$_temp0';
  }

  @override
  String get inventoryEmptyTitle =>
      'Nessun prodotto corrisponde a questi filtri';

  @override
  String get inventoryErrorLoading => 'Impossibile caricare l\'inventario.';

  @override
  String get detailFieldBrand => 'Marca';

  @override
  String get detailFieldCategory => 'Categoria';

  @override
  String get detailFieldLocation => 'Posizione';

  @override
  String get detailFieldQuantity => 'Quantità';

  @override
  String get detailFieldExpiryDate => 'Data di scadenza';

  @override
  String get detailFieldNoExpiryDate => 'Nessuna data di scadenza';

  @override
  String get detailFieldNotes => 'Note';

  @override
  String get detailFieldBarcode => 'Codice a barre';

  @override
  String get detailEditTitle => 'Modifica prodotto';

  @override
  String get detailRemove => 'Rimuovi';

  @override
  String detailRemoved(String name) {
    return '\"$name\" è stato rimosso.';
  }

  @override
  String get detailUndo => 'Annulla';

  @override
  String get detailNotFound => 'Questo prodotto non esiste più.';

  @override
  String get detailSaveFailed => 'Impossibile salvare le modifiche.';

  @override
  String get detailRemoveFailed => 'Impossibile rimuovere questo prodotto.';

  @override
  String get detailRestoreFailed => 'Impossibile annullare la rimozione.';

  @override
  String get detailSaved => 'Modifiche salvate.';

  @override
  String get scanFocusHint => 'Inquadra un codice a barre';

  @override
  String get scanCameraStarting => 'Avvio della fotocamera…';

  @override
  String get scanCameraExpand => 'Espandi la fotocamera';

  @override
  String get scanCameraCollapse => 'Riduci la fotocamera';

  @override
  String get scanCameraPermissionDenied =>
      'Accesso alla fotocamera negato. Consenti l\'accesso alla fotocamera per scansionare un codice a barre.';

  @override
  String get scanCameraPermissionPermanentlyDenied =>
      'L\'accesso alla fotocamera è bloccato. Abilitalo dalle impostazioni di sistema per scansionare un codice a barre.';

  @override
  String get scanCameraUnavailable =>
      'Nessuna fotocamera disponibile su questo dispositivo.';

  @override
  String get scanCameraError => 'Impossibile avviare la fotocamera.';

  @override
  String get scanRetryCamera => 'Riprova';

  @override
  String get scanProductCardTitle => 'Prodotto';

  @override
  String get scanExpiryCardTitle => 'Data di scadenza';

  @override
  String get scanTapToEdit => 'Tocca per modificare';

  @override
  String get scanNameLabel => 'Nome';

  @override
  String get scanNameRequired => 'Inserisci il nome del prodotto.';

  @override
  String get scanBrandLabel => 'Marca (opzionale)';

  @override
  String get scanCategoryLabel => 'Categoria';

  @override
  String get scanLocationLabel => 'Posizione';

  @override
  String get scanQuantityLabel => 'Quantità';

  @override
  String get scanQuantityInvalid => 'Inserisci una quantità maggiore di zero.';

  @override
  String get scanUnitLabel => 'Unità';

  @override
  String get scanUnitRequired => 'Inserisci un\'unità.';

  @override
  String get scanExpiryDateLabel => 'Data di scadenza';

  @override
  String get scanExpiryDateNotSet => 'Non impostata';

  @override
  String get scanPickDate => 'Scegli data';

  @override
  String get scanClearDate => 'Cancella data';

  @override
  String get manualDateAction => 'Scrivi data';

  @override
  String get manualDateTitle => 'Scrivi la data';

  @override
  String get manualDateFieldLabel => 'Data';

  @override
  String get manualDateHelper =>
      '8 cifre, es. 17012028, 01172028 o 20280117 per il 17 gen 2028.';

  @override
  String get manualDateConfirm => 'Imposta data';

  @override
  String get manualDateErrorEmpty => 'Inserisci una data.';

  @override
  String get manualDateErrorWrongLength =>
      'Inserisci esattamente 8 cifre: giorno, mese e anno a 4 cifre.';

  @override
  String get manualDateErrorInvalid =>
      'Non è una data valida. Controlla giorno, mese e anno.';

  @override
  String scanBarcodeLabel(String barcode) {
    return 'Codice a barre: $barcode';
  }

  @override
  String get scanNotFound =>
      'Questo prodotto non è ancora presente su Open Food Facts. Compila i dettagli manualmente.';

  @override
  String get scanStaleData =>
      'Vengono mostrati dati salvati localmente; non è stato possibile confermare che siano aggiornati.';

  @override
  String get scanOfflineNoCache =>
      'Nessuna connessione internet e nessun dato salvato per questo prodotto. Compila i dettagli manualmente.';

  @override
  String get scanLookupFailed =>
      'Impossibile cercare questo prodotto. Compila i dettagli manualmente.';

  @override
  String get scanSaveAction => 'Salva';

  @override
  String scanSaveSuccess(String name) {
    return '\"$name\" è stato aggiunto all\'inventario.';
  }

  @override
  String scanSaveFailed(String message) {
    return 'Impossibile salvare questo prodotto: $message';
  }

  @override
  String get backupRestoreTitle => 'Ripristina da backup';

  @override
  String get backupRestoreAction => 'Ripristina';

  @override
  String get backupRestoreEmpty => 'Nessun backup trovato in questa cartella.';

  @override
  String backupRestoreSnapshotSubtitle(
    String size,
    String schemaVersion,
    String deviceId,
  ) {
    return '$size · schema v$schemaVersion · dispositivo $deviceId';
  }

  @override
  String get backupRestoreConfirmTitle => 'Sostituire tutti i dati locali?';

  @override
  String backupRestoreConfirmBody(String createdAt) {
    return 'Il backup del $createdAt sostituirà l\'inventario che si trova ora su questo dispositivo.\n\nProdotti, posizioni e categorie aggiunti o modificati dopo quel backup andranno persi definitivamente. L\'operazione non può essere annullata.\n\nLe impostazioni di questo dispositivo, compresa la destinazione dei backup, restano invariate.';
  }

  @override
  String get backupRestoreSucceeded => 'Backup ripristinato.';

  @override
  String get backupUploadSucceeded => 'Backup completato.';

  @override
  String get backupErrorFolderNotChosen =>
      'Scegli prima una cartella di backup.';

  @override
  String get backupErrorPermissionRevoked =>
      'Open Fridge Manager non ha più l\'autorizzazione per usare questa cartella di backup. Scegliela di nuovo.';

  @override
  String get backupErrorCorruptedSnapshot =>
      'Questo backup è danneggiato e non può essere ripristinato. I tuoi dati non sono stati modificati.';

  @override
  String get backupErrorIncompatibleSchema =>
      'Questo backup è stato creato da una versione più recente dell\'app. Aggiorna Open Fridge Manager prima di ripristinarlo.';

  @override
  String get backupErrorIo =>
      'Impossibile leggere o scrivere il file del database su questo dispositivo.';

  @override
  String get backupErrorSnapshotNotFound => 'Questo backup non esiste più.';

  @override
  String get backupErrorUnexpected =>
      'La cartella di backup ha restituito un errore imprevisto.';

  @override
  String get scanRemoveNoMatchTitle => 'Nessun prodotto corrispondente';

  @override
  String get scanRemoveNoMatch =>
      'Nessun prodotto con questo codice a barre è stato trovato nella tua dispensa.';

  @override
  String get scanRemoveScanAnother => 'Scansiona un altro codice';

  @override
  String get scanRemoveDisambiguationTitle => 'Più corrispondenze';

  @override
  String get scanRemoveDisambiguationHint =>
      'Più prodotti corrispondono a questo codice a barre. Scegli quale rimuovere; quello più vicino alla scadenza è il primo della lista.';

  @override
  String get scanRemoveConfirmTitle => 'Rimuovere questo prodotto?';

  @override
  String scanRemoveConfirmBody(String name, String location, String expiry) {
    return '$name · $location · $expiry';
  }

  @override
  String get scanRemoveConfirmAction => 'Rimuovi';

  @override
  String get scanRemoveCancelAction => 'Annulla';

  @override
  String scanRemoveSuccess(String name) {
    return '\"$name\" è stato rimosso dall\'inventario.';
  }

  @override
  String scanRemoveFailed(String message) {
    return 'Impossibile rimuovere questo prodotto: $message';
  }

  @override
  String get scanRemoveUndo => 'Annulla rimozione';

  @override
  String get scanRemoveUndoFailed => 'Impossibile annullare la rimozione.';

  @override
  String get scanExpiryScanBarcodeHint =>
      'Inquadra il codice a barre del prodotto per trovarlo nel tuo inventario.';

  @override
  String get scanExpiryProductNotFound =>
      'Questo prodotto non è nel tuo inventario. Aggiungilo prima e poi scansiona di nuovo per impostarne la data di scadenza.';

  @override
  String get scanExpiryAmbiguousProduct =>
      'Più di un prodotto nel tuo inventario ha questo codice a barre. Apri il prodotto dalla sua pagina di dettaglio per impostarne la data di scadenza.';

  @override
  String get scanExpiryCaptureAction => 'Scatta foto della data di scadenza';

  @override
  String get scanExpiryNoDateRecognized =>
      'Nessuna data riconosciuta nella foto. Inseriscila manualmente qui sotto.';

  @override
  String get scanExpiryCaptureFailed =>
      'Impossibile leggere la foto. Inserisci la data manualmente qui sotto.';

  @override
  String get scanAddVerb => 'Aggiungi';

  @override
  String get scanRemoveVerb => 'Togli';

  @override
  String scanChoosingSummary(String total, String expiry) {
    return 'Ne hai $total · il primo scade il $expiry';
  }

  @override
  String scanFefoLotLabel(String expiry) {
    return 'dal lotto $expiry';
  }

  @override
  String get scanChangeLotAction => 'cambia';

  @override
  String scanFocusedAddedTitle(String name) {
    return 'Aggiunto · $name';
  }

  @override
  String scanQuantityStepperLabel(String quantity, String unit) {
    return '$quantity $unit';
  }

  @override
  String get scanDetailsLink => 'Dettagli';

  @override
  String get scanExpiryTypeAction => 'Scrivi';

  @override
  String get scanExpiryCalendarAction => 'Calendario';

  @override
  String get scanExpiryDateSaved => 'Data registrata';

  @override
  String get scanExpiryDateSaving => 'Salvataggio della data';

  @override
  String settingsBackupDriveChosen(String account) {
    return 'Google Drive: $account';
  }

  @override
  String get settingsBackupDriveChosenNoAccount => 'Google Drive';

  @override
  String get settingsBackupUseDrive => 'Usa Google Drive';

  @override
  String get settingsBackupReconnectDrive => 'Riconnetti Google Drive';

  @override
  String get settingsBackupDriveReconnectNeeded =>
      'Google Drive va riconnesso: finché non lo fai i backup non possono essere salvati.';

  @override
  String get backupDriveConnected =>
      'I backup verranno salvati su Google Drive.';

  @override
  String get backupErrorAuthorizationRequired =>
      'Google Drive va riconnesso. Tocca «Riconnetti Google Drive».';

  @override
  String get backupErrorDriveFolderUnavailable =>
      'La cartella di backup su Google Drive non è più disponibile. Riconnetti Google Drive per ricrearla.';

  @override
  String get backupErrorDriveConnect => 'Impossibile collegare Google Drive.';

  @override
  String get sharingTitle => 'Condivisione';

  @override
  String get sharingNotMember => 'Non sei in una dispensa condivisa.';

  @override
  String get sharingIntro =>
      'Condividi l\'inventario tramite un file su Google Drive: crea una dispensa, oppure unisciti a una a cui ti hanno invitato.';

  @override
  String get sharingCreate => 'Crea dispensa';

  @override
  String get sharingJoin => 'Unisciti';

  @override
  String get sharingOwner =>
      'Sei il proprietario di questa dispensa condivisa.';

  @override
  String get sharingMember => 'Sei membro di una dispensa condivisa.';

  @override
  String sharingMemberOf(String owner) {
    return 'Sei membro della dispensa condivisa da $owner.';
  }

  @override
  String get sharingInPantry => 'Sei in una dispensa condivisa.';

  @override
  String sharingLastSync(String dateTime) {
    return 'Ultima sincronizzazione: $dateTime';
  }

  @override
  String get sharingNeverSynced => 'Mai sincronizzata';

  @override
  String get sharingSyncNow => 'Sincronizza ora';

  @override
  String get sharingSyncDone => 'Dispensa sincronizzata.';

  @override
  String get sharingReconnect => 'Riconnetti';

  @override
  String get sharingRetry => 'Riprova';

  @override
  String get sharingCodeTitle => 'Invito';

  @override
  String get sharingCodeHint =>
      'Poi mandale il codice o il link, da incollare in «Unisciti». Da soli non danno accesso: funzionano solo per chi è già stato invitato.';

  @override
  String get sharingCopyCode => 'Copia codice';

  @override
  String get sharingCopyLink => 'Copia link';

  @override
  String get sharingCopied => 'Copiato negli appunti.';

  @override
  String get sharingInviteHint =>
      'L’accesso lo dà l’invito: inserisci l’email dell’account Google che l’altra persona usa nell’app sul suo telefono.';

  @override
  String get sharingInviteLabel => 'Email Google della persona da invitare';

  @override
  String get sharingInvite => 'Invita';

  @override
  String get sharingInviteInvalid => 'Inserisci un indirizzo email valido.';

  @override
  String sharingInviteSent(String email) {
    return 'Invito inviato a $email. Ora mandale il codice o il link.';
  }

  @override
  String get sharingInviteLimit =>
      'Con questa versione dell’app un account Google diverso dal tuo non riesce ad aprire la dispensa, anche se invitato.';

  @override
  String get sharingMembersTitle => 'Persone con accesso';

  @override
  String get sharingMemberRoleOwner => 'Proprietario';

  @override
  String get sharingMemberUnknown => 'Account sconosciuto';

  @override
  String get sharingRemoveMember => 'Rimuovi accesso';

  @override
  String sharingRemoveMemberTitle(String name) {
    return 'Rimuovere $name?';
  }

  @override
  String get sharingRemoveMemberBody =>
      'Questa persona non riceverà più le modifiche. Conserva la copia dell\'inventario già presente sul suo dispositivo.';

  @override
  String get sharingMemberFromFolder => 'Accesso dalla cartella di Drive';

  @override
  String get sharingFolderAccessHint =>
      'L\'accesso ereditato dalla cartella di Drive che contiene la dispensa non si può rimuovere dall\'app: toglilo da drive.google.com, nella condivisione della cartella. Chi ha accesso alla cartella vede anche i backup salvati su Drive.';

  @override
  String get sharingRemoveMemberRefused =>
      'Drive ha rifiutato di rimuovere l\'accesso. Se viene dalla cartella che contiene la dispensa, toglilo da drive.google.com.';

  @override
  String get sharingRemoveMemberFailed =>
      'Non è stato possibile rimuovere l\'accesso. Riprova più tardi.';

  @override
  String get sharingLeave => 'Esci';

  @override
  String get sharingLeaveTitle => 'Uscire dalla dispensa condivisa?';

  @override
  String get sharingLeaveBody =>
      'L\'inventario resta su questo dispositivo e non viene più sincronizzato. Se poi ti unisci a un\'altra dispensa scegliendo Unisci, questi prodotti vi verranno aggiunti.';

  @override
  String get sharingLeft => 'Sei uscito dalla dispensa condivisa.';

  @override
  String get sharingDelete => 'Elimina dispensa';

  @override
  String get sharingDeleteTitle => 'Eliminare la dispensa condivisa?';

  @override
  String get sharingDeleteBody =>
      'Il file condiviso viene spostato nel cestino di Drive e i membri smettono di sincronizzarsi. L\'inventario su ogni dispositivo resta.';

  @override
  String get sharingDeleted => 'Dispensa condivisa eliminata.';

  @override
  String get sharingCreated => 'Dispensa condivisa creata.';

  @override
  String get sharingExistingTitle => 'Hai già una dispensa condivisa';

  @override
  String get sharingExistingBody =>
      'Questo account Google ha già creato una dispensa condivisa. Unisciti a quella invece di crearne un’altra.';

  @override
  String get sharingFoundTitle => 'Dispensa trovata';

  @override
  String get sharingFoundBody =>
      'Questo account Google ha una dispensa condivisa. Unisciti a questa, oppure incolla il codice di un’altra.';

  @override
  String sharingFoundCreatedAt(String dateTime) {
    return 'Creata il $dateTime';
  }

  @override
  String get sharingFoundUnknownDate => 'Dispensa condivisa';

  @override
  String get sharingUseCode => 'Usa un codice';

  @override
  String get sharingCodeDialogTitle => 'Unisciti a una dispensa';

  @override
  String get sharingCodeDialogHint =>
      'Funziona solo se il proprietario ha già invitato l’account Google che usi in questa app.';

  @override
  String sharingCodeDialogAccount(String email) {
    return 'Account in uso: $email';
  }

  @override
  String get sharingCodeFieldLabel => 'Codice di invito o link';

  @override
  String get sharingCodeInvalid =>
      'Non è un codice di dispensa né un link a un file di Drive.';

  @override
  String get sharingContinue => 'Continua';

  @override
  String get sharingChoiceTitle => 'Questo dispositivo ha già dei dati';

  @override
  String sharingChoiceCounts(
    int localProducts,
    int localCategories,
    int localLocations,
    int remoteProducts,
    int remoteCategories,
    int remoteLocations,
  ) {
    return 'Su questo dispositivo: $localProducts prodotti, $localCategories categorie, $localLocations posizioni.\nNella dispensa condivisa: $remoteProducts prodotti, $remoteCategories categorie, $remoteLocations posizioni.';
  }

  @override
  String sharingChoiceModifiedBuiltIns(int count) {
    return 'Elementi predefiniti che hai modificato: $count.';
  }

  @override
  String get sharingMerge => 'Unisci';

  @override
  String get sharingMergeHint =>
      'I tuoi prodotti, compresi quelli rimasti da una dispensa precedente, diventano visibili a tutti i membri.';

  @override
  String get sharingReplace => 'Sostituisci';

  @override
  String get sharingReplaceHint =>
      'L\'inventario di questo dispositivo viene eliminato e sostituito da quello condiviso.';

  @override
  String get sharingReplaceTitle =>
      'Sostituire l\'inventario di questo dispositivo?';

  @override
  String get sharingReplaceBody =>
      'Prodotti, categorie e posizioni di questo dispositivo vengono eliminati definitivamente e sostituiti da quelli della dispensa condivisa. L’operazione non può essere annullata.';

  @override
  String get sharingReplaceWithBackup => 'Fai il backup e sostituisci';

  @override
  String get sharingReplaceWithoutBackup => 'Sostituisci senza backup';

  @override
  String sharingReplaceBackupFailed(String reason) {
    return 'Il backup non è riuscito, quindi non è stato sostituito nulla. $reason';
  }

  @override
  String get sharingJoined => 'Ti sei unito alla dispensa condivisa.';

  @override
  String get sharingJoinedUploadPending =>
      'Ti sei unito alla dispensa condivisa. Le tue modifiche verranno inviate alla prossima sincronizzazione.';

  @override
  String get sharingErrorNotAccessible =>
      'La dispensa non è più accessibile, o non ti è consentito aprirla. I tuoi dati restano su questo dispositivo.';

  @override
  String get sharingErrorNotInvited =>
      'Dispensa non trovata o non accessibile con questo account. Chiedi al proprietario di invitare l’account Google che usi in questa app: il codice da solo non basta.';

  @override
  String get sharingErrorOtherAccountLimit =>
      'Se il tuo account Google non è quello che l’ha creata, questa versione dell’app non riesce ad aprirla anche se sei stato invitato.';

  @override
  String get sharingErrorAuthorizationRequired => 'Google Drive va riconnesso.';

  @override
  String get sharingErrorPayloadTooNew =>
      'La dispensa è stata scritta da una versione più recente dell’app. Aggiorna Open Fridge Manager per continuare a sincronizzare.';

  @override
  String get sharingErrorInvalidFile =>
      'Il file non è una dispensa condivisa valida di questa app. Non è stato modificato nulla.';

  @override
  String get sharingErrorWrongPantry =>
      'Il file ora contiene un’altra dispensa. Esci e unisciti di nuovo.';

  @override
  String get sharingErrorNetwork =>
      'Google Drive non è raggiungibile. Riprova più tardi.';

  @override
  String get sharingErrorBusy =>
      'È in corso un ripristino. Riprova quando è terminato.';

  @override
  String get sharingErrorUnexpected =>
      'L’operazione sulla dispensa condivisa non è riuscita.';

  @override
  String sharingErrorDetails(String details) {
    return 'Dettagli tecnici: $details';
  }

  @override
  String get sharingCopyDetails => 'Copia dettagli';

  @override
  String get backupRestoreConfirmShared =>
      'Sei in una dispensa condivisa: il ripristino riporta indietro il dispositivo, non la dispensa. La sincronizzazione successiva riporta le versioni più recenti della dispensa, e gli elementi ripristinati che la dispensa non ha mai visto vengono condivisi.';

  @override
  String taxonomyDeletedName(String name) {
    return '$name (eliminata)';
  }

  @override
  String get detailCategoryDeleted =>
      'Questa categoria è stata eliminata: scegline un’altra.';

  @override
  String get detailLocationDeleted =>
      'Questa posizione è stata eliminata: scegline un’altra.';
}

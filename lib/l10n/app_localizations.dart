import 'package:flutter/widgets.dart';

class L10n {
  final Locale locale;
  const L10n(this.locale);

  static const supported = [Locale('de'), Locale('en'), Locale('es')];

  static L10n of(BuildContext context) {
    return Localizations.of<L10n>(context, L10n) ?? L10n(const Locale('en'));
  }

  static const LocalizationsDelegate<L10n> delegate = _L10nDelegate();

  String get _lang => locale.languageCode.toLowerCase();
  bool get _isDe => _lang == 'de';
  bool get _isEs => _lang == 'es';

  String get search => _isDe
      ? 'Suchen'
      : _isEs
          ? 'Buscar'
          : 'Search';
  String searchInBoard(String title) => _isDe
      ? 'Suchen im Board $title'
      : _isEs
          ? 'Buscar en el tablero $title'
          : 'Search in board $title';
  String get searchScopeCurrent => _isDe
      ? 'Aktuelles Board'
      : _isEs
          ? 'Tablero actual'
          : 'Current board';
  String get searchScopeAll => _isDe
      ? 'Alle Boards'
      : _isEs
          ? 'Todos los tableros'
          : 'All boards';

  String get newCard => _isDe
      ? 'Neue Karte'
      : _isEs
          ? 'Nueva tarjeta'
          : 'New card';
  String get title => _isDe
      ? 'Titel'
      : _isEs
          ? 'Título'
          : 'Title';
  String get create => _isDe
      ? 'Erstellen'
      : _isEs
          ? 'Crear'
          : 'Create';
  String get cancel => _isDe
      ? 'Abbrechen'
      : _isEs
          ? 'Cancelar'
          : 'Cancel';
  String get ok => 'OK';
  String get selectColumn => _isDe
      ? 'Liste auswählen'
      : _isEs
          ? 'Seleccionar columna'
          : 'Select column';
  String get refresh => _isDe
      ? 'Aktualisieren'
      : _isEs
          ? 'Actualizar'
          : 'Refresh';
  String get showArchivedCards => _isDe
      ? 'Archivierte Karten anzeigen'
      : _isEs
          ? 'Mostrar tarjetas archivadas'
          : 'Show archived cards';
  String get showActiveCards => _isDe
      ? 'Aktive Karten anzeigen'
      : _isEs
          ? 'Mostrar tarjetas activas'
          : 'Show active cards';
  String get pleaseSelectBoard => _isDe
      ? 'Bitte Board in den Einstellungen auswählen.'
      : _isEs
          ? 'Seleccione un tablero en ajustes.'
          : 'Please select a board in settings.';
  String get move => _isDe
      ? 'Verschieben'
      : _isEs
          ? 'Mover'
          : 'Move';
  String get labels => _isDe
      ? 'Labels'
      : _isEs
          ? 'Etiquetas'
          : 'Labels';
  String get labelsCaption => _isDe
      ? 'Schlagworte'
      : _isEs
          ? 'Etiquetas'
          : 'Tags';
  String get newLabel => _isDe
      ? 'Neues Label'
      : _isEs
          ? 'Nueva etiqueta'
          : 'New label';
  String get addNewLabel => _isDe
      ? 'Neues Label hinzufügen'
      : _isEs
          ? 'Añadir nueva etiqueta'
          : 'Add new label';
  String get deleteFailed => _isDe
      ? 'Löschen fehlgeschlagen'
      : _isEs
          ? 'Error al eliminar'
          : 'Delete failed';
  String get comments => _isDe
      ? 'Kommentare'
      : _isEs
          ? 'Comentarios'
          : 'Comments';
  String get noComments => _isDe
      ? 'Keine Kommentare'
      : _isEs
          ? 'Sin comentarios'
          : 'No comments';
  String get writeComment => _isDe
      ? 'Kommentar schreiben…'
      : _isEs
          ? 'Escribe un comentario…'
          : 'Write a comment…';
  String get reply => _isDe
      ? 'Antworten …'
      : _isEs
          ? 'Responder …'
          : 'Reply …';
  String get searchPlaceholder => _isDe
      ? 'Titel oder Beschreibung…'
      : _isEs
          ? 'Título o descripción…'
          : 'Title or description…';
  // Card detail
  String get cardLoadFailed => _isDe
      ? 'Karte konnte nicht geladen werden'
      : _isEs
          ? 'No se pudo cargar la tarjeta'
          : 'Card could not be loaded';
  String get card => _isDe
      ? 'Karte'
      : _isEs
          ? 'Tarjeta'
          : 'Card';
  String get dueDate => _isDe
      ? 'Fälligkeit'
      : _isEs
          ? 'Vencimiento'
          : 'Due date';
  String get timeLabel => _isDe
      ? 'Uhrzeit'
      : _isEs
          ? 'Hora'
          : 'Time';
  String get column => _isDe
      ? 'Liste'
      : _isEs
          ? 'Columna'
          : 'Column';
  String get assigned => _isDe
      ? 'Zugewiesen'
      : _isEs
          ? 'Asignados'
          : 'Assigned';
  String get attachments => _isDe
      ? 'Anhänge'
      : _isEs
          ? 'Adjuntos'
          : 'Attachments';
  String get addAttachment => _isDe
      ? 'Anhang hinzufügen'
      : _isEs
          ? 'Añadir adjunto'
          : 'Add attachment';
  String get photoLibrary => _isDe
      ? 'Fotomediathek'
      : _isEs
          ? 'Fototeca'
          : 'Photo library';
  String get files => _isDe
      ? 'Dateien'
      : _isEs
          ? 'Archivos'
          : 'Files';
  String get attachmentFallback => _isDe
      ? 'Anhang'
      : _isEs
          ? 'Adjunto'
          : 'Attachment';
  String get uploadFailed => _isDe
      ? 'Upload fehlgeschlagen'
      : _isEs
          ? 'Error de carga'
          : 'Upload failed';
  String get attachmentUploading => _isDe
      ? 'Anhang wird hochgeladen …'
      : _isEs
          ? 'Subiendo el adjunto…'
          : 'Uploading attachment…';
  String get attachmentDownloading => _isDe
      ? 'Anhang wird geladen …'
      : _isEs
          ? 'Cargando el adjunto…'
          : 'Loading attachment…';
  String get attachmentTransferHint => _isDe
      ? 'Je nach Dateigröße und Verbindung kann das einen Moment dauern.'
      : _isEs
          ? 'Según el tamaño del archivo y la conexión, esto puede tardar un momento.'
          : 'Depending on file size and connection, this can take a moment.';
  String get fileReadFailed => _isDe
      ? 'Datei konnte nicht gelesen werden.'
      : _isEs
          ? 'No se pudo leer el archivo.'
          : 'File could not be read.';
  String get uploadNotPossible => _isDe
      ? 'Upload nicht möglich'
      : _isEs
          ? 'Carga no posible'
          : 'Upload not possible';
  String get missingIds => _isDe
      ? 'Board- oder Listen-ID nicht verfügbar.'
      : _isEs
          ? 'ID de tablero o columna no disponible.'
          : 'Board or column ID not available.';
  String get fileAttachFailed => _isDe
      ? 'Die Datei konnte nicht als Anhang hinzugefügt werden.'
      : _isEs
          ? 'No se pudo añadir el archivo como adjunto.'
          : 'The file could not be added as an attachment.';
  String get noAttachments => _isDe
      ? 'Keine Anhänge'
      : _isEs
          ? 'Sin adjuntos'
          : 'No attachments';
  String get serverDeniedDeleteAttachment => _isDe
      ? 'Der Server hat das Löschen des Anhangs abgelehnt. Prüfe Berechtigungen oder versuche es in der Web‑Oberfläche.'
      : _isEs
          ? 'El servidor rechazó eliminar el adjunto. Revisa permisos o prueba en la interfaz web.'
          : 'Server denied deleting the attachment. Check permissions or try in web interface.';
  String get share => _isDe
      ? 'Teilen'
      : _isEs
          ? 'Compartir'
          : 'Share';
  String get systemShare => _isDe
      ? 'System-Teilen...'
      : _isEs
          ? 'Compartir del sistema...'
          : 'System share...';
  String get copyLink => _isDe
      ? 'Link kopieren'
      : _isEs
          ? 'Copiar enlace'
          : 'Copy link';
  String get assignTo => _isDe
      ? 'Zuweisen zu…'
      : _isEs
          ? 'Asignar a…'
          : 'Assign to…';
  String get hint => _isDe
      ? 'Hinweis'
      : _isEs
          ? 'Aviso'
          : 'Note';

  // Debug / Logs
  String get networkLogs => _isDe
      ? 'Netzwerk-Logs'
      : _isEs
          ? 'Registros de red'
          : 'Network logs';
  String get noEntries => _isDe
      ? 'Keine Einträge'
      : _isEs
          ? 'Sin entradas'
          : 'No entries';
  String get delete => _isDe
      ? 'Löschen'
      : _isEs
          ? 'Eliminar'
          : 'Delete';

  // Sharing
  String get shareBoard => _isDe
      ? 'Board teilen'
      : _isEs
          ? 'Compartir tablero'
          : 'Share board';
  String get addEllipsis => _isDe
      ? 'Hinzufügen…'
      : _isEs
          ? 'Añadir…'
          : 'Add…';
  String get shareWith => _isDe
      ? 'Teilen mit…'
      : _isEs
          ? 'Compartir con…'
          : 'Share with…';
  String get userOrGroupSearch => _isDe
      ? 'Benutzer oder Gruppe suchen'
      : _isEs
          ? 'Buscar usuario o grupo'
          : 'Search user or group';

  // Labels manage
  String get manageLabels => _isDe
      ? 'Labels verwalten'
      : _isEs
          ? 'Gestionar etiquetas'
          : 'Manage labels';
  String get editLabel => _isDe
      ? 'Label bearbeiten'
      : _isEs
          ? 'Editar etiqueta'
          : 'Edit label';
  String get deleteLabelQuestion => _isDe
      ? 'Label löschen?'
      : _isEs
          ? '¿Eliminar etiqueta?'
          : 'Delete label?';
  String get wordLabel => _isDe
      ? 'Label'
      : _isEs
          ? 'Etiqueta'
          : 'Label';
  String get save => _isDe
      ? 'Speichern'
      : _isEs
          ? 'Guardar'
          : 'Save';
  String get colorHexNoHash => _isDe
      ? 'Farbe (Hex, ohne #)'
      : _isEs
          ? 'Color (hex, sin #)'
          : 'Color (hex, without #)';
  String get exampleHex => _isDe
      ? 'z. B. 3794ac'
      : _isEs
          ? 'p. ej. 3794ac'
          : 'e.g. 3794ac';

  // Markdown editor
  String get descriptionMarkdown => _isDe
      ? 'Beschreibung (Markdown)'
      : _isEs
          ? 'Descripción (Markdown)'
          : 'Description (Markdown)';
  String get formatTemplates => _isDe
      ? 'Formatvorlagen'
      : _isEs
          ? 'Plantillas de formato'
          : 'Format templates';
  String get taskList => _isDe
      ? 'Aufgabenliste'
      : _isEs
          ? 'Lista de tareas'
          : 'Task list';
  String get close => _isDe
      ? 'Schließen'
      : _isEs
          ? 'Cerrar'
          : 'Close';
  String get markdownHelp => _isDe
      ? 'Markdown-Hilfe'
      : _isEs
          ? 'Ayuda de Markdown'
          : 'Markdown help';
  String get helpHeading => _isDe
      ? 'Überschrift: # Titel'
      : _isEs
          ? 'Encabezado: # Título'
          : 'Heading: # Title';
  String get helpBoldItalic => _isDe
      ? 'Fett: **Text**    Kursiv: *Text*'
      : _isEs
          ? 'Negrita: **texto**    Cursiva: *texto*'
          : 'Bold: **text**    Italic: *text*';
  String get helpStrike => _isDe
      ? 'Durchgestrichen: ~~Text~~'
      : _isEs
          ? 'Tachado: ~~texto~~'
          : 'Strikethrough: ~~text~~';
  String get helpCode => _isDe
      ? 'Code: `inline`    Codeblock: ``` … ```'
      : _isEs
          ? 'Código: `inline`    Bloque: ``` … ```'
          : 'Code: `inline`    Code block: ``` … ```';
  String get helpList => _isDe
      ? 'Liste: - Punkt'
      : _isEs
          ? 'Lista: - ítem'
          : 'List: - item';
  String get helpTasks => _isDe
      ? 'Aufgaben: - [ ] offen / - [x] erledigt'
      : _isEs
          ? 'Tareas: - [ ] abierta / - [x] hecha'
          : 'Tasks: - [ ] open / - [x] done';
  String get helpLink => _isDe
      ? 'Link: [Text](https://example.com)'
      : _isEs
          ? 'Enlace: [texto](https://example.com)'
          : 'Link: [text](https://example.com)';
  String get helpLinebreak => _isDe
      ? 'Zeilenumbruch: Zeilenende mit zwei Leerzeichen'
      : _isEs
          ? 'Salto de línea: dos espacios al final'
          : 'Linebreak: two spaces at end of line';
  String get helpDetails => _isDe
      ? 'Aufklappbereich: <details><summary>Titel</summary> Inhalt </details>'
      : _isEs
          ? 'Sección plegable: <details><summary>Título</summary> Contenido </details>'
          : 'Collapsible section: <details><summary>Title</summary> Content </details>';
  // Insert defaults
  String get mdBold => _isDe
      ? 'fett'
      : _isEs
          ? 'negrita'
          : 'bold';
  String get mdDetailsSummary => _isDe
      ? 'Titel'
      : _isEs
          ? 'Título'
          : 'Title';
  String get mdDetailsContent => _isDe
      ? 'Inhalt'
      : _isEs
          ? 'Contenido'
          : 'Content';
  String get detailsLabel => _isDe
      ? 'Details'
      : _isEs
          ? 'Detalles'
          : 'Details';
  String get mdItalic => _isDe
      ? 'kursiv'
      : _isEs
          ? 'cursiva'
          : 'italic';
  String get mdStrike => _isDe
      ? 'durchgestrichen'
      : _isEs
          ? 'tachado'
          : 'strikethrough';
  String get mdCode => _isDe
      ? 'code'
      : _isEs
          ? 'código'
          : 'code';
  String get mdLinkText => _isDe
      ? 'Linktext'
      : _isEs
          ? 'texto del enlace'
          : 'link text';
  String get mdListItem => _isDe
      ? 'Punkt'
      : _isEs
          ? 'ítem'
          : 'item';
  String get mdTask => _isDe
      ? 'Aufgabe'
      : _isEs
          ? 'tarea'
          : 'task';
  String get mdQuote => _isDe
      ? 'Zitat'
      : _isEs
          ? 'cita'
          : 'quote';

  // Overview
  String get overview => _isDe
      ? 'Übersicht'
      : _isEs
          ? 'Resumen'
          : 'Overview';
  String get noBoardsLoaded => _isDe
      ? 'Keine Boards geladen.'
      : _isEs
          ? 'No hay tableros cargados.'
          : 'No boards loaded.';
  String get boardActions => _isDe
      ? 'Board-Aktionen'
      : _isEs
          ? 'Acciones del tablero'
          : 'Board actions';
  String get changeBoardColor => _isDe
      ? 'Board-Farbe ändern'
      : _isEs
          ? 'Cambiar color del tablero'
          : 'Change board color';
  String get pickColor => _isDe
      ? 'Farbe auswählen'
      : _isEs
          ? 'Seleccionar color'
          : 'Pick a color';
  String get boardColorDefault => _isDe
      ? 'Standardfarbe'
      : _isEs
          ? 'Color estándar'
          : 'Default color';
  String get newBoard => _isDe
      ? 'Neues Board'
      : _isEs
          ? 'Nuevo tablero'
          : 'New board';
  String get newColumn => _isDe
      ? 'Neue Liste'
      : _isEs
          ? 'Nueva columna'
          : 'New column';
  String get reorderColumns => _isDe
      ? 'Listen sortieren'
      : _isEs
          ? 'Ordenar columnas'
          : 'Reorder columns';
  String get renameColumn => _isDe
      ? 'Liste umbenennen'
      : _isEs
          ? 'Renombrar columna'
          : 'Rename column';
  String reorderColumnsFor(String title) => _isDe
      ? 'Listen: $title'
      : _isEs
          ? 'Columnas: $title'
          : 'Columns: $title';
  String get selectBoard => _isDe
      ? 'Board auswählen'
      : _isEs
          ? 'Seleccionar tablero'
          : 'Select board';
  String get boardTitlePlaceholder => _isDe
      ? 'Board-Titel'
      : _isEs
          ? 'Título del tablero'
          : 'Board title';
  String get columnTitlePlaceholder => _isDe
      ? 'Listen-Titel'
      : _isEs
          ? 'Título de columna'
          : 'Column title';
  String get deleteColumn => _isDe
      ? 'Liste löschen'
      : _isEs
          ? 'Eliminar columna'
          : 'Delete column';
  String deleteColumnQuestion(String title) => _isDe
      ? 'Liste "$title" wirklich löschen?'
      : _isEs
          ? '¿Eliminar la columna "$title"?'
          : 'Delete column "$title"?';
  String get columnDeleteFailed => _isDe
      ? 'Liste konnte nicht gelöscht werden'
      : _isEs
          ? 'No se pudo eliminar la columna'
          : 'Column could not be deleted';
  String get columnRenameFailed => _isDe
      ? 'Liste konnte nicht umbenannt werden'
      : _isEs
          ? 'No se pudo renombrar la columna'
          : 'Column could not be renamed';
  String get deleteBoard => _isDe
      ? 'Board löschen'
      : _isEs
          ? 'Eliminar tablero'
          : 'Delete board';
  String deleteBoardQuestion(String title) => _isDe
      ? 'Board "$title" wirklich löschen?'
      : _isEs
          ? '¿Eliminar el tablero "$title"?'
          : 'Delete board "$title"?';
  String get boardDeleteFailed => _isDe
      ? 'Board konnte nicht gelöscht werden'
      : _isEs
          ? 'No se pudo eliminar el tablero'
          : 'Board could not be deleted';
  String get boardCreateFailed => _isDe
      ? 'Board konnte nicht erstellt werden'
      : _isEs
          ? 'No se pudo crear el tablero'
          : 'Board could not be created';
  String get boardUpdateFailed => _isDe
      ? 'Board konnte nicht aktualisiert werden'
      : _isEs
          ? 'No se pudo actualizar el tablero'
          : 'Board could not be updated';
  String get columnCreateFailed => _isDe
      ? 'Liste konnte nicht erstellt werden'
      : _isEs
          ? 'No se pudo crear la columna'
          : 'Column could not be created';
  String get noColumnsLoaded => _isDe
      ? 'Keine Listen geladen.'
      : _isEs
          ? 'No hay columnas cargadas.'
          : 'No columns loaded.';
  String get activeBoard => _isDe
      ? 'Standard Board'
      : _isEs
          ? 'Tablero predeterminado'
          : 'Default Board';
  String get moreBoards => _isDe
      ? 'Weitere Boards'
      : _isEs
          ? 'Más tableros'
          : 'More boards';
  String get yourBoards => _isDe
      ? 'Deine Boards'
      : _isEs
          ? 'Tus tableros'
          : 'Your boards';
  String get status => _isDe
      ? 'Status'
      : _isEs
          ? 'Estado'
          : 'Status';
  String get hiddenBoards => _isDe
      ? 'Ausgeblendete Boards'
      : _isEs
          ? 'Tableros ocultos'
          : 'Hidden boards';
  String loadingBoard(String title) => _isDe
      ? 'Lade "$title"'
      : _isEs
          ? 'Cargando "$title"'
          : 'Loading "$title"';
  String get columnsLabel => _isDe
      ? 'Listen'
      : _isEs
          ? 'Columnas'
          : 'Columns';
  String get cardsLabel => _isDe
      ? 'Karten'
      : _isEs
          ? 'Tarjetas'
          : 'Cards';
  String get dueSoonLabel => _isDe
      ? 'Fällig <24h'
      : _isEs
          ? 'Vence <24h'
          : 'Due <24h';
  String get overdueLabel => _isDe
      ? 'Überfällig'
      : _isEs
          ? 'Atrasado'
          : 'Overdue';
  String get membersLabel => _isDe
      ? 'Mitglieder'
      : _isEs
          ? 'Miembros'
          : 'Members';
  String get notifications => _isDe
      ? 'Benachrichtigungen'
      : _isEs
          ? 'Notificaciones'
          : 'Notifications';
  String get dueNotificationsEnable => _isDe
      ? 'Fälligkeits-Erinnerungen'
      : _isEs
          ? 'Recordatorios de vencimiento'
          : 'Due reminders';
  String get dueNotificationsHelp => _isDe
      ? 'Erinnert dich vor Fälligkeit und optional bei Überfälligkeit.'
      : _isEs
          ? 'Te recuerda antes del vencimiento y opcionalmente cuando está atrasado.'
          : 'Reminds you before due date and optionally when overdue.';
  String get reminder1hBefore => _isDe
      ? '1 Stunde vorher'
      : _isEs
          ? '1 hora antes'
          : '1 hour before';
  String get reminder1dBefore => _isDe
      ? '1 Tag vorher'
      : _isEs
          ? '1 día antes'
          : '1 day before';
  String get overdueReminderToggle => _isDe
      ? 'Überfällig erinnern'
      : _isEs
          ? 'Recordatorio de atraso'
          : 'Overdue reminder';
  String get activityNotificationsEnable => _isDe
      ? 'Zuweisungen und Erwähnungen'
      : _isEs
          ? 'Asignaciones y menciones'
          : 'Assignments and mentions';
  String get activityNotificationsHelp => _isDe
      ? 'Erzeugt lokale Benachrichtigungen beim Synchronisieren, wenn neue Karten dir zugewiesen sind oder dich erwähnen.'
      : _isEs
          ? 'Crea notificaciones locales al sincronizar cuando nuevas tarjetas se asignan a ti o te mencionan.'
          : 'Creates local notifications during sync when new cards are assigned to you or mention you.';
  String get assignedToYouNotificationTitle => _isDe
      ? 'Neue Zuweisung'
      : _isEs
          ? 'Nueva asignación'
          : 'New assignment';
  String get mentionedNotificationTitle => _isDe
      ? 'Neue Erwähnung'
      : _isEs
          ? 'Nueva mención'
          : 'New mention';
  String get reminderIn1Hour => _isDe
      ? 'in 1 Stunde'
      : _isEs
          ? 'en 1 hora'
          : 'in 1 hour';
  String get reminderIn1Day => _isDe
      ? 'in 1 Tag'
      : _isEs
          ? 'en 1 día'
          : 'in 1 day';
  // Issue #73: Labels für frei wählbare Vorlaufzeiten
  String reminderInMinutes(int m) => _isDe
      ? 'in $m Min.'
      : _isEs
          ? 'en $m min'
          : 'in $m min';
  String reminderInHours(int h) => _isDe
      ? (h == 1 ? 'in 1 Stunde' : 'in $h Stunden')
      : _isEs
          ? (h == 1 ? 'en 1 hora' : 'en $h horas')
          : (h == 1 ? 'in 1 hour' : 'in $h hours');
  String reminderInDays(int d) => _isDe
      ? (d == 1 ? 'in 1 Tag' : 'in $d Tagen')
      : _isEs
          ? (d == 1 ? 'en 1 día' : 'en $d días')
          : (d == 1 ? 'in 1 day' : 'in $d days');
  String reminderInWeeks(int w) => _isDe
      ? (w == 1 ? 'in 1 Woche' : 'in $w Wochen')
      : _isEs
          ? (w == 1 ? 'en 1 semana' : 'en $w semanas')
          : (w == 1 ? 'in 1 week' : 'in $w weeks');
  /// Kompaktes Einheiten-Label einer Vorlaufzeit ("30 Min.", "2 Stunden",
  /// "1 Tag", "1 Woche") — für die Settings-Liste (Issue #73).
  String offsetLabel(int minutes) {
    if (minutes % 10080 == 0 && minutes >= 10080) {
      final w = minutes ~/ 10080;
      return _isDe
          ? (w == 1 ? '1 Woche' : '$w Wochen')
          : _isEs
              ? (w == 1 ? '1 semana' : '$w semanas')
              : (w == 1 ? '1 week' : '$w weeks');
    }
    if (minutes % 1440 == 0 && minutes >= 1440) {
      final d = minutes ~/ 1440;
      return _isDe
          ? (d == 1 ? '1 Tag' : '$d Tage')
          : _isEs
              ? (d == 1 ? '1 día' : '$d días')
              : (d == 1 ? '1 day' : '$d days');
    }
    if (minutes % 60 == 0 && minutes >= 60) {
      final h = minutes ~/ 60;
      return _isDe
          ? (h == 1 ? '1 Stunde' : '$h Stunden')
          : _isEs
              ? (h == 1 ? '1 hora' : '$h horas')
              : (h == 1 ? '1 hour' : '$h hours');
    }
    return _isDe ? '$minutes Min.' : '$minutes min';
  }

  String get reminderCustomOffsets => _isDe
      ? 'Weitere Vorlaufzeiten'
      : _isEs
          ? 'Otros avisos previos'
          : 'More lead times';
  String get reminderAddOffset => _isDe
      ? 'Vorlaufzeit hinzufügen'
      : _isEs
          ? 'Añadir aviso previo'
          : 'Add lead time';
  String reminderOffsetBefore(String label) => _isDe
      ? '$label vorher'
      : _isEs
          ? '$label antes'
          : '$label before';
  String dueReminderTitle(String when) => _isDe
      ? 'Fällig $when'
      : _isEs
          ? 'Vence $when'
          : 'Due $when';
  String get overdueReminderTitle => _isDe
      ? 'Überfällig'
      : _isEs
          ? 'Atrasado'
          : 'Overdue';

  // Settings
  String get settingsTitle => _isDe
      ? 'Einstellungen'
      : _isEs
          ? 'Ajustes'
          : 'Settings';
  String get localModeBanner => _isDe
      ? 'Lokaler Modus aktiv: Deine Daten werden nur auf diesem Gerät gespeichert und nicht mit Nextcloud synchronisiert.'
      : _isEs
          ? 'Modo local activo: tus datos se guardan solo en este dispositivo y no se sincronizan con Nextcloud.'
          : 'Local mode active: your data is stored only on this device and not synced to Nextcloud.';
  String get localBoardSection => _isDe
      ? 'Lokales Board'
      : _isEs
          ? 'Tablero local'
          : 'Local board';
  String get localModeToggleLabel => _isDe
      ? 'Ohne Anmeldung lokal arbeiten'
      : _isEs
          ? 'Trabajar localmente sin iniciar sesión'
          : 'Work locally without login';
  String get localModeEnableTitle => _isDe
      ? 'Lokales Board aktivieren?'
      : _isEs
          ? '¿Activar tablero local?'
          : 'Enable local board?';
  String get localModeEnableContent => _isDe
      ? 'Es wird ein lokales Board erstellt. Es erfolgt keine Synchronisierung mit Nextcloud. Du kannst später wieder zu Nextcloud wechseln, indem du die Zugangsdaten erneut hinterlegst.'
      : _isEs
          ? 'Se creará un tablero local. No habrá sincronización con Nextcloud. Puedes volver a Nextcloud más tarde introduciendo tus credenciales nuevamente.'
          : 'A local board will be created. There is no synchronization with Nextcloud. You can switch back later by entering your credentials again.';
  String get enable => _isDe
      ? 'Aktivieren'
      : _isEs
          ? 'Activar'
          : 'Enable';
  String get nextcloudAccess => _isDe
      ? 'Konto'
      : _isEs
          ? 'Cuenta'
          : 'Account';
  String get urlPlaceholder => 'cloud.example.com';
  String get username => _isDe
      ? 'Benutzername'
      : _isEs
          ? 'Usuario'
          : 'Username';
  String get password => _isDe
      ? 'Passwort'
      : _isEs
          ? 'Contraseña'
          : 'Password';
  String get appPassword => _isDe
      ? 'App‑Passwort'
      : _isEs
          ? 'Contraseña de aplicación'
          : 'App password';
  String get appPasswordHint => _isDe
      ? 'Bei aktivierter Zwei‑Faktor‑Authentifizierung bitte in Nextcloud unter Einstellungen → Sicherheit ein App‑Passwort erzeugen und hier eintragen.'
      : _isEs
          ? 'Si tienes activada la verificación en dos pasos, crea una contraseña de aplicación en Nextcloud (Ajustes → Seguridad) y escríbela aquí.'
          : 'If two‑factor authentication is enabled, create an app password in Nextcloud (Settings → Security) and enter it here.';
  String get loginAndLoadBoards => _isDe
      ? 'Anmeldung testen & Boards laden'
      : _isEs
          ? 'Probar inicio y cargar tableros'
          : 'Test login & load boards';
  String get invalidServerAddress => _isDe
      ? 'Bitte eine gültige Server‑Adresse eingeben (z. B. cloud.example.com oder localhost).'
      : _isEs
          ? 'Introduce una dirección de servidor válida (p. ej., cloud.example.com o localhost).'
          : 'Please enter a valid server address (e.g., cloud.example.com or localhost).';
  String loginSuccessBoards(int count) => _isDe
      ? 'Anmeldung erfolgreich – $count Boards geladen'
      : _isEs
          ? 'Inicio correcto – $count tableros cargados'
          : 'Login successful – $count boards loaded';
  String initialSyncStarting(int count) => _isDe
      ? 'Initialer Abgleich läuft… ($count Boards)'
      : _isEs
          ? 'Sincronización inicial en curso… ($count tableros)'
          : 'Initial sync running… ($count boards)';
  String initialSyncProgress(int done, int total) => _isDe
      ? 'Initialer Abgleich: $done / $total'
      : _isEs
          ? 'Sincronización inicial: $done / $total'
          : 'Initial sync: $done / $total';
  String initialSyncDone(int count) => _isDe
      ? 'Initialer Abgleich abgeschlossen – $count Boards bereit'
      : _isEs
          ? 'Sincronización inicial terminada: $count tableros listos'
          : 'Initial sync finished – $count boards ready';
  // About
  String get appVersionLabel => _isDe
      ? 'Version'
      : _isEs
          ? 'Versión'
          : 'Version';
  // Card actions
  String get deleteCard => _isDe
      ? 'Karte löschen'
      : _isEs
          ? 'Eliminar tarjeta'
          : 'Delete card';
  String get confirmDeleteCard => _isDe
      ? 'Diese Karte wirklich löschen?'
      : _isEs
          ? '¿Eliminar esta tarjeta?'
          : 'Delete this card?';
  String get markDone => _isDe
      ? 'Als erledigt markieren'
      : _isEs
          ? 'Marcar como hecho'
          : 'Mark as done';
  String get markUndone => _isDe
      ? 'Als unerledigt markieren'
      : _isEs
          ? 'Marcar como no hecho'
          : 'Mark as undone';
  String get archiveCard => _isDe
      ? 'Karte archivieren'
      : _isEs
          ? 'Archivar tarjeta'
          : 'Archive card';
  String get unarchiveCard => _isDe
      ? 'Karte dearchivieren'
      : _isEs
          ? 'Desarchivar tarjeta'
          : 'Unarchive card';
  String get noDoneListFound => _isDe
      ? 'Keine "Erledigt"-Liste gefunden'
      : _isEs
          ? 'No se encontró lista "Hecho"'
          : 'No "Done" list found';
  // Boards / Lists
  String get addList => _isDe
      ? 'Liste hinzufügen'
      : _isEs
          ? 'Añadir lista'
          : 'Add list';
  String get listName => _isDe
      ? 'Listenname'
      : _isEs
          ? 'Nombre de la lista'
          : 'List name';
  String get addBoard => _isDe
      ? 'Board hinzufügen'
      : _isEs
          ? 'Añadir tablero'
          : 'Add board';
  String get boardName => _isDe
      ? 'Boardname'
      : _isEs
          ? 'Nombre del tablero'
          : 'Board name';
  // Search
  String get searchAllBoards => _isDe
      ? 'Suche in allen Boards'
      : _isEs
          ? 'Buscar en todos los tableros'
          : 'Search all boards';
  // Overview sections
  String get archivedBoards => _isDe
      ? 'Archivierte Boards'
      : _isEs
          ? 'Tableros archivados'
          : 'Archived boards';
  String get archivedBoardsInfo => _isDe
      ? 'Archivierte Boards können nur in der Nextcloud‑Deck Web‑Oberfläche dearchiviert werden.'
      : _isEs
          ? 'Los tableros archivados solo pueden desarchivarse en la interfaz web de Nextcloud Deck.'
          : 'Archived boards can only be unarchived in the Nextcloud Deck web interface.';
  String get searchingInProgress => _isDe
      ? 'Suche läuft…'
      : _isEs
          ? 'Buscando…'
          : 'Searching…';
  String searchingBoard(String title) => _isDe
      ? 'Durchsuche: $title'
      : _isEs
          ? 'Buscando: $title'
          : 'Searching: $title';
  String boardsProgress(int done, int total) => _isDe
      ? 'Boards: $done / $total'
      : _isEs
          ? 'Tableros: $done / $total'
          : 'Boards: $done / $total';
  String listsProgress(int done, int total) => _isDe
      ? 'Listen: $done / $total'
      : _isEs
          ? 'Listas: $done / $total'
          : 'Lists: $done / $total';
  String get serverNotFound => _isDe
      ? 'Server nicht gefunden — die Adresse konnte nicht aufgelöst werden. Bitte auf Tippfehler prüfen; manche Server sind nur mit „www." davor erreichbar.'
      : _isEs
          ? 'Servidor no encontrado: no se pudo resolver la dirección. Comprueba si hay errores tipográficos; algunos servidores solo funcionan con «www.» delante.'
          : 'Server not found — the address could not be resolved. Check for typos; some servers are only reachable with a leading "www.".';
  String get serverCooldownBanner => _isDe
      ? 'Der Server drosselt Anfragen — Synchronisierung pausiert kurz und startet automatisch wieder.'
      : _isEs
          ? 'El servidor está limitando las peticiones: la sincronización se pausa brevemente y se reanuda automáticamente.'
          : 'The server is rate-limiting requests — sync is paused briefly and resumes automatically.';
  // ---- Anhang-Verwaltung (2.6) ----
  String get attachmentDetails => _isDe
      ? 'Details'
      : _isEs
          ? 'Detalles'
          : 'Details';
  String get attachmentCopyTo => _isDe
      ? 'In andere Karte kopieren …'
      : _isEs
          ? 'Copiar a otra tarjeta…'
          : 'Copy to another card…';
  String get attachmentMoveTo => _isDe
      ? 'In andere Karte verschieben …'
      : _isEs
          ? 'Mover a otra tarjeta…'
          : 'Move to another card…';
  String get attachmentDetailName => _isDe
      ? 'Name'
      : _isEs
          ? 'Nombre'
          : 'Name';
  String get attachmentDetailStorage => _isDe
      ? 'Speicherort'
      : _isEs
          ? 'Ubicación'
          : 'Storage';
  String get attachmentDetailSize => _isDe
      ? 'Größe'
      : _isEs
          ? 'Tamaño'
          : 'Size';
  String get attachmentDetailType => _isDe
      ? 'Dateityp'
      : _isEs
          ? 'Tipo de archivo'
          : 'File type';
  String get attachmentDetailCreated => _isDe
      ? 'Hinzugefügt'
      : _isEs
          ? 'Añadido'
          : 'Added';
  String get attachmentDetailModified => _isDe
      ? 'Zuletzt geändert'
      : _isEs
          ? 'Última modificación'
          : 'Last modified';
  String get attachmentStoredInFiles => _isDe
      ? 'Nextcloud-Dateien (in der Dateien-App sichtbar)'
      : _isEs
          ? 'Archivos de Nextcloud (visible en la app Archivos)'
          : 'Nextcloud Files (visible in the Files app)';
  String get attachmentStoredInDeck => _isDe
      ? 'Interner Deck-Speicher (nicht in der Dateien-App sichtbar)'
      : _isEs
          ? 'Almacenamiento interno de Deck (no visible en Archivos)'
          : 'Internal Deck storage (not visible in Files)';
  String get attachmentDeleteTitle => _isDe
      ? 'Anhang löschen?'
      : _isEs
          ? '¿Eliminar adjunto?'
          : 'Delete attachment?';
  String attachmentDeleteHint(String name) => _isDe
      ? '„$name" wird von dieser Karte entfernt.'
      : _isEs
          ? '«$name» se eliminará de esta tarjeta.'
          : '"$name" will be removed from this card.';
  String attachmentDeleteFilesHint(String name) => _isDe
      ? '„$name" wird von dieser Karte entfernt. Die Datei selbst bleibt in deinen Nextcloud-Dateien erhalten.'
      : _isEs
          ? '«$name» se eliminará de esta tarjeta. El archivo permanece en tus archivos de Nextcloud.'
          : '"$name" will be removed from this card. The file itself stays in your Nextcloud Files.';
  String get attachmentSelectCard => _isDe
      ? 'Karte auswählen'
      : _isEs
          ? 'Seleccionar tarjeta'
          : 'Select card';
  String get attachmentNoTarget => _isDe
      ? 'Kein Ziel verfügbar'
      : _isEs
          ? 'Ningún destino disponible'
          : 'No target available';
  String get attachmentNoLists => _isDe
      ? 'Dieses Board hat (noch) keine Listen.'
      : _isEs
          ? 'Este tablero aún no tiene listas.'
          : 'This board has no lists (yet).';
  String get attachmentNoCards => _isDe
      ? 'In dieser Liste gibt es keine andere Karte.'
      : _isEs
          ? 'No hay otra tarjeta en esta lista.'
          : 'There is no other card in this list.';
  String get attachmentTransferFailedTitle => _isDe
      ? 'Nicht möglich'
      : _isEs
          ? 'No fue posible'
          : 'Not possible';
  String get attachmentTransferFailed => _isDe
      ? 'Der Anhang konnte nicht übertragen werden. Bitte später erneut versuchen.'
      : _isEs
          ? 'No se pudo transferir el adjunto. Inténtalo más tarde.'
          : 'The attachment could not be transferred. Please try again later.';
  String get attachmentCopiedTitle => _isDe
      ? 'Kopiert'
      : _isEs
          ? 'Copiado'
          : 'Copied';
  String get attachmentMovedTitle => _isDe
      ? 'Verschoben'
      : _isEs
          ? 'Movido'
          : 'Moved';
  String attachmentCopiedTo(String card) => _isDe
      ? 'Der Anhang wurde in „$card" kopiert.'
      : _isEs
          ? 'El adjunto se copió a «$card».'
          : 'The attachment was copied to "$card".';
  String attachmentMovedTo(String card) => _isDe
      ? 'Der Anhang wurde nach „$card" verschoben.'
      : _isEs
          ? 'El adjunto se movió a «$card».'
          : 'The attachment was moved to "$card".';
  String attachmentMovedButKept(String card) => _isDe
      ? 'Der Anhang liegt jetzt auch in „$card". Das Original konnte hier nicht entfernt werden und ist noch vorhanden.'
      : _isEs
          ? 'El adjunto ya está también en «$card». No se pudo eliminar el original aquí y sigue existiendo.'
          : 'The attachment is now also in "$card". The original could not be removed here and still exists.';

  // ---- Konto-Status (2.6) ----
  String accountSignedInAs(String user) => _isDe
      ? 'Angemeldet als $user'
      : _isEs
          ? 'Sesión iniciada como $user'
          : 'Signed in as $user';
  String get accountNotSignedIn => _isDe
      ? 'Nicht angemeldet'
      : _isEs
          ? 'Sin sesión iniciada'
          : 'Not signed in';
  String get accountNotSignedInHint => _isDe
      ? 'Melde dich unten mit deiner Nextcloud an.'
      : _isEs
          ? 'Inicia sesión abajo con tu Nextcloud.'
          : 'Sign in with your Nextcloud below.';
  String get accountRejected => _isDe
      ? 'Anmeldung abgelehnt'
      : _isEs
          ? 'Inicio de sesión rechazado'
          : 'Sign-in rejected';
  String get accountLocalMode => _isDe
      ? 'Lokaler Modus'
      : _isEs
          ? 'Modo local'
          : 'Local mode';
  String get accountLocalModeHint => _isDe
      ? 'Daten werden nur auf diesem Gerät gespeichert.'
      : _isEs
          ? 'Los datos solo se guardan en este dispositivo.'
          : 'Data is stored on this device only.';

  // ---- Login Flow v2 (2.6) ----
  String get loginWithBrowser => _isDe
      ? 'Mit Nextcloud anmelden'
      : _isEs
          ? 'Iniciar sesión con Nextcloud'
          : 'Sign in with Nextcloud';
  String get loginWithBrowserHint => _isDe
      ? 'Empfohlen: Die Anmeldung öffnet sich auf deiner Nextcloud-Seite — auch mit Zwei-Faktor-Authentifizierung. Ein App-Passwort wird automatisch erstellt.'
      : _isEs
          ? 'Recomendado: el inicio de sesión se abre en tu página de Nextcloud, también con autenticación de dos factores. La contraseña de aplicación se crea automáticamente.'
          : 'Recommended: sign-in opens on your Nextcloud page — two-factor authentication included. An app password is created automatically.';
  String get loginFlowStarting => _isDe
      ? 'Verbinde mit Server …'
      : _isEs
          ? 'Conectando con el servidor…'
          : 'Connecting to server…';
  String get loginFlowWaiting => _isDe
      ? 'Bitte im Browser anmelden und „Zugriff gewähren" tippen …'
      : _isEs
          ? 'Inicia sesión en el navegador y pulsa «Conceder acceso»…'
          : 'Please sign in in the browser and tap "Grant access"…';
  String get loginFlowReopen => _isDe
      ? 'Browser erneut öffnen'
      : _isEs
          ? 'Abrir navegador de nuevo'
          : 'Reopen browser';
  String get loginFlowReceived => _isDe
      ? 'Zugriff erhalten — lade Boards …'
      : _isEs
          ? 'Acceso concedido: cargando tableros…'
          : 'Access granted — loading boards…';
  String get loginFlowCancelled => _isDe
      ? 'Anmeldung abgebrochen.'
      : _isEs
          ? 'Inicio de sesión cancelado.'
          : 'Sign-in cancelled.';
  String get loginFlowTimeout => _isDe
      ? 'Die Anmeldung wurde nicht rechtzeitig abgeschlossen. Bitte erneut versuchen.'
      : _isEs
          ? 'El inicio de sesión no se completó a tiempo. Inténtalo de nuevo.'
          : 'Sign-in was not completed in time. Please try again.';
  String get loginFlowUnsupported => _isDe
      ? 'Dieser Server unterstützt die Browser-Anmeldung nicht. Bitte unten manuell mit App-Passwort anmelden.'
      : _isEs
          ? 'Este servidor no admite el inicio de sesión por navegador. Inicia sesión manualmente con una contraseña de aplicación.'
          : 'This server does not support browser sign-in. Please sign in manually with an app password below.';
  String get manualLoginToggle => _isDe
      ? 'Manuell mit App-Passwort anmelden'
      : _isEs
          ? 'Iniciar sesión manualmente con contraseña de aplicación'
          : 'Sign in manually with app password';
  String get passwordRequired => _isDe
      ? 'Bitte gib dein App-Passwort ein.'
      : _isEs
          ? 'Introduce tu contraseña de aplicación.'
          : 'Please enter your app password.';
  String get loginFailedAuth => _isDe
      ? 'Anmeldung abgelehnt (401). Bitte prüfe Benutzername und Passwort. Bei aktivierter Zwei-Faktor-Authentifizierung MUSS ein App-Passwort verwendet werden (Nextcloud → Einstellungen → Sicherheit → App-Passwort erzeugen).'
      : _isEs
          ? 'Inicio de sesión rechazado (401). Comprueba usuario y contraseña. Con la autenticación de dos factores activada DEBES usar una contraseña de aplicación (Nextcloud → Ajustes → Seguridad).'
          : 'Login rejected (401). Please check username and password. With two-factor authentication enabled you MUST use an app password (Nextcloud → Settings → Security → create app password).';
  String get loginFailedThrottle => _isDe
      ? 'Der Server drosselt Anmeldeversuche (429) — vermutlich nach früheren Fehlversuchen. Bitte einige Minuten warten und dann erneut versuchen.'
      : _isEs
          ? 'El servidor está limitando los intentos de inicio de sesión (429). Espera unos minutos y vuelve a intentarlo.'
          : 'The server is throttling login attempts (429) — likely after earlier failed attempts. Please wait a few minutes and try again.';
  String get authFailedBanner => _isDe
      ? 'Anmeldung abgelehnt — bitte Zugangsdaten in den Einstellungen prüfen. Synchronisierung pausiert.'
      : _isEs
          ? 'Inicio de sesión rechazado: comprueba tus credenciales en Ajustes. Sincronización en pausa.'
          : 'Sign-in rejected — please check your credentials in Settings. Sync is paused.';
  String loginOkPartial(int total, int failed) => _isDe
      ? 'Login OK – $total Boards geladen, aber die Karten von $failed Board(s) fehlen noch. Der Server drosselt vermutlich (z. B. nach einem Login-Fehlversuch). Bitte kurz warten und erneut auf „Anmeldung testen & Boards laden" tippen.'
      : _isEs
          ? 'Inicio de sesión correcto: $total tableros cargados, pero faltan las tarjetas de $failed tablero(s). El servidor probablemente está limitando las peticiones. Espera un momento y vuelve a pulsar el botón.'
          : 'Login OK – $total boards loaded, but cards for $failed board(s) are still missing. The server is probably rate-limiting (e.g. after a failed login attempt). Please wait a moment and tap the button again.';
  String loginOkComplete(int total) => _isDe
      ? 'Angemeldet. $total ${total == 1 ? 'Board' : 'Boards'} geladen.'
      : _isEs
          ? 'Sesión iniciada. $total ${total == 1 ? 'tablero cargado' : 'tableros cargados'}.'
          : 'Signed in. $total ${total == 1 ? 'board' : 'boards'} loaded.';
  String get bootConnecting => _isDe
      ? 'Verbinde mit dem Server …'
      : _isEs
          ? 'Conectando con el servidor…'
          : 'Connecting to the server…';
  String get bootLoading => _isDe
      ? 'Lade Boards und Karten …'
      : _isEs
          ? 'Cargando tableros y tarjetas…'
          : 'Loading boards and cards…';
  String get bootPreparing => _isDe
      ? 'Bereite die Ansicht vor …'
      : _isEs
          ? 'Preparando la vista…'
          : 'Preparing the view…';
  String get commentFailed => _isDe
      ? 'Kommentar konnte nicht gesendet werden. Dein Text ist noch da.'
      : _isEs
          ? 'No se pudo enviar el comentario. Tu texto sigue aquí.'
          : 'Couldn’t send the comment. Your text is still here.';
  String get cardsNotLoadedYet => _isDe
      ? 'Die Karten konnten noch nicht geladen werden — der Server war eventuell kurz überlastet. Sie werden automatisch nachgeladen.'
      : _isEs
          ? 'Aún no se pudieron cargar las tarjetas; puede que el servidor estuviera sobrecargado. Se recargarán automáticamente.'
          : 'Cards could not be loaded yet — the server may have been briefly overloaded. They will be reloaded automatically.';
  String get archiveModeBanner => _isDe
      ? 'Archiv-Ansicht aktiv — es werden nur archivierte Karten angezeigt.'
      : _isEs
          ? 'Vista de archivo activa: solo se muestran tarjetas archivadas.'
          : 'Archive view active — only archived cards are shown.';
  String get loginOkNoBoards => _isDe
      ? 'Login ok – keine Boards gefunden'
      : _isEs
          ? 'Inicio ok – no se encontraron tableros'
          : 'Login ok – no boards found';
  String errorMsg(String msg) => _isDe
      ? 'Fehler: $msg'
      : _isEs
          ? 'Error: $msg'
          : 'Error: $msg';
  String get activeBoardSection => _isDe
      ? 'Standard Board'
      : _isEs
          ? 'Tablero predeterminado'
          : 'Default Board';
  String get startupBoardChoice => _isDe
      ? 'Beim Start laden'
      : _isEs
          ? 'Al iniciar cargar'
          : 'On launch load';
  String get startupBoardDefault => _isDe
      ? 'Standard‑Board'
      : _isEs
          ? 'Tablero predeterminado'
          : 'Default board';
  String get startupBoardLast => _isDe
      ? 'Zuletzt aktives Board'
      : _isEs
          ? 'Último tablero activo'
          : 'Last active board';
  String get startupBoardHelp => _isDe
      ? 'Wähle, welches Board beim App‑Start geöffnet wird.'
      : _isEs
          ? 'Elige qué tablero se abre al iniciar la app.'
          : 'Choose which board opens when the app starts.';
  String get noBoardsPleaseTest => _isDe
      ? 'Keine Boards geladen. Bitte Login testen.'
      : _isEs
          ? 'No hay tableros cargados. Por favor, prueba el inicio de sesión.'
          : 'No boards loaded. Please test login.';
  String get appearance => _isDe
      ? 'Darstellung'
      : _isEs
          ? 'Apariencia'
          : 'Appearance';
  String get themeMode => _isDe
      ? 'Theme'
      : _isEs
          ? 'Tema'
          : 'Theme';
  String get themeModeHelp => _isDe
      ? 'Hell/Dunkel sind fest. „System“ folgt automatisch dem System-Theme.'
      : _isEs
          ? 'Claro/Oscuro son fijos. “Sistema” sigue el tema del sistema.'
          : 'Light/Dark are fixed. “System” follows the system theme.';
  String get themeLight => _isDe
      ? 'Hell'
      : _isEs
          ? 'Claro'
          : 'Light';
  String get themeDark => _isDe
      ? 'Dunkel'
      : _isEs
          ? 'Oscuro'
          : 'Dark';
  String get themeSystem => _isDe
      ? 'System'
      : _isEs
          ? 'Sistema'
          : 'System';
  String get boardBandMode => _isDe
      ? 'Hintergrundband zwischen Listen'
      : _isEs
          ? 'Banda de fondo entre columnas'
          : 'Background band between columns';
  String get boardBandNextcloud => _isDe
      ? 'Nextcloud-Farbe'
      : _isEs
          ? 'Color de Nextcloud'
          : 'Nextcloud color';
  String get boardBandHidden => _isDe
      ? 'Ausblenden'
      : _isEs
          ? 'Ocultar'
          : 'Hidden';
  String get boardBandHelp => _isDe
      ? 'Legt fest, ob das Hintergrundband die Board-Farbe aus Nextcloud nutzt oder ausgeblendet wird.'
      : _isEs
          ? 'Controla si la banda de fondo usa el color del tablero de Nextcloud o se oculta.'
          : 'Controls whether the background band uses the board color from Nextcloud or is hidden.';
  String get smartColors => _isDe
      ? 'Intelligente Farben'
      : _isEs
          ? 'Colores inteligentes'
          : 'Smart colors';
  String get smartColorsHelp => _isDe
      ? 'Wenn aktiviert, passen sich Listenhintergründe automatisch der Listenbezeichnung an (z. B. "Done" → grün). Wenn deaktiviert, sind Listenhintergründe neutral. Kartenfarben werden separat eingestellt.'
      : _isEs
          ? 'Si está activado, los fondos de las columnas se ajustan automáticamente al nombre de la columna (p. ej., "Done" → verde). Si está desactivado, los fondos son neutros. Los colores de las tarjetas se configuran por separado.'
          : 'If enabled, column backgrounds adapt to status keywords (e.g., "Done" → green). If disabled, backgrounds are neutral. Card colors are configured separately.';
  String get cardColorsFromLabels => _isDe
      ? 'Kartenfarben aus Labels'
      : _isEs
          ? 'Colores de tarjetas desde etiquetas'
          : 'Card colors from labels';
  String get cardColorsFromLabelsHelp => _isDe
      ? 'Wenn aktiviert, nutzen Karten die Farbe des ersten Labels. Wenn deaktiviert, sind Karten neutral gefärbt.'
      : _isEs
          ? 'Si está activado, las tarjetas usan el color de la primera etiqueta. Si está desactivado, las tarjetas son neutras.'
          : 'If enabled, cards use the first label color. If disabled, cards are neutral.';
  String get descriptionLabel => _isDe
      ? 'Beschreibung'
      : _isEs
          ? 'Descripción'
          : 'Description';
  String get showDescriptionAlways => _isDe
      ? 'Beschreibungstext immer anzeigen'
      : _isEs
          ? 'Mostrar siempre la descripción'
          : 'Always show description';
  String get descriptionPlaceholder => _isDe
      ? 'Beschreibung (Markdown, wie in Nextcloud Deck)'
      : _isEs
          ? 'Descripción (Markdown, como en Nextcloud Deck)'
          : 'Description (Markdown, like in Nextcloud Deck)';
  String get showDescriptionHelp => _isDe
      ? 'Wenn eingeschaltet, wird der Beschreibungstext auf Karten angezeigt (max. 200 Zeichen). Wenn ausgeschaltet, erscheint stattdessen ein kleines Text-Icon, sofern eine Beschreibung vorhanden ist.'
      : _isEs
          ? 'Si está activado, el texto de descripción se muestra en las tarjetas (máx. 200 caracteres). Si está desactivado, aparece un pequeño icono de texto si hay descripción.'
          : 'If enabled, the description text is shown on cards (max 200 chars). If disabled, a small text icon appears when a description exists.';
  String get removeDate => _isDe
      ? 'Datum entfernen'
      : _isEs
          ? 'Eliminar fecha'
          : 'Remove date';
  String get overviewShowBoardInfo => _isDe
      ? 'Informationen der Boards in Übersicht anzeigen'
      : _isEs
          ? 'Mostrar información de los tableros en el resumen'
          : 'Show board information in overview';
  String get overviewShowBoardInfoHelp => _isDe
      ? 'Bei vielen Boards abschalten, um die Ladegeschwindigkeit der Übersicht zu verbessern.'
      : _isEs
          ? 'Desactívalo con muchos tableros para mejorar la velocidad de carga del resumen.'
          : 'Disable with many boards to improve overview loading speed.';
  String get developer => _isDe
      ? 'Entwicklung'
      : _isEs
          ? 'Desarrollo'
          : 'Developer';
  String get enableNetworkLogs => _isDe
      ? 'Netzwerk-Logs aktivieren'
      : _isEs
          ? 'Activar registros de red'
          : 'Enable network logs';
  String get viewLogs => _isDe
      ? 'Logs ansehen'
      : _isEs
          ? 'Ver registros'
          : 'View logs';
  String themeLabel(int i) => _isDe
      ? 'Theme $i'
      : _isEs
          ? 'Tema $i'
          : 'Theme $i';
  // Settings – Performance / Startup
  String get performance => _isDe
      ? 'Performance'
      : _isEs
          ? 'Rendimiento'
          : 'Performance';
  String get startupPage => _isDe
      ? 'Startseite'
      : _isEs
          ? 'Página de inicio'
          : 'Startup page';
  String get bgPreloadLabel => _isDe
      ? 'Hintergrund: Listen vorladen (schont Server, lädt ohne Karten)'
      : _isEs
          ? 'Segundo plano: precargar columnas (ahorra servidor, sin tarjetas)'
          : 'Background: preload columns (saves server, no cards)';
  String get bgPreloadShort => _isDe
      ? 'Listen vorladen'
      : _isEs
          ? 'Precargar columnas'
          : 'Preload columns';
  String get bgPreloadHelp => _isDe
      ? 'Lädt im Hintergrund nur die Listen (Stacks) aller Boards in den Cache. Karten werden weiterhin nur bei Bedarf geladen.'
      : _isEs
          ? 'Carga en segundo plano solo las columnas (stacks) de todos los tableros en caché. Las tarjetas se cargan bajo demanda.'
          : 'Preloads only columns (stacks) of all boards into cache. Cards still load on demand.';
  String get bgPreloadHelpShort => _isDe
      ? 'Hintergrund: nur Listen laden.'
      : _isEs
          ? 'Segundo plano: solo columnas.'
          : 'Background: columns only.';
  String get fullSyncManualHint => _isDe
      ? 'Hinweis: Die vollständige Synchronisation aller Boards läuft nur manuell über „Anstehend“ → Aktualisieren. Für normales Arbeiten wird nichts automatisch gestartet.'
      : _isEs
          ? 'Aviso: La sincronización completa de todos los tableros solo se ejecuta manualmente desde “Próximas” → Actualizar. No se inicia automáticamente durante el trabajo normal.'
          : 'Note: Full sync across all boards runs only when manually triggered from “Upcoming” → Refresh. Nothing runs automatically during normal work.';
  String get perBoardSyncInterval => _isDe
      ? 'Sync-Intervall für aktives Board'
      : _isEs
          ? 'Intervalo de sincronización del tablero activo'
          : 'Sync interval for active board';
  String get perBoardSyncIntervalHelp => _isDe
      ? 'Speichert ein Intervall pro Board. Der große Hintergrundsync bleibt deaktiviert; gezielte Board-Syncs können diese Vorgabe nutzen.'
      : _isEs
          ? 'Guarda un intervalo por tablero. La sincronización grande en segundo plano permanece desactivada; las sincronizaciones específicas pueden usar este valor.'
          : 'Stores an interval per board. The large background sync remains disabled; targeted board syncs can use this preference.';
  String get syncIntervalManual => _isDe
      ? 'Manuell'
      : _isEs
          ? 'Manual'
          : 'Manual';
  String get upcomingProgressHelp => _isDe
      ? 'Hinweis zu „Anstehende Karten“: Die Anzeige neben dem Titel (z. B. 4 / 12) zeigt den Fortschritt eines Hintergrund-Scans über alle Boards. Mit langem Druck auf den Aktualisieren-Button wird ein vollständiger Scan gestartet.'
      : _isEs
          ? 'Nota sobre “Próximas”: La indicación junto al título (p. ej. 4 / 12) muestra el progreso de un escaneo en segundo plano por todos los tableros. Una pulsación larga en actualizar inicia un escaneo completo.'
          : 'Note on “Upcoming”: The indicator next to the title (e.g., 4 / 12) shows background scan progress across all boards. Long-press refresh to run a full scan.';
  String get clearLocalData => _isDe
      ? 'Lokale Daten löschen'
      : _isEs
          ? 'Borrar datos locales'
          : 'Clear local data';
  String get clearLocalDataHelp => _isDe
      ? 'Entfernt zwischengespeicherte Boards und Karten und startet eine neue Synchronisierung.'
      : _isEs
          ? 'Elimina los tableros y tarjetas en caché y realiza una sincronización nueva.'
          : 'Removes cached boards and cards and triggers a fresh sync.';
  String get clearLocalDataConfirmTitle => _isDe
      ? 'Lokale Daten wirklich löschen?'
      : _isEs
          ? '¿Borrar datos locales?'
          : 'Clear local data?';
  String get clearLocalDataConfirmMessage => _isDe
      ? 'Alle zwischengespeicherten Boards und Karten werden entfernt. Deine Anmeldung bleibt erhalten.'
      : _isEs
          ? 'Se eliminarán los tableros y tarjetas en caché. Tu inicio de sesión permanece guardado.'
          : 'Cached boards and cards will be removed. Your login stays saved.';
  String get clearLocalDataConfirmAction => _isDe
      ? 'Löschen'
      : _isEs
          ? 'Borrar'
          : 'Clear';
  String get helpContact => _isDe
      ? 'Bei Fragen, Problemen oder eigenen Projektideen jederzeit Mail an holger@heidkamp.dev'
      : _isEs
          ? 'Para preguntas, problemas o ideas de tus propios proyectos, envía un correo a holger@heidkamp.dev'
          : 'For questions, problems or your own project ideas, feel free to email holger@heidkamp.dev';
  String get help => _isDe
      ? 'Hilfe'
      : _isEs
          ? 'Ayuda'
          : 'Help';
  String get helpQuickStartTitle => _isDe
      ? 'Schnellstart'
      : _isEs
          ? 'Inicio rapido'
          : 'Quick start';
  String get helpQuickStartBody => _isDe
      ? 'Serveradresse, Benutzername und App-Passwort eingeben und auf "Login & Boards laden" tippen. Die Boards werden aus Nextcloud Deck geladen.'
      : _isEs
          ? 'Introduce servidor, usuario y contrasena de app y toca "Iniciar sesion y cargar tableros". Los tableros se cargan desde Nextcloud Deck.'
          : 'Enter server, username, and app password, then tap "Login & load boards". Boards are loaded from Nextcloud Deck.';
  String get helpTipsTitle => _isDe
      ? 'Tipps'
      : _isEs
          ? 'Consejos'
          : 'Tips';
  String get helpTipsBody => _isDe
      ? 'Im Board kannst du Listen und Aktionen ueber das Burger-Menue verwalten. Benachrichtigungen findest du weiter unten in den Einstellungen.'
      : _isEs
          ? 'En el tablero puedes gestionar listas y acciones desde el menu hamburguesa. Las notificaciones estan mas abajo en ajustes.'
          : 'In boards you can manage lists and actions from the burger menu. Notifications are further down in settings.';
  String get upcomingSingleColumnLabel => _isDe
      ? 'Anstehend einspaltig anzeigen'
      : _isEs
          ? 'Mostrar Próximas en una sola columna'
          : 'Show Upcoming as single column';
  String get upcomingSingleColumnHelp => _isDe
      ? 'Zeigt alle Karten untereinander, getrennt nach Abschnitten (Überfällig, Heute, Morgen, Nächste 7 Tage, Später).'
      : _isEs
          ? 'Muestra todas las tarjetas de arriba a abajo por secciones (Vencidas, Hoy, Mañana, Próximos 7 días, Más tarde).'
          : 'Shows all cards top-to-bottom by sections (Overdue, Today, Tomorrow, Next 7 days, Later).';
  String get showOnlyMyCardsLabel => _isDe
      ? 'Immer nur meine Karten anzeigen'
      : _isEs
          ? 'Mostrar solo mis tarjetas'
          : 'Always show only my cards';
  String get showOnlyMyCardsHelp => _isDe
      ? 'Filtert Anstehend und Boards auf Karten, die dir zugewiesen sind.'
      : _isEs
          ? 'Filtra Próximas y tableros a las tarjetas asignadas a ti.'
          : 'Filters Upcoming and boards to cards assigned to you.';
  String get cacheBoardsLocalLabel => _isDe
      ? 'Boards lokal speichern (schnelles Wiederöffnen, nur geänderte Boards prüfen)'
      : _isEs
          ? 'Guardar tableros localmente (apertura rápida, solo comprobar tableros cambiados)'
          : 'Store boards locally (fast reopen, only check changed boards)';
  String get cacheBoardsLocalShort => _isDe
      ? 'Boards lokal speichern'
      : _isEs
          ? 'Guardar tableros localmente'
          : 'Store boards locally';
  String get cacheBoardsLocalHelp => _isDe
      ? 'Speichert Boards lokal und nutzt ETags, um beim Start nur geänderte Boards neu zu prüfen. Deaktivieren, wenn dein Server keine ETags liefert.'
      : _isEs
          ? 'Guarda los tableros localmente y usa ETags para comprobar solo los tableros cambiados al iniciar. Desactívalo si tu servidor no proporciona ETags.'
          : 'Stores boards locally and uses ETags to check only changed boards on launch. Disable if your server does not provide ETags.';
  String get cacheBoardsLocalHelpShort => _isDe
      ? 'Nur geänderte Boards prüfen (ETag).'
      : _isEs
          ? 'Solo tableros cambiados (ETag).'
          : 'Only changed boards (ETag).';
  // Overview – cache indicator
  String get cacheLabel => _isDe
      ? 'Cache'
      : _isEs
          ? 'Caché'
          : 'Cache';
  // Language
  String get language => _isDe
      ? 'Sprache'
      : _isEs
          ? 'Idioma'
          : 'Language';
  String get supportAndData => _isDe
      ? 'Support & Daten'
      : _isEs
          ? 'Soporte y datos'
          : 'Support & Data';
  String get systemLanguage => _isDe
      ? 'System'
      : _isEs
          ? 'Sistema'
          : 'System';
  String get german => _isDe
      ? 'Deutsch'
      : _isEs
          ? 'Alemán'
          : 'German';
  String get english => _isDe
      ? 'Englisch'
      : _isEs
          ? 'Inglés'
          : 'English';
  String get spanish => _isDe
      ? 'Spanisch'
      : _isEs
          ? 'Español'
          : 'Spanish';
  // Security / Network
  String get httpsEnforcedInfo => _isDe
      ? 'Next Deck nutzt immer HTTPS. Kein Protokoll (http/https) eingeben.'
      : _isEs
          ? 'Next Deck usa siempre HTTPS. No introduzcas protocolo (http/https).'
          : 'Next Deck always uses HTTPS. Do not enter a protocol (http/https).';
  // Navigation
  String get navUpcoming => _isDe
      ? 'Anstehend'
      : _isEs
          ? 'Próximas'
          : 'Upcoming';
  String get upcomingTitle => _isDe
      ? 'Anstehende Karten'
      : _isEs
          ? 'Tarjetas próximas'
          : 'Upcoming cards';
  String get noDueCards => _isDe
      ? 'Keine fälligen Karten'
      : _isEs
          ? 'No hay tarjetas con vencimiento'
          : 'No due cards';
  String get navBoard => _isDe
      ? 'Board'
      : _isEs
          ? 'Tablero'
          : 'Board';
  // Upcoming sections
  String get today => _isDe
      ? 'Heute'
      : _isEs
          ? 'Hoy'
          : 'Today';
  String get tomorrow => _isDe
      ? 'Morgen'
      : _isEs
          ? 'Mañana'
          : 'Tomorrow';
  String get next7Days => _isDe
      ? 'Nächste 7 Tage'
      : _isEs
          ? 'Próximos 7 días'
          : 'Next 7 days';
  String get later => _isDe
      ? 'Später'
      : _isEs
          ? 'Más tarde'
          : 'Later';
  String get noDueLabel => _isDe
      ? 'Ohne Fälligkeit'
      : _isEs
          ? 'Sin fecha límite'
          : 'No due date';
  // Issue #86.3: PDF im QuickLook-Editor bearbeitet → als neue Version anhängen
  String get attachEditedTitle => _isDe
      ? 'Änderungen anhängen?'
      : _isEs
          ? '¿Adjuntar cambios?'
          : 'Attach changes?';
  String get attachEditedMessage => _isDe
      ? 'Du hast die Datei bearbeitet. Soll die bearbeitete Version als neuer Anhang an die Karte gehängt werden? Das Original bleibt erhalten.'
      : _isEs
          ? 'Has editado el archivo. ¿Quieres adjuntar la versión editada como nuevo adjunto? El original se conserva.'
          : 'You edited this file. Attach the edited version as a new attachment? The original is kept.';
  String get attachAsNewVersion => _isDe
      ? 'Als neue Version anhängen'
      : _isEs
          ? 'Adjuntar como nueva versión'
          : 'Attach as new version';
  String get discardChanges => _isDe
      ? 'Verwerfen'
      : _isEs
          ? 'Descartar'
          : 'Discard';
  // 2.7: Kartenansicht
  String get addDescription => _isDe
      ? 'Beschreibung hinzufügen'
      : _isEs
          ? 'Añadir descripción'
          : 'Add description';
  String get editDone => _isDe
      ? 'Fertig'
      : _isEs
          ? 'Listo'
          : 'Done';
  String get addValue => _isDe
      ? 'Hinzufügen'
      : _isEs
          ? 'Añadir'
          : 'Add';
  String get cardDone => _isDe
      ? 'Erledigt'
      : _isEs
          ? 'Hecho'
          : 'Done';
  String get savingLabel => _isDe
      ? 'Speichert …'
      : _isEs
          ? 'Guardando …'
          : 'Saving …';
  String get notSaved => _isDe
      ? 'Nicht gespeichert'
      : _isEs
          ? 'No guardado'
          : 'Not saved';
  String get retrySave => _isDe
      ? 'Erneut'
      : _isEs
          ? 'Reintentar'
          : 'Retry';
  String tasksProgress(int done, int total) => _isDe
      ? '$done von $total erledigt'
      : _isEs
          ? '$done de $total hechas'
          : '$done of $total done';
  String get conflictTitle => _isDe
      ? 'Karte wurde geändert'
      : _isEs
          ? 'La tarjeta ha cambiado'
          : 'Card was changed';
  String conflictMessage(String who, String when) => _isDe
      ? '$who hat denselben Text geändert ($when). Welche Fassung soll bleiben?'
      : _isEs
          ? '$who cambió el mismo texto ($when). ¿Qué versión se conserva?'
          : '$who changed the same text ($when). Which version should be kept?';
  String get conflictLoadLatest => _isDe
      ? 'Andere Fassung laden'
      : _isEs
          ? 'Cargar la otra versión'
          : 'Load other version';
  String get conflictOverwrite => _isDe
      ? 'Meine Fassung behalten'
      : _isEs
          ? 'Conservar mi versión'
          : 'Keep my version';
  String get deleteCommentTitle => _isDe
      ? 'Kommentar löschen?'
      : _isEs
          ? '¿Eliminar comentario?'
          : 'Delete comment?';
  String get fmtMore => _isDe
      ? 'Weitere Formate'
      : _isEs
          ? 'Más formatos'
          : 'More formats';
  String get fmtBold => _isDe
      ? 'Fett'
      : _isEs
          ? 'Negrita'
          : 'Bold';
  String get fmtItalic => _isDe
      ? 'Kursiv'
      : _isEs
          ? 'Cursiva'
          : 'Italic';
  String get fmtStrike => _isDe
      ? 'Durchgestrichen'
      : _isEs
          ? 'Tachado'
          : 'Strikethrough';
  String get fmtCode => _isDe
      ? 'Code'
      : _isEs
          ? 'Código'
          : 'Code';
  String get fmtLink => _isDe
      ? 'Link'
      : _isEs
          ? 'Enlace'
          : 'Link';
  String get fmtBullets => _isDe
      ? 'Aufzählung'
      : _isEs
          ? 'Lista con viñetas'
          : 'Bulleted list';
  String get fmtNumbers => _isDe
      ? 'Nummerierte Liste'
      : _isEs
          ? 'Lista numerada'
          : 'Numbered list';
  String get fmtTask => _isDe
      ? 'Aufgabe'
      : _isEs
          ? 'Tarea'
          : 'Task';
  String get fmtQuote => _isDe
      ? 'Zitat'
      : _isEs
          ? 'Cita'
          : 'Quote';
  String get fmtDetails => _isDe
      ? 'Aufklappbereich'
      : _isEs
          ? 'Sección plegable'
          : 'Collapsible section';
  String get changeAccount => _isDe
      ? 'Konto wechseln'
      : _isEs
          ? 'Cambiar de cuenta'
          : 'Switch account';
  String get signOut => _isDe
      ? 'Abmelden'
      : _isEs
          ? 'Cerrar sesión'
          : 'Sign out';
  String get signOutTitle => _isDe
      ? 'Abmelden?'
      : _isEs
          ? '¿Cerrar sesión?'
          : 'Sign out?';
  String get signOutMessage => _isDe
      ? 'Zugangsdaten und lokale Kopien werden von diesem Gerät entfernt. Deine Karten bleiben auf dem Server.'
      : _isEs
          ? 'Se eliminan de este dispositivo los datos de acceso y las copias locales. Tus tarjetas permanecen en el servidor.'
          : 'Your login and local copies are removed from this device. Your cards stay on the server.';
  String get iosBlocked => _isDe
      ? 'iOS blockiert Mitteilungen'
      : _isEs
          ? 'iOS bloquea las notificaciones'
          : 'iOS is blocking notifications';
  String get toSettings => _isDe
      ? 'Zu Einstellungen'
      : _isEs
          ? 'Abrir ajustes'
          : 'Open settings';
  String get later2 => _isDe
      ? 'Später'
      : _isEs
          ? 'Más tarde'
          : 'Later';
  String get openAction => _isDe
      ? 'Öffnen'
      : _isEs
          ? 'Abrir'
          : 'Open';
  String get notifSource => _isDe
      ? 'Quelle'
      : _isEs
          ? 'Fuente'
          : 'Source';
  String get notifSourceActivity => _isDe
      ? 'Aktivitäten'
      : _isEs
          ? 'Actividad'
          : 'Activity';
  String get notifSourceNotifications => _isDe
      ? 'Mitteilungen'
      : _isEs
          ? 'Notificaciones'
          : 'Notifications';
  String get notifSourceBoth => _isDe
      ? 'Beide'
      : _isEs
          ? 'Ambas'
          : 'Both';
  String get notifWhich => _isDe
      ? 'Worüber benachrichtigen?'
      : _isEs
          ? '¿Sobre qué notificar?'
          : 'What to notify about?';
  String get notifInterval => _isDe
      ? 'Prüf-Intervall'
      : _isEs
          ? 'Intervalo de comprobación'
          : 'Check interval';
  String get syncAllBoards => _isDe
      ? 'Standard für alle Boards'
      : _isEs
          ? 'Valor para todos los tableros'
          : 'Default for all boards';
  String get syncOtherBoards => _isDe
      ? 'Weitere Boards'
      : _isEs
          ? 'Otros tableros'
          : 'Other boards';
  String get offLabel => _isDe
      ? 'Aus'
      : _isEs
          ? 'No'
          : 'Off';
  String get defaultLabel => _isDe
      ? 'Standard'
      : _isEs
          ? 'Normal'
          : 'Default';
  String get notifSourceHelp => _isDe
      ? '„Aktivitäten“ funktioniert auch neben der Nextcloud-App. „Mitteilungen“ kann ausbleiben, wenn die Nextcloud-App sie zuerst abholt.'
      : _isEs
          ? '«Actividad» también funciona junto a la app de Nextcloud. «Notificaciones» puede fallar si la app de Nextcloud las recoge antes.'
          : '“Activity” also works alongside the Nextcloud app. “Notifications” can go missing if the Nextcloud app picks them up first.';
  String get notifIntervalHelp => _isDe
      ? 'Gilt bei geöffneter App. Im Hintergrund entscheidet iOS, meist alle 15 bis 60 Minuten.'
      : _isEs
          ? 'Se aplica con la app abierta. En segundo plano decide iOS, normalmente cada 15 a 60 minutos.'
          : 'Applies while the app is open. In the background iOS decides, usually every 15 to 60 minutes.';
  String get syncHelp => _isDe
      ? 'Wie oft die App Änderungen am geöffneten Board vom Server holt.'
      : _isEs
          ? 'Con qué frecuencia la app obtiene del servidor los cambios del tablero abierto.'
          : 'How often the app fetches changes for the open board from the server.';
  String get syncOffHelp => _isDe
      ? 'Bei „Aus“ aktualisierst du selbst: in „Anstehend“ die Liste nach unten ziehen.'
      : _isEs
          ? 'Con «No» actualizas tú: desliza hacia abajo la lista en Próximos.'
          : 'With “Off” you refresh yourself: pull down the list in Upcoming.';
  String get iosBlockedHelp => _isDe
      ? 'Bitte erlaube Mitteilungen für Next Deck in den iOS-Einstellungen.'
      : _isEs
          ? 'Permite las notificaciones de Next Deck en los Ajustes de iOS.'
          : 'Please allow notifications for Next Deck in iOS Settings.';
  String get iosNotifAllowed => _isDe
      ? 'In iOS erlaubt'
      : _isEs
          ? 'Permitidas en iOS'
          : 'Allowed in iOS';
  String get fAssigned => _isDe
      ? 'Karten an mich zugewiesen'
      : _isEs
          ? 'Tarjetas asignadas a mí'
          : 'Cards assigned to me';
  String get fMention => _isDe
      ? 'Erwähnungen'
      : _isEs
          ? 'Menciones'
          : 'Mentions';
  String get fComment => _isDe
      ? 'Neue Kommentare'
      : _isEs
          ? 'Nuevos comentarios'
          : 'New comments';
  String get fShare => _isDe
      ? 'Geteilte Boards und Karten'
      : _isEs
          ? 'Tableros y tarjetas compartidos'
          : 'Shared boards and cards';
  String get fUpdates => _isDe
      ? 'Sonstige Deck-Aktivität'
      : _isEs
          ? 'Otra actividad de Deck'
          : 'Other Deck activity';
  String get syncSection => _isDe
      ? 'Synchronisation'
      : _isEs
          ? 'Sincronización'
          : 'Sync';
  String get helpAndInfo => _isDe
      ? 'Hilfe & Info'
      : _isEs
          ? 'Ayuda e información'
          : 'Help and info';
  String get advanced => _isDe
      ? 'Erweitert'
      : _isEs
          ? 'Avanzado'
          : 'Advanced';
  String get noPreview => _isDe
      ? 'Keine Vorschau verfügbar'
      : _isEs
          ? 'Vista previa no disponible'
          : 'No preview available';
  String get assignNotMember => _isDe
      ? 'Diese Person ist kein Mitglied des Boards.'
      : _isEs
          ? 'Esta persona no es miembro del tablero.'
          : 'This person is not a member of the board.';
  String get assignFailed => _isDe
      ? 'Zuweisung fehlgeschlagen'
      : _isEs
          ? 'No se pudo asignar'
          : 'Could not assign';
  String get showAllCards => _isDe
      ? 'Alle Karten anzeigen'
      : _isEs
          ? 'Mostrar todas las tarjetas'
          : 'Show all cards';
  String get nothingUpcoming => _isDe
      ? 'Nichts offen'
      : _isEs
          ? 'Nada pendiente'
          : 'Nothing open';
  String get noBoardsYet => _isDe
      ? 'Noch keine Boards geladen'
      : _isEs
          ? 'Aún no hay tableros cargados'
          : 'No boards loaded yet';
  String get noSearchResults => _isDe
      ? 'Keine Treffer'
      : _isEs
          ? 'Sin resultados'
          : 'No results';
  String get boardMenu => _isDe
      ? 'Board-Menü'
      : _isEs
          ? 'Menú del tablero'
          : 'Board menu';
  String get addCard => _isDe
      ? 'Karte hinzufügen'
      : _isEs
          ? 'Añadir tarjeta'
          : 'Add card';
  String get createCardFailed => _isDe
      ? 'Karte konnte nicht erstellt werden. Dein Text ist noch da.'
      : _isEs
          ? 'No se pudo crear la tarjeta. Tu texto sigue aquí.'
          : 'Couldn’t create the card. Your text is still here.';
  String syncActiveBoard(String title) => _isDe
      ? 'Geöffnetes Board: $title'
      : _isEs
          ? 'Tablero abierto: $title'
          : 'Open board: $title';
  String get deckAppMissing => _isDe
      ? 'Deck-App nicht verfügbar'
      : _isEs
          ? 'La app Deck no está disponible'
          : 'Deck app not available';
}

class _L10nDelegate extends LocalizationsDelegate<L10n> {
  const _L10nDelegate();
  @override
  bool isSupported(Locale locale) {
    final l = locale.languageCode.toLowerCase();
    return l == 'de' || l == 'en' || l == 'es';
  }

  @override
  Future<L10n> load(Locale locale) async => L10n(locale);

  @override
  bool shouldReload(covariant LocalizationsDelegate<L10n> old) => false;
}

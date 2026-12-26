import 'package:flutter/cupertino.dart';
import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'attachment_preview_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../state/app_state.dart';
import '../services/nextcloud_deck_api.dart' show TransferCancelToken;
import '../models/card_item.dart';
import '../models/board.dart' show Board;
import 'package:intl/intl.dart' show DateFormat;
import '../models/label.dart';
import '../models/column.dart' as deck;
import '../widgets/markdown_editor.dart';
import '../models/user_ref.dart';
import '../models/comment.dart';
import '../theme/design_tokens.dart';
import '../services/quicklook_service.dart';
import '../l10n/app_localizations.dart';
import '../widgets/glass_back_button.dart';
import '../widgets/nav_icon_button.dart';
// import 'labels_manage_page.dart';

class CardDetailPage extends StatefulWidget {
  final int cardId;
  final int? boardId;
  final int? stackId;
  final Color? bgColor;
  final bool startEditing;
  const CardDetailPage({
    super.key,
    required this.cardId,
    this.boardId,
    this.stackId,
    this.bgColor,
    this.startEditing = false,
  });

  @override
  State<CardDetailPage> createState() => _CardDetailPageState();
}

class _CardDetailPageState extends State<CardDetailPage> {
  // Netzantworten können eintreffen, wenn die Seite schon geschlossen ist.
  // Ohne diese Schranke gab das Fehler bei schnellem Zurück.
  @override
  void setState(VoidCallback fn) {
    if (mounted) super.setState(fn);
  }

  CardItem? _card;
  List<Label> _allLabels = const [];
  List<deck.Column> _columns = const [];
  bool _loading = true;
  bool _saving = false;
  bool _uploadingAttachment = false;
  final _titleCtrl = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final _descCtrl = TextEditingController();
  Timer? _saveDebounce;
  final FocusNode _descFocus = FocusNode();
  DateTime? _due;
  int? _currentStackId;
  // Comments state
  bool _commentsLoading = true;
  bool _sendingComment = false;
  List<CommentItem> _comments = const [];
  final TextEditingController _commentCtrl = TextEditingController();
  int? _replyTo;
  Timer? _mentionDebounce;
  bool _mentionSearching = false;
  List<UserRef> _mentionResults = const [];
  String _mentionQuery = '';
  int? _mentionAtIndex;
  int? _mentionCursor;
  Set<String> _mentionMembers = const {};
  bool _mentionMembersLoaded = false;
  bool _mentionBoardScoped = false;
  // Attachments
  bool _attachmentsLoading = true;
  List<Map<String, dynamic>> _attachments = const [];
  // Dirty flags to avoid overwriting local edits by background fetches
  // Letzter bekannter Server-Stand der Textfelder. Alles, was davon
  // abweicht, hat der User getippt — nur das wird gespeichert.
  String _savedTitle = '';
  String _savedDesc = '';
  String get _titleText => _titleCtrl.text.replaceAll('\n', ' ').trim();
  bool get _titleDirty => _titleText != _savedTitle.trim();
  bool get _descDirty => _descCtrl.text != _savedDesc;
  // Speichervorgänge laufen nacheinander, damit sie sich nicht gegenseitig
  // mit einem alten Stand überschreiben.
  Future<void> _saveChain = Future<void>.value();
  int _savesRunning = 0;
  Map<String, dynamic>? _failedPatch;
  late final AppState _app;
  BuildContext? _rootContext;
  bool _dueDirty = false;
  bool _labelsDirty = false;
  bool _assigneesDirty = false;
  final Set<String> _assigneesHide = <String>{};
  bool _assigneesLoading = true;
  bool _initialFetchDone = false;

  bool get _isDoneCard => _card?.done != null;

  Future<void> _handleAttachmentUpload() async {
    try {
      final app = context.read<AppState>();
      final base = app.baseUrl;
      final user = app.username;
      final pass = await app.storage.read(key: 'password');
      if (base == null || user == null || pass == null) return;
      setState(() {
        _uploadingAttachment = true;
      });
      final picker = await _pickAttachment(context);
      if (picker == null) return;
      final fileName = picker.name;
      final bytes = picker.bytes;
      if (bytes == null) {
        if (mounted) {
          await showCupertinoDialog(
            context: context,
            builder: (ctx) => CupertinoAlertDialog(
              title: Text(L10n.of(context).uploadFailed),
              content: Text(L10n.of(context).fileReadFailed),
              actions: [
                CupertinoDialogAction(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(L10n.of(context).ok)),
              ],
            ),
          );
        }
        return;
      }
      final boardId = widget.boardId ?? app.activeBoard?.id;
      final stackId = _currentStackId ?? widget.stackId;
      if (boardId == null || stackId == null) {
        if (mounted) {
          await showCupertinoDialog(
            context: context,
            builder: (ctx) => CupertinoAlertDialog(
              title: Text(L10n.of(context).uploadNotPossible),
              content: Text(L10n.of(context).missingIds),
              actions: [
                CupertinoDialogAction(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(L10n.of(context).ok))
              ],
            ),
          );
        }
        return;
      }
      // Preferred: direct Deck upload (multipart) per API docs — mit
      // Lade-Overlay (Hinweis + Abbrechen), weil das je nach Dateigröße
      // einen Moment dauern kann.
      final token = TransferCancelToken();
      final okUp = await _runWithTransferOverlay<bool>(
            title: L10n.of(context).attachmentUploading,
            token: token,
            run: () => app.api.uploadCardAttachment(base, user, pass,
                boardId: boardId,
                stackId: stackId,
                cardId: widget.cardId,
                bytes: bytes,
                filename: fileName,
                cancelToken: token),
          ) ??
          false;
      // Bewusster Abbruch: still zurück, kein Fehlerdialog.
      if (token.cancelled) return;
      if (okUp) {
        await _loadAttachments();
      } else {
        if (mounted) {
          await showCupertinoDialog(
            context: context,
            builder: (ctx) => CupertinoAlertDialog(
              title: Text(L10n.of(context).uploadFailed),
              content: Text(L10n.of(context).fileAttachFailed),
              actions: [
                CupertinoDialogAction(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(L10n.of(context).ok))
              ],
            ),
          );
        }
      }
    } catch (_) {
      // swallow, feedback already shown where possible
    } finally {
      if (mounted)
        setState(() {
          _uploadingAttachment = false;
        });
    }
  }

  /// Führt einen Anhang-Transfer aus und zeigt währenddessen ein modales
  /// Overlay: Spinner, Hinweis („kann je nach Dateigröße einen Moment
  /// dauern") und Abbrechen. Abbrechen cancelt den laufenden HTTP-Request
  /// wirklich (das Token schließt den Client) — der Aufrufer erkennt den
  /// Abbruch an `token.cancelled` und zeigt dann keinen Fehlerdialog.
  Future<T?> _runWithTransferOverlay<T>({
    required String title,
    required TransferCancelToken token,
    required Future<T> Function() run,
  }) async {
    final l10n = L10n.of(context);
    var dialogOpen = true;
    unawaited(showCupertinoDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 14),
            const CupertinoActivityIndicator(radius: 13),
            const SizedBox(height: 14),
            Text(l10n.attachmentTransferHint),
          ],
        ),
        actions: [
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () {
              token.cancel();
              Navigator.of(ctx).pop();
            },
            child: Text(l10n.cancel),
          ),
        ],
      ),
    ).whenComplete(() => dialogOpen = false));
    try {
      return await run();
    } catch (_) {
      return null;
    } finally {
      if (dialogOpen && mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }

  /// Lädt einen Anhang herunter (WebDAV bevorzugt, Deck-Endpoint als
  /// Fallback) — mit Lade-Overlay und Abbrechen-Option. Liefert null bei
  /// Fehler ODER Abbruch.
  Future<http.Response?> _downloadAttachmentWithOverlay({
    required String base,
    required String? user,
    required String pass,
    required String? remotePath,
    required int? attachmentId,
    String attachmentType = 'deck_file',
    TransferCancelToken? cancelToken,
  }) async {
    final app = context.read<AppState>();
    final token = cancelToken ?? TransferCancelToken();
    return _runWithTransferOverlay<http.Response?>(
      title: L10n.of(context).attachmentDownloading,
      token: token,
      run: () async {
        http.Response? res;
        // WebDAV NUR für echte Nextcloud-Dateien (type=file, Pfad aus
        // extendedData). Bei deck_file ist `data` bloß der Dateiname —
        // der alte Code suchte ihn im Wurzelordner des Users und konnte
        // so eine gleichnamige FREMDE Datei öffnen.
        if (attachmentType == 'file' &&
            remotePath != null &&
            remotePath.isNotEmpty &&
            user != null) {
          res = await app.api.webdavDownload(base, user, pass, user, remotePath,
              cancelToken: token);
        }
        if (res == null && !token.cancelled && user != null) {
          final boardId = widget.boardId ?? app.activeBoard?.id;
          final stackId = _currentStackId ?? widget.stackId;
          if (boardId != null && stackId != null && attachmentId != null) {
            res = await app.api.fetchAttachmentContent(base, user, pass,
                boardId: boardId,
                stackId: stackId,
                cardId: widget.cardId,
                attachmentId: attachmentId,
                type: attachmentType,
                cancelToken: token);
          }
        }
        return res;
      },
    );
  }

  // ---- Anhang-Verwaltung (2.6) -------------------------------------------

  /// Echter Deck-Anhang-Typ: 'deck_file' = Decks interner Speicher,
  /// 'file' = Datei in Nextcloud-Dateien (Ordner „Deck"), mit der Karte
  /// geteilt. Fehlt das Feld (sehr alte Server), gilt Decks Default.
  String _attachmentType(Map<String, dynamic> a) {
    final t = (a['type'] ?? '').toString().trim();
    return t.isEmpty ? 'deck_file' : t;
  }

  bool _isFileAttachment(Map<String, dynamic> a) {
    final t = _attachmentType(a);
    return t == 'deck_file' || t == 'file';
  }

  int? _attachmentIdOf(Map<String, dynamic> a) {
    final raw = a['id'] ?? a['attachmentId'] ?? a['attachment_id'];
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  /// Relativer Pfad in Nextcloud-Dateien (nur für type=file sinnvoll).
  String? _remotePathFor(Map<String, dynamic> a) {
    final ext = (a['extendedData'] as Map?)?.cast<String, dynamic>();
    final info = (ext?['info'] as Map?)?.cast<String, dynamic>();
    var p = (ext?['path'] ?? info?['path'] ?? a['path'])?.toString();
    if (p == null || p.isEmpty) return null;
    if (!p.startsWith('/')) p = '/$p';
    return p.replaceAll(RegExp(r'/{2,}'), '/');
  }

  Future<void> _showAttachmentActions(
      Map<String, dynamic> a, String name) async {
    final l10n = L10n.of(context);
    final id = _attachmentIdOf(a);
    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop('details'),
            child: Text(l10n.attachmentDetails),
          ),
          if (id != null) ...[
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop('copy'),
              child: Text(l10n.attachmentCopyTo),
            ),
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop('move'),
              child: Text(l10n.attachmentMoveTo),
            ),
            CupertinoActionSheetAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(ctx).pop('delete'),
              child: Text(l10n.delete),
            ),
          ],
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.cancel),
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'details':
        await _showAttachmentDetails(a, name);
      case 'copy':
        await _transferAttachment(a, name, move: false);
      case 'move':
        await _transferAttachment(a, name, move: true);
      case 'delete':
        await _confirmAndDeleteAttachment(a, name);
    }
  }

  Future<void> _showAttachmentDetails(
      Map<String, dynamic> a, String name) async {
    final l10n = L10n.of(context);
    final ext = (a['extendedData'] as Map?)?.cast<String, dynamic>();
    final type = _attachmentType(a);
    final size = ((ext?['filesize'] ?? a['size']) as num?)?.toInt();
    final mime = (ext?['mimetype'] ?? '').toString();
    final path = _remotePathFor(a);
    DateTime? ts(dynamic v) => (v is num && v > 0)
        ? DateTime.fromMillisecondsSinceEpoch(v.toInt() * 1000)
        : null;
    final created = ts(a['createdAt']);
    final modified = ts(a['lastModified']);
    final creator = ((ext?['attachmentCreator'] as Map?)?['displayName'] ??
            a['createdBy'] ??
            '')
        .toString();
    final fmt = DateFormat.yMMMd(Localizations.localeOf(context).toString())
        .add_Hm();
    String human(int b) => b >= 1024 * 1024
        ? '${(b / (1024 * 1024)).toStringAsFixed(1)} MB'
        : '${(b / 1024).toStringAsFixed(1)} KB';
    final rows = <(String, String)>[
      (l10n.attachmentDetailName, name),
      (
        l10n.attachmentDetailStorage,
        type == 'file'
            ? (path != null && path.isNotEmpty
                ? '${l10n.attachmentStoredInFiles}\n$path'
                : l10n.attachmentStoredInFiles)
            : l10n.attachmentStoredInDeck
      ),
      if (size != null) (l10n.attachmentDetailSize, human(size)),
      if (mime.isNotEmpty) (l10n.attachmentDetailType, mime),
      if (created != null)
        (
          l10n.attachmentDetailCreated,
          creator.isEmpty
              ? fmt.format(created)
              : '${fmt.format(created)} · $creator'
        ),
      if (modified != null)
        (l10n.attachmentDetailModified, fmt.format(modified)),
    ];
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(l10n.attachmentDetails),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: '${r.$1}\n',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                        TextSpan(
                            text: r.$2, style: const TextStyle(fontSize: 13)),
                      ]),
                      textAlign: TextAlign.left,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }

  /// Löscht einen Anhang auf dem Server — mit dem ECHTEN Typ.
  Future<bool> _deleteAttachmentOnServer(Map<String, dynamic> a) async {
    final app = context.read<AppState>();
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    final id = _attachmentIdOf(a);
    final boardId = widget.boardId ?? app.activeBoard?.id;
    if (base == null ||
        user == null ||
        pass == null ||
        id == null ||
        boardId == null) {
      return false;
    }
    return app.api.deleteCardAttachmentEnsureStack(base, user, pass,
        boardId: boardId,
        stackId: _currentStackId ?? widget.stackId,
        cardId: widget.cardId,
        attachmentId: id,
        type: _attachmentType(a));
  }

  void _removeAttachmentLocally(int id) {
    setState(() {
      _attachments =
          _attachments.where((e) => _attachmentIdOf(e) != id).toList();
    });
    context
        .read<AppState>()
        .setCardAttachmentsCount(widget.cardId, _attachments.length);
  }

  Future<void> _showSimpleInfo(String title, String message) {
    return showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(L10n.of(context).ok),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmAndDeleteAttachment(
      Map<String, dynamic> a, String name) async {
    final l10n = L10n.of(context);
    final id = _attachmentIdOf(a);
    if (id == null) return;
    final isFiles = _attachmentType(a) == 'file';
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(l10n.attachmentDeleteTitle),
        content: Text(isFiles
            ? l10n.attachmentDeleteFilesHint(name)
            : l10n.attachmentDeleteHint(name)),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final ok = await _deleteAttachmentOnServer(a);
    if (!mounted) return;
    if (ok) {
      _removeAttachmentLocally(id);
    } else {
      await _showSimpleInfo(
          l10n.deleteFailed, l10n.serverDeniedDeleteAttachment);
    }
  }

  // ---- Anhang kopieren/verschieben (2.6) ---------------------------------
  // Die Deck-API kennt kein „Anhang verschieben" — daher: herunterladen →
  // an die Zielkarte hochladen → (nur bei „Verschieben") Original löschen.
  // Scheitert das Löschen, bleibt die Kopie bestehen und der User erfährt
  // es — es geht nie etwas verloren.

  Future<T?> _pickFromList<T>(
      {required String title,
      required List<T> items,
      required String Function(T) label}) {
    return showCupertinoModalPopup<T>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final it in items)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(it),
              child: Text(label(it),
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(L10n.of(context).cancel),
        ),
      ),
    );
  }

  Future<({int boardId, int stackId, int cardId, String cardTitle})?>
      _pickTargetCard() async {
    final app = context.read<AppState>();
    final l10n = L10n.of(context);
    final boards = app.boards.where((b) => !b.archived).toList()
      ..sort((x, y) => x.title.toLowerCase().compareTo(y.title.toLowerCase()));
    if (boards.isEmpty) return null;
    final board = await _pickFromList<Board>(
        title: l10n.selectBoard, items: boards, label: (b) => b.title);
    if (board == null || !mounted) return null;
    var cols = app.columnsForBoard(board.id);
    if (cols.isEmpty) {
      await app.refreshSingleBoard(board.id);
      if (!mounted) return null;
      cols = app.columnsForBoard(board.id);
    }
    if (cols.isEmpty) {
      await _showSimpleInfo(l10n.attachmentNoTarget, l10n.attachmentNoLists);
      return null;
    }
    final col = await _pickFromList<deck.Column>(
        title: l10n.selectColumn, items: cols, label: (c) => c.title);
    if (col == null || !mounted) return null;
    final cards = col.cards.where((c) => c.id != widget.cardId).toList();
    if (cards.isEmpty) {
      await _showSimpleInfo(l10n.attachmentNoTarget, l10n.attachmentNoCards);
      return null;
    }
    final card = await _pickFromList<CardItem>(
        title: l10n.attachmentSelectCard,
        items: cards,
        label: (c) => c.title);
    if (card == null) return null;
    return (
      boardId: board.id,
      stackId: col.id,
      cardId: card.id,
      cardTitle: card.title
    );
  }

  Future<void> _transferAttachment(Map<String, dynamic> a, String name,
      {required bool move}) async {
    final l10n = L10n.of(context);
    final app = context.read<AppState>();
    final target = await _pickTargetCard();
    if (target == null || !mounted) return;
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (base == null || user == null || pass == null || !mounted) return;

    // 1) Herunterladen
    final dlToken = TransferCancelToken();
    final res = await _downloadAttachmentWithOverlay(
        base: base,
        user: user,
        pass: pass,
        remotePath: _remotePathFor(a),
        attachmentId: _attachmentIdOf(a),
        attachmentType: _attachmentType(a),
        cancelToken: dlToken);
    if (!mounted || dlToken.cancelled) return;
    if (res == null) {
      await _showSimpleInfo(l10n.attachmentTransferFailedTitle,
          l10n.attachmentTransferFailed);
      return;
    }

    // 2) An die Zielkarte hochladen
    final upToken = TransferCancelToken();
    final ok = await _runWithTransferOverlay<bool>(
          title: l10n.attachmentUploading,
          token: upToken,
          run: () => app.api.uploadCardAttachment(base, user, pass,
              boardId: target.boardId,
              stackId: target.stackId,
              cardId: target.cardId,
              bytes: res.bodyBytes,
              filename: name,
              cancelToken: upToken),
        ) ??
        false;
    if (!mounted || upToken.cancelled) return;
    if (!ok) {
      await _showSimpleInfo(l10n.attachmentTransferFailedTitle,
          l10n.attachmentTransferFailed);
      return;
    }
    app.setCardAttachmentsCount(
        target.cardId, (app.attachmentsCountFor(target.cardId) ?? 0) + 1);

    // 3) Nur beim Verschieben: Original entfernen
    if (move) {
      final id = _attachmentIdOf(a);
      final deleted = await _deleteAttachmentOnServer(a);
      if (!mounted) return;
      if (deleted && id != null) {
        _removeAttachmentLocally(id);
      } else {
        await _showSimpleInfo(l10n.attachmentMovedTitle,
            l10n.attachmentMovedButKept(target.cardTitle));
        return;
      }
    }
    if (!mounted) return;
    await _showSimpleInfo(
        move ? l10n.attachmentMovedTitle : l10n.attachmentCopiedTitle,
        move
            ? l10n.attachmentMovedTo(target.cardTitle)
            : l10n.attachmentCopiedTo(target.cardTitle));
  }

  @override
  void initState() {
    super.initState();
    _app = context.read<AppState>();
    _load();
    _loadComments();
    _loadAttachments();
    if (widget.startEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _titleFocus.requestFocus();
      });
    }
    _titleCtrl.addListener(() {
      if (mounted) setState(() {});
      _scheduleTextSave();
    });
    _descCtrl.addListener(_scheduleTextSave);
    _titleFocus.addListener(() {
      if (_titleFocus.hasFocus) return;
      // Leerer Titel ist nicht erlaubt → letzten Stand zurückholen.
      if (_titleText.isEmpty && _savedTitle.isNotEmpty) {
        _titleCtrl.text = _savedTitle;
      }
      _saveTextNow();
    });
    _descFocus.addListener(() {
      if (!_descFocus.hasFocus) _saveTextNow();
    });
  }

  /// Übernimmt einen Server-Stand in die Textfelder, ohne dass das als
  /// Eingabe zählt.
  void _adoptTexts({String? title, String? description}) {
    if (title != null) {
      _savedTitle = title;
      _titleCtrl.text = title;
    }
    if (description != null) {
      _savedDesc = description;
      _descCtrl.text = description;
    }
  }

  void _scheduleTextSave() {
    _saveDebounce?.cancel();
    if (!_titleDirty && !_descDirty) return;
    _saveDebounce = Timer(const Duration(milliseconds: 800), _saveTextNow);
  }

  Map<String, dynamic> _pendingTextPatch() => {
        if (_titleDirty && _titleText.isNotEmpty) 'title': _titleText,
        if (_descDirty) 'description': _descCtrl.text,
      };

  Future<void> _saveTextNow() async {
    _saveDebounce?.cancel();
    final patch = _pendingTextPatch();
    if (patch.isNotEmpty) await _savePatch(patch);
  }

  Future<void> _loadComments() async {
    final app = context.read<AppState>();
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (base == null || user == null || pass == null) {
      setState(() {
        _commentsLoading = false;
      });
      return;
    }
    setState(() {
      _commentsLoading = true;
    });
    try {
      final raw = await app.api.fetchCommentsRaw(
          base, user, pass, widget.cardId,
          limit: 100, offset: 0);
      final list = raw.map((e) => CommentItem.fromJson(e)).toList();
      if (!mounted) return;
      setState(() {
        _comments = list;
      });
      // Update meta counter for board list (only if still mounted)
      if (mounted)
        context
            .read<AppState>()
            .setCardCommentsCount(widget.cardId, list.length);
    } finally {
      if (mounted)
        setState(() {
          _commentsLoading = false;
        });
    }
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    final app = context.read<AppState>();
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (base == null || user == null || pass == null) return;
    setState(() {
      _sendingComment = true;
    });
    try {
      final created = await app.api.createComment(
          base, user, pass, widget.cardId,
          message: text, parentId: _replyTo);
      if (created != null) {
        final c = CommentItem.fromJson(created);
        if (!mounted) return;
        setState(() {
          _comments = [..._comments, c];
          _commentCtrl.clear();
          _replyTo = null;
          _mentionResults = const [];
          _mentionQuery = '';
          _mentionAtIndex = null;
          _mentionCursor = null;
        });
        if (mounted)
          context
              .read<AppState>()
              .setCardCommentsCount(widget.cardId, _comments.length);
      } else {
        // Angekommen, aber ohne lesbare Antwort
        await _loadComments();
        _commentCtrl.clear();
        _replyTo = null;
        if (mounted) {
          setState(() {
            _mentionResults = const [];
            _mentionQuery = '';
            _mentionAtIndex = null;
            _mentionCursor = null;
          });
        }
      }
    } catch (e) {
      // Text stehen lassen, damit man ihn erneut senden kann
      debugPrint('[card] comment failed: $e');
      if (mounted) {
        unawaited(_showSimpleInfo(
            L10n.of(context).hint, L10n.of(context).commentFailed));
      }
    } finally {
      if (mounted)
        setState(() {
          _sendingComment = false;
        });
    }
  }

  _MentionQuery? _extractMentionQuery(TextEditingController ctrl) {
    final sel = ctrl.selection;
    if (!sel.isValid) return null;
    final cursor = sel.baseOffset;
    if (cursor < 0 || cursor > ctrl.text.length) return null;
    final text = ctrl.text;
    final before = text.substring(0, cursor);
    final at = before.lastIndexOf('@');
    if (at < 0) return null;
    if (at > 0) {
      final prev = before.substring(at - 1, at);
      if (RegExp(r'[A-Za-z0-9_]').hasMatch(prev)) return null;
    }
    final token = before.substring(at + 1);
    if (token.isEmpty) return null;
    if (token.contains(RegExp(r'\s'))) return null;
    return _MentionQuery(query: token, atIndex: at, cursor: cursor);
  }

  Future<void> _onCommentChanged() async {
    final q = _extractMentionQuery(_commentCtrl);
    if (q == null) {
      if (_mentionResults.isNotEmpty ||
          _mentionSearching ||
          _mentionQuery.isNotEmpty) {
        setState(() {
          _mentionResults = const [];
          _mentionQuery = '';
          _mentionAtIndex = null;
          _mentionCursor = null;
          _mentionSearching = false;
        });
      }
      return;
    }
    _mentionAtIndex = q.atIndex;
    _mentionCursor = q.cursor;
    if (q.query == _mentionQuery && _mentionResults.isNotEmpty) return;
    _mentionQuery = q.query;
    _mentionDebounce?.cancel();
    _mentionDebounce = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted) return;
      final app = context.read<AppState>();
      final base = app.baseUrl;
      final user = app.username;
      final pass = await app.storage.read(key: 'password');
      if (base == null || user == null || pass == null) return;
      if (!_mentionMembersLoaded) {
        final boardId = widget.boardId ?? app.activeBoard?.id;
        if (boardId != null) {
          _mentionBoardScoped = true;
          try {
            final members =
                await app.api.fetchBoardMemberUids(base, user, pass, boardId);
            if (mounted) {
              setState(() {
                _mentionMembers = members.map((e) => e.toLowerCase()).toSet();
                _mentionMembersLoaded = true;
              });
            }
          } catch (_) {}
        } else {
          _mentionMembersLoaded = true;
        }
      }
      setState(() {
        _mentionSearching = true;
      });
      try {
        final res =
            await app.api.searchSharees(base, user, pass, _mentionQuery);
        var users = res.where((u) => (u.shareType ?? 0) == 0).toList();
        if (_mentionMembers.isNotEmpty) {
          users = users
              .where((u) => _mentionMembers.contains(u.id.toLowerCase()))
              .toList();
        } else if (_mentionBoardScoped && _mentionMembersLoaded) {
          users = const [];
        }
        if (!mounted) return;
        setState(() {
          _mentionResults = users;
        });
      } finally {
        if (mounted)
          setState(() {
            _mentionSearching = false;
          });
      }
    });
  }

  void _applyMention(UserRef userRef) {
    final q = _extractMentionQuery(_commentCtrl);
    final atIndex = q?.atIndex ?? _mentionAtIndex;
    final cursor = q?.cursor ?? _mentionCursor;
    if (atIndex == null || cursor == null) return;
    final text = _commentCtrl.text;
    final before = text.substring(0, atIndex);
    final after = text.substring(cursor);
    final id = userRef.id.trim();
    if (id.isEmpty) return;
    final needsQuotes = RegExp(r'[^A-Za-z0-9_.-]').hasMatch(id);
    final token = needsQuotes ? '@"$id"' : '@$id';
    final newText = before + token + ' ' + after;
    final newCursor = (before + token + ' ').length;
    _commentCtrl.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newCursor),
    );
    setState(() {
      _mentionResults = const [];
      _mentionQuery = '';
      _mentionAtIndex = null;
      _mentionCursor = null;
    });
  }

  Widget _buildMentionSuggestions(BuildContext context) {
    if (!_mentionSearching && _mentionResults.isEmpty)
      return const SizedBox.shrink();
    final theme = CupertinoTheme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      constraints: const BoxConstraints(maxHeight: 160),
      decoration: BoxDecoration(
        color: theme.barBackgroundColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CupertinoColors.separator),
      ),
      child: _mentionSearching
          ? const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CupertinoActivityIndicator()),
            )
          : ListView(
              shrinkWrap: true,
              children: _mentionResults.map((u) {
                final dn = u.displayName.trim();
                final id = u.id.trim();
                final label = dn.isEmpty || dn.toLowerCase() == id.toLowerCase()
                    ? id
                    : '$dn ($id)';
                return CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  onPressed: () => _applyMention(u),
                  alignment: Alignment.centerLeft,
                  child: Text(label,
                      style: TextStyle(
                          color: CupertinoColors.label.resolveFrom(context))),
                );
              }).toList(),
            ),
    );
  }

  Future<void> _loadAttachments() async {
    final app = context.read<AppState>();
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (base == null || user == null || pass == null) {
      setState(() {
        _attachmentsLoading = false;
      });
      return;
    }
    final boardId = widget.boardId ?? app.activeBoard?.id;
    final stackId = _currentStackId ?? widget.stackId;
    if (boardId == null || stackId == null) {
      setState(() {
        _attachmentsLoading = false;
      });
      return;
    }
    setState(() {
      _attachmentsLoading = true;
    });
    try {
      final list = await app.api.fetchCardAttachments(base, user, pass,
          boardId: boardId, stackId: stackId, cardId: widget.cardId);
      if (!mounted) return;
      setState(() {
        _attachments = list;
      });
      if (mounted)
        context
            .read<AppState>()
            .setCardAttachmentsCount(widget.cardId, list.length);
    } finally {
      if (mounted)
        setState(() {
          _attachmentsLoading = false;
        });
    }
  }

  Future<void> _load() async {
    final app = context.read<AppState>();
    // Perf-Fix: Board-Kontext aus dem Widget nehmen (Anstehend übergibt
    // boardId/stackId!) und nur als Fallback das aktive Board. Vorher
    // wurde IMMER im aktiven Board gesucht — Karten aus „Anstehend"
    // (anderes Board) hatten dadurch nie einen Cache-Treffer und hingen
    // am Spinner, bis der Netz-Fetch fertig war, obwohl die Karte längst
    // lokal lag.
    final int? contextBoardId = widget.boardId ?? app.activeBoard?.id;
    final baseUrl = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (!mounted) return;
    if (contextBoardId == null) {
      setState(() {
        _loading = false;
        _initialFetchDone = true;
      });
      return;
    }
    try {
      // Use cached columns/cards first for instant display — aus dem
      // Board, zu dem die Karte gehört.
      final cols = app.columnsForBoard(contextBoardId);
      _columns = cols;
      final found = cols.expand((c) => c.cards).firstWhere(
          (c) => c.id == widget.cardId,
          orElse: () => const CardItem(id: -1, title: ''));
      if (found.id != -1) {
        _card = found;
        _currentStackId = cols.firstWhere((c) => c.cards.contains(found)).id;
      }
      if (_card != null) {
        _adoptTexts(
            title: _card!.title, description: _card!.description ?? '');
        _due = _card!.due;
      }
      // Lokaler Modus oder abgemeldet: Es gibt nur den lokalen Stand.
      if (app.localMode || baseUrl == null || user == null || pass == null) {
        setState(() {
          _loading = false;
          _initialFetchDone = true;
          _assigneesLoading = false;
        });
        return;
      }
      // If we have cached data, show immediately; otherwise keep spinner until fetch completes
      if (mounted)
        setState(() {
          _loading = _card == null;
          _assigneesLoading = true;
        });
      // Background: fetch fresh single card if we have stack/board
      final stackId = widget.stackId ?? _currentStackId;
      if (widget.boardId != null && stackId != null && stackId != -1) {
        unawaited(() async {
          try {
            final cardJson = await app.api.fetchCard(
                baseUrl, user, pass, widget.boardId!, stackId, widget.cardId);
            if (!mounted) return;
            if (cardJson != null) {
              setState(() {
                final fetched = CardItem.fromJson(cardJson);
                _currentStackId =
                    (cardJson['stackId'] ?? cardJson['stack']?['id']) as int? ??
                        _currentStackId;
                // Merge fetched with respect to dirty flags
                final titleDirty = _titleDirty;
                final descDirty = _descDirty;
                _card = fetched.copyWith(
                  due: _dueDirty ? _due : null,
                  clearDue: _dueDirty && _due == null,
                  labels: _labelsDirty ? _card?.labels : null,
                  assignees: _assigneesDirty ? _card?.assignees : null,
                );
                _adoptTexts(
                  title: titleDirty ? null : fetched.title,
                  description: descDirty ? null : (fetched.description ?? ''),
                );
                if (!_dueDirty) _due = fetched.due;
              });
            }
          } catch (_) {
          } finally {
            if (mounted)
              setState(() {
                _loading = false;
                _initialFetchDone = true;
                _assigneesLoading = false;
              });
          }
        }());
      } else {
        // No way to fetch a single card (missing ids); mark fetch done
        if (mounted)
          setState(() {
            _initialFetchDone = true;
            _assigneesLoading = false;
          });
      }
      // Background: prefetch board labels (detail) to speed up label sheet
      // (Fix: gegen das Board der KARTE, nicht das gerade aktive Board —
      // aus „Anstehend" geöffnet kamen sonst die falschen Labels.)
      unawaited(() async {
        try {
          final detail = await app.api
              .fetchBoardDetail(baseUrl, user, pass, contextBoardId);
          if (detail != null && mounted) {
            final lbls =
                (detail['labels'] as List?)?.whereType<Map>().toList() ??
                    const [];
            if (lbls.isNotEmpty) {
              final map = <int, Label>{
                for (final l in _allLabels) l.id: l,
              };
              for (final e in lbls) {
                final id = (e['id'] as num?)?.toInt();
                if (id != null) {
                  map[id] = Label(
                      id: id,
                      title: (e['title'] ?? '').toString(),
                      color: (e['color'] ?? '').toString());
                }
              }
              setState(() {
                _allLabels = map.values.toList();
              });
            }
          }
        } catch (_) {}
      }());
    } catch (_) {
      // ignore for now; could show error
      if (mounted)
        setState(() {
          _loading = false;
          _initialFetchDone = true;
        });
    }
  }

  void _update(VoidCallback fn) {
    if (mounted) {
      setState(fn);
    } else {
      fn();
    }
  }

  /// Reiht eine Änderung zum Speichern ein. Liefert `true`, wenn der Server
  /// sie angenommen hat. `patch` enthält nur die geänderten Felder.
  Future<bool> _savePatch(Map<String, dynamic> patch, {int? useStackId}) {
    final stackId = useStackId ?? _currentStackId ?? widget.stackId;
    final boardId = widget.boardId ?? _app.activeBoard?.id;
    if (boardId == null || stackId == null) return Future.value(false);
    _update(() => _savesRunning++);
    final run = _saveChain.then((_) async {
      var ok = false;
      try {
        ok = await _performSave(boardId, stackId, patch);
      } catch (_) {}
      _update(() => _savesRunning--);
      return ok;
    });
    _saveChain = run.then((_) {});
    return run;
  }

  void _applyLocally(int boardId, int stackId, Map<String, dynamic> patch) {
    final due = patch['duedate'];
    final done = patch['done'];
    _app.updateLocalCard(
      boardId: boardId,
      stackId: stackId,
      cardId: widget.cardId,
      title: patch['title'] as String?,
      description: patch['description'] as String?,
      due: due is String ? DateTime.tryParse(due)?.toLocal() : null,
      clearDue: patch.containsKey('duedate') && due == null,
      done: done is DateTime ? done.toLocal() : null,
      clearDone: patch.containsKey('done') && done == null,
    );
  }

  void _markSaved(Map<String, dynamic> patch) {
    if (patch.containsKey('title')) _savedTitle = patch['title'] as String;
    if (patch.containsKey('description')) {
      _savedDesc = patch['description'] as String;
    }
    if (patch.containsKey('duedate')) _dueDirty = false;
  }

  Future<bool> _performSave(
      int boardId, int stackId, Map<String, dynamic> newPatch) async {
    // Zuvor gescheiterte Änderungen mitnehmen; neuere Werte gewinnen.
    final patch = <String, dynamic>{...?_failedPatch, ...newPatch};
    _failedPatch = null;
    // Sofort lokal anzeigen
    _applyLocally(boardId, stackId, patch);

    final baseUrl = _app.baseUrl;
    final user = _app.username;
    final pass = await _app.storage.read(key: 'password');
    if (_app.localMode || baseUrl == null || user == null || pass == null) {
      _markSaved(patch);
      return true;
    }

    // Aktuellen Server-Stand holen. Er liefert die Werte für alle Felder,
    // die wir NICHT geändert haben (ein PUT überschreibt immer die ganze
    // Karte), und zeigt, ob jemand anderes denselben Text geändert hat.
    Map<String, dynamic>? freshJson;
    try {
      freshJson = await _app.api
          .fetchCard(baseUrl, user, pass, boardId, stackId, widget.cardId);
    } catch (_) {
      // Vorab-Abruf gescheitert → Speichern trotzdem versuchen.
    }
    final fresh = freshJson == null ? null : CardItem.fromJson(freshJson);
    if (fresh != null) {
      String norm(String? t) => (t ?? '').replaceAll('\r\n', '\n').trimRight();
      bool clash(String key, String? server, String base) =>
          patch.containsKey(key) &&
          norm(server) != norm(base) &&
          norm(server) != norm(patch[key] as String?);
      if (clash('title', fresh.title, _savedTitle) ||
          clash('description', fresh.description, _savedDesc)) {
        final overwrite =
            await _showConflictDialog(fresh.lastEditor, fresh.lastModified);
        if (overwrite == false) {
          _update(() {
            _card = fresh;
            _due = fresh.due;
            _dueDirty = false;
            if (mounted) {
              _adoptTexts(
                  title: fresh.title, description: fresh.description ?? '');
            }
          });
          _app.updateLocalCard(
            boardId: boardId,
            stackId: stackId,
            cardId: widget.cardId,
            title: fresh.title,
            description: fresh.description ?? '',
            due: fresh.due,
            clearDue: fresh.due == null,
            done: fresh.done,
            clearDone: fresh.done == null,
          );
          return true;
        }
      }
    }

    final due = fresh != null ? fresh.due : _due;
    final owner = _ownerId(freshJson?['owner']);
    final body = <String, dynamic>{
      'title': fresh?.title ?? _savedTitle,
      'description': fresh != null ? (fresh.description ?? '') : _savedDesc,
      if (due != null) 'duedate': due.toUtc().toIso8601String(),
      if (freshJson != null && freshJson.containsKey('done'))
        'done': fresh!.done?.toUtc().toIso8601String(),
      // Beim Verschieben kommt die Karte ans Ende der neuen Liste.
      if (fresh?.order != null && !patch.containsKey('stackId'))
        'order': fresh!.order,
      if (owner != null) 'owner': owner,
      ...patch,
    };
    final ok = await _app.updateCardAndRefresh(
        boardId: boardId,
        stackId: stackId,
        cardId: widget.cardId,
        patch: body);
    if (ok) {
      _markSaved(patch);
      // Was andere inzwischen geändert haben, gleich mit anzeigen. Felder, an
      // denen gerade getippt wird, bleiben unberührt.
      if (fresh != null && mounted) {
        setState(() {
          if (!patch.containsKey('title') && !_titleDirty) {
            _adoptTexts(title: fresh.title);
          }
          if (!patch.containsKey('description') && !_descDirty) {
            _adoptTexts(description: fresh.description ?? '');
          }
          if (!patch.containsKey('duedate') && !_dueDirty) _due = fresh.due;
          if (!patch.containsKey('done')) {
            _card = _card?.copyWith(
                done: fresh.done, clearDone: fresh.done == null);
          }
        });
      }
    } else {
      // Verschieben wird vom Aufrufer zurückgenommen, alles andere bleibt
      // stehen und kann erneut gesendet werden.
      final retry = {...patch}..remove('stackId');
      if (retry.isNotEmpty) _failedPatch = retry;
    }
    return ok;
  }

  static String? _ownerId(dynamic raw) {
    final v = raw is Map ? (raw['uid'] ?? raw['primaryKey']) : raw;
    final id = v?.toString() ?? '';
    return id.isEmpty ? null : id;
  }

  Future<void> _retrySave() async {
    final patch = _failedPatch;
    if (patch != null) await _savePatch({...patch, ..._pendingTextPatch()});
  }

  /// Zeigt den Konflikt-Dialog: jemand hat die Karte zwischenzeitlich
  /// geändert. Returnt:
  /// * `true`  → Trotzdem überschreiben
  /// * `false` → Aktuelle Version vom Server laden
  /// * `null`  → Dialog wurde abgebrochen (Tap außerhalb / Back)
  Future<bool?> _showConflictDialog(String? editor, int? serverLm) async {
    // Die Seite kann beim Speichern schon verlassen sein — dann über den
    // Haupt-Navigator fragen, statt eine der beiden Fassungen zu verlieren.
    final ctx = mounted ? context : _rootContext;
    if (ctx == null || !ctx.mounted) return true;
    final l10n = L10n.of(ctx);
    final when = serverLm != null
        ? _formatDateTime(
            ctx, DateTime.fromMillisecondsSinceEpoch(serverLm * 1000))
        : '—';
    final who = (editor != null && editor.isNotEmpty) ? editor : '?';
    return showCupertinoDialog<bool>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => CupertinoAlertDialog(
        title: Text(l10n.conflictTitle),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(l10n.conflictMessage(who, when)),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.conflictLoadLatest),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.conflictOverwrite),
          ),
        ],
      ),
    );
  }

  static String _formatDateTime(BuildContext context, DateTime d) {
    final locale = Localizations.localeOf(context).toString();
    final local = d.toLocal();
    final sameYear = local.year == DateTime.now().year;
    return (sameYear ? DateFormat.MMMEd(locale) : DateFormat.yMMMEd(locale))
        .add_Hm()
        .format(local);
  }

  Color _panelColor(BuildContext context, AppState app) {
    final base = CupertinoColors.systemBackground.resolveFrom(context);
    return base.withOpacity(app.isDarkMode ? 0.9 : 0.96);
  }

  Future<void> _toggleDone(bool done) async {
    final doneAt = done ? DateTime.now().toUtc() : null;
    setState(() {
      _card = _card?.copyWith(done: doneAt, clearDone: doneAt == null);
    });
    await _savePatch({'done': doneAt});
  }

  Future<void> _clearDueDate() async {
    setState(() {
      _due = null;
      _dueDirty = true;
    });
    await _savePatch({'duedate': null});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rootContext = Navigator.of(context, rootNavigator: true).context;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return CupertinoPageScaffold(
      backgroundColor: widget.bgColor,
      navigationBar: CupertinoNavigationBar(
        leading: const GlassBackButton(),
        middle: Text(
            _titleCtrl.text.isEmpty ? L10n.of(context).card : _titleCtrl.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NavIconButton(
              icon: CupertinoIcons.share,
              label: L10n.of(context).share,
              onPressed: _showShare,
            ),
          ],
        ),
      ),
      child: _loading
          ? const Center(child: CupertinoActivityIndicator())
          : (_card == null && _initialFetchDone)
              ? Center(child: Text(L10n.of(context).cardLoadFailed))
              : SafeArea(
                  child: LayoutBuilder(
                    builder: (context, cns) {
                      final isWide = cns.maxWidth >= 900;
                      final panelColor = _panelColor(context, app);
                      // NC 2.0: Panels mit großem Radius, heller
                      // Licht-Oberkante und weicherem Schatten — gleiche
                      // Design-Sprache wie die Board-Karten.
                      final panelDecoration = BoxDecoration(
                        color: panelColor,
                        borderRadius: BorderRadius.circular(DT.radiusXl),
                        border: Border(
                          top: BorderSide(
                              color: CupertinoColors.white
                                  .withOpacity(app.isDarkMode ? 0.10 : 0.55),
                              width: 1),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: CupertinoColors.black
                                .withOpacity(app.isDarkMode ? 0.28 : 0.07),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      );
                      const panelPadding = EdgeInsets.all(16);
                      final left = [
                        _titleField(context),
                        const SizedBox(height: 12),
                      ];
                      final sections = [
                        const SizedBox(height: 24),
                        ..._attachmentsSection(context),
                        const SizedBox(height: 24),
                        ..._commentsSection(context),
                      ];
                      // Bottom-Space, damit die schwebende Glass-Tab-Bar
                      // die untersten Elemente nicht überdeckt.
                      const pagePadding = EdgeInsets.fromLTRB(
                          16, 16, 16, 16 + DT.tabBarReserve);
                      Widget panel(List<Widget> children) => Container(
                            decoration: panelDecoration,
                            padding: panelPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: children,
                            ),
                          );
                      if (!isWide) {
                        return ListView(
                          padding: pagePadding,
                          children: [
                            panel([
                              ...left,
                              ..._propertyRows(context),
                              const SizedBox(height: 20),
                              _descriptionSection(context),
                              ...sections,
                            ]),
                          ],
                        );
                      }
                      // iPad: links Titel und Beschreibung, rechts der Rest
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: SingleChildScrollView(
                              primary: false,
                              padding: pagePadding.copyWith(right: 10),
                              child: panel(
                                  [...left, _descriptionSection(context)]),
                            ),
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              primary: false,
                              padding: pagePadding.copyWith(left: 10),
                              child: panel(
                                  [..._propertyRows(context), ...sections]),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
    );
  }

  Widget _titleField(BuildContext context) => CupertinoTextField(
        controller: _titleCtrl,
        focusNode: _titleFocus,
        autofocus: widget.startEditing,
        placeholder: L10n.of(context).title,
        // Lange Titel umbrechen, aber Eingabe schließt ab statt eine neue
        // Zeile zu beginnen.
        maxLines: null,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          FilteringTextInputFormatter.deny(RegExp(r'\n'),
              replacementString: ' '),
        ],
        style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.2),
        decoration: null,
        padding: EdgeInsets.zero,
        onSubmitted: (_) => _titleFocus.unfocus(),
      );

  /// Status, Fälligkeit, Liste, Schlagworte und Personen als gleich
  /// aufgebaute Zeilen.
  List<Widget> _propertyRows(BuildContext context) {
    final l10n = L10n.of(context);
    final due = _due;
    final overdue =
        due != null && !_isDoneCard && due.isBefore(DateTime.now());
    final labels = _card?.labels ?? const <Label>[];
    final people = (_card?.assignees ?? const <UserRef>[])
        .where((u) => !_assigneesHide.contains(u.id.toLowerCase()))
        .toList();
    Widget add() => Text(l10n.addValue,
        style: TextStyle(
            color: CupertinoColors.secondaryLabel.resolveFrom(context)));
    return [
      _PropertyRow(
        icon: CupertinoIcons.checkmark_circle,
        label: l10n.cardDone,
        onTap: () => _toggleDone(!_isDoneCard),
        trailing: CupertinoSwitch(value: _isDoneCard, onChanged: _toggleDone),
      ),
      _PropertyRow(
        icon: CupertinoIcons.calendar,
        label: l10n.dueDate,
        onTap: () => _pickDueDate(context),
        value: due == null
            ? add()
            : Text(_formatDateTime(context, due),
                textAlign: TextAlign.right,
                style: overdue
                    ? TextStyle(
                        color:
                            CupertinoColors.destructiveRed.resolveFrom(context),
                        fontWeight: FontWeight.w600)
                    : null),
        trailing: due == null
            ? null
            : CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: _clearDueDate,
                child: Icon(CupertinoIcons.clear_circled_solid,
                    size: 18,
                    color: CupertinoColors.tertiaryLabel.resolveFrom(context),
                    semanticLabel: l10n.removeDate),
              ),
      ),
      _PropertyRow(
        icon: CupertinoIcons.rectangle_split_3x1,
        label: l10n.column,
        onTap: () => _pickStack(context),
        value: Text(
          _columns
              .firstWhere((c) => c.id == _currentStackId,
                  orElse: () =>
                      deck.Column(id: -1, title: '—', cards: const []))
              .title,
          textAlign: TextAlign.right,
        ),
      ),
      _PropertyRow(
        icon: CupertinoIcons.tag,
        label: l10n.labelsCaption,
        onTap: () => _editLabels(context),
        value: labels.isEmpty
            ? add()
            : Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                runSpacing: 6,
                children: [for (final l in labels) _LabelPill(label: l)],
              ),
      ),
      _PropertyRow(
        icon: CupertinoIcons.person,
        label: l10n.assigned,
        onTap: () => _assignUser(context),
        last: true,
        value: _assigneesLoading && people.isEmpty
            ? const CupertinoActivityIndicator(radius: 8)
            : people.isEmpty
                ? add()
                : Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final u in people)
                        _AssigneePill(
                            user: u,
                            onRemove: () => _toggleAssignee(u, remove: true)),
                    ],
                  ),
      ),
    ];
  }

  Widget _descriptionSection(BuildContext context) {
    final l10n = L10n.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_failedPatch != null) ...[
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              color: CupertinoColors.systemRed
                  .resolveFrom(context)
                  .withOpacity(0.12),
              borderRadius: BorderRadius.circular(DT.radiusM),
            ),
            child: Row(
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(l10n.notSaved)),
                CupertinoButton(
                    onPressed: _savesRunning > 0 ? null : _retrySave,
                    child: Text(l10n.retrySave)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        MarkdownEditor(
          controller: _descCtrl,
          focusNode: _descFocus,
          title: l10n.descriptionLabel,
          placeholder: l10n.addDescription,
          saving: _saving || _savesRunning > 0,
        ),
      ],
    );
  }

  List<Widget> _attachmentsSection(BuildContext context) {
    return [
      Row(
        children: [
          Expanded(
              child:
                  _SectionHeader(title: L10n.of(context).attachments)),
          CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: _uploadingAttachment
                ? null
                : () async =>
                    _handleAttachmentUpload(),
            child: _uploadingAttachment
                ? const CupertinoActivityIndicator()
                : const Icon(
                    CupertinoIcons.plus_circle,
                    size: 20),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (_attachmentsLoading)
        const Center(
            child: CupertinoActivityIndicator())
      else if (_attachments.isEmpty)
        Text(L10n.of(context).noAttachments,
            style: const TextStyle(
                color: CupertinoColors.systemGrey))
      else
        Column(
          children: _attachments.map((a) {
            final ext = (a['extendedData'] as Map?)
                ?.cast<String, dynamic>();
            final info = (ext?['info'] as Map?)
                ?.cast<String, dynamic>();
            final filenameOnly =
                (info?['filename'])?.toString();
            final extensionOnly =
                (info?['extension'])?.toString();
            final basename =
                (info?['basename'])?.toString();
            String name = (a['title'] ??
                    a['fileName'] ??
                    a['data'] ??
                    L10n.of(context)
                        .attachmentFallback)
                .toString();
            if (basename != null &&
                basename.isNotEmpty) {
              name = basename;
            } else if (filenameOnly != null &&
                filenameOnly.isNotEmpty) {
              name = extensionOnly != null &&
                      extensionOnly.isNotEmpty
                  ? '$filenameOnly.$extensionOnly'
                  : filenameOnly;
            }
            // Robust: ID aus mehreren Feldern und auch Strings akzeptieren
            int? id;
            final rawId = a['id'] ??
                a['attachmentId'] ??
                a['attachment_id'];
            if (rawId is num) {
              id = rawId.toInt();
            } else if (rawId is String) {
              id = int.tryParse(rawId);
            }
            final size = ((ext?['filesize'] ??
                    a['size']) as num?)
                ?.toInt();
            return Row(
              children: [
                Expanded(
                  child: CupertinoButton(
                    padding: EdgeInsets.zero,
                    onPressed: () async {
                      final app =
                          context.read<AppState>();
                      final base = app.baseUrl;
                      final user = app.username;
                      final pass = await app.storage
                          .read(key: 'password');
                      if (base == null ||
                          user == null ||
                          pass == null) return;

                      // Try to open web links directly (absolute or server-relative)
                      final dataStr =
                          (a['data'] ?? '')
                              .toString();
                      if (!_isFileAttachment(a) && (dataStr.startsWith(
                              'http://') ||
                          dataStr.startsWith(
                              'https://') ||
                          dataStr.startsWith('/'))) {
                        try {
                          final String b =
                              (base ?? '').trim();
                          final Uri uri = dataStr
                                  .startsWith('/')
                              ? ((b.isEmpty ||
                                      b == '/')
                                  ? Uri.parse(
                                      dataStr)
                                  : Uri.parse(
                                      b + dataStr))
                              : Uri.parse(dataStr);
                          await launchUrl(uri,
                              mode: LaunchMode
                                  .externalApplication);
                        } catch (_) {}
                        return;
                      }

                      // Prefer WebDAV path when present
                      final ext = (a['extendedData']
                              as Map?)
                          ?.cast<String, dynamic>();
                      final info = (ext?['info']
                              as Map?)
                          ?.cast<String, dynamic>();
                      String? remotePath = (ext?[
                                  'path'] ??
                              info?['path'] ??
                              info?[
                                  'pathRelative'] ??
                              a['relativePath'] ??
                              a['path'] ??
                              a['data'])
                          ?.toString();
                      if (remotePath != null &&
                          remotePath.isNotEmpty &&
                          !remotePath
                              .startsWith('/')) {
                        remotePath = '/$remotePath';
                      }
                      if (remotePath != null) {
                        // normalize accidental double slashes except the initial one
                        remotePath =
                            remotePath.replaceAll(
                                RegExp(r'/{2,}'),
                                '/');
                      }

                      final res =
                          await _downloadAttachmentWithOverlay(
                              base: base,
                              user: user,
                              pass: pass,
                              remotePath:
                                  remotePath,
                              attachmentId: id,
attachmentType: _attachmentType(a));
                      if (res == null) return;
                      final mime = res
                          .headers['content-type'];
                      final bytes = res.bodyBytes;
                      final isImage = (mime ?? '')
                          .startsWith('image/');
                      final isAudio = (mime ?? '')
                              .startsWith(
                                  'audio/') ||
                          name
                              .toLowerCase()
                              .endsWith('.mp3') ||
                          name
                              .toLowerCase()
                              .endsWith('.m4a') ||
                          name
                              .toLowerCase()
                              .endsWith('.wav');
                      if (isImage) {
                        if (!mounted) return;
                        Navigator.of(context).push(
                            CupertinoPageRoute(
                                builder: (_) =>
                                    AttachmentPreviewPage(
                                        name: name,
                                        bytes:
                                            bytes,
                                        mime:
                                            mime)));
                      } else {
                        // Issue #78: siehe
                        // _openOrShareLocalFile
                        final tempDir =
                            (await getTemporaryDirectory())
                                .path;
                        final path =
                            '$tempDir/$name';
                        final file = File(path);
                        await file
                            .writeAsBytes(bytes);
                        await _openOrShareLocalFile(
                            path, name,
                            isAudio: isAudio);
                      }
                    },
                    child: Align(
                      alignment:
                          Alignment.centerLeft,
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons
                              .paperclip),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(size ==
                                      null
                                  ? name
                                  : '$name (${(size / 1024).toStringAsFixed(1)} KB)')),
                        ],
                      ),
                    ),
                  ),
                ),
                if (id != null)
                  CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    // 2.6: ⋯-Menü statt sofort löschendem Mülleimer
                    onPressed: () => _showAttachmentActions(a, name),
                    child: const Icon(CupertinoIcons.ellipsis_circle,
                        size: 20),
                  ),
              ],
            );
          }).toList(),
        ),
    ];
  }

  Future<bool> _confirmDeleteComment() async {
    final l10n = L10n.of(context);
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(l10n.deleteCommentTitle),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel)),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.delete)),
        ],
      ),
    );
    return ok ?? false;
  }

  List<Widget> _commentsSection(BuildContext context) {
    return [
      _SectionHeader(title: L10n.of(context).comments),
      const SizedBox(height: 8),
      if (_commentsLoading)
        const Center(
            child: CupertinoActivityIndicator())
      else if (_comments.isEmpty)
        Text(L10n.of(context).noComments,
            style: const TextStyle(
                color: CupertinoColors.systemGrey))
      else
        Column(
          children: _comments
              .map((c) => _CommentTileInline(
                    comment: c,
                    isMine: (context
                                .read<AppState>()
                                .username ??
                            '') ==
                        c.actorId,
                    onReply: (id) => setState(
                        () => _replyTo = id),
                    onDelete: (id) async {
                  if (!await _confirmDeleteComment()) return;
                  if (!mounted) return;
                      final app =
                          context.read<AppState>();
                      final base = app.baseUrl;
                      final user = app.username;
                      final pass = await app.storage
                          .read(key: 'password');
                      if (base == null ||
                          user == null ||
                          pass == null) return;
                      final ok = await app.api
                          .deleteComment(
                              base,
                              user,
                              pass,
                              widget.cardId,
                              id);
                      if (ok) {
                        setState(() {
                          _comments = _comments
                              .where(
                                  (x) => x.id != id)
                              .toList();
                        });
                        context
                            .read<AppState>()
                            .setCardCommentsCount(
                                widget.cardId,
                                _comments.length);
                      }
                    },
                  ))
              .toList(),
        ),
      const SizedBox(height: 8),
      _buildMentionSuggestions(context),
      Row(
        children: [
          if (_replyTo != null) ...[
            GestureDetector(
              onTap: () =>
                  setState(() => _replyTo = null),
              child: const Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 18,
                  color:
                      CupertinoColors.systemGrey),
            ),
            const SizedBox(width: 6),
            Text(L10n.of(context).reply,
                style: const TextStyle(
                    color: CupertinoColors
                        .systemGrey)),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: CupertinoTextField(
              controller: _commentCtrl,
              placeholder:
                  L10n.of(context).writeComment,
              maxLines: 3,
              minLines: 1,
              // NC 2.0: Pill-Eingabefeld
              padding: const EdgeInsets
                  .symmetric(
                  horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: CupertinoColors
                    .systemGrey
                    .withOpacity(0.12),
                borderRadius:
                    BorderRadius.circular(
                        DT.radiusXl),
              ),
              onSubmitted: (_) => _sendComment(),
              onChanged: (_) => _onCommentChanged(),
            ),
          ),
          const SizedBox(width: 8),
          CupertinoButton.filled(
            padding: const EdgeInsets.all(10),
            borderRadius: BorderRadius.circular(
                DT.radiusFull),
            onPressed: _sendingComment
                ? null
                : _sendComment,
            child: _sendingComment
                ? const CupertinoActivityIndicator()
                : const Icon(
                    CupertinoIcons
                        .paperplane_fill,
                    size: 20),
          ),
        ],
      ),
    ];
  }

  /// Issue #78: Anker-Rect fürs Share-Sheet. Auf dem iPad zeigt iOS
  /// UIActivityViewController als Popover an und verlangt zwingend einen
  /// sourceRect — ohne ihn erscheint das Sheet schlicht nicht (auf dem
  /// iPhone fällt das nicht auf, weil dort ein Modal verwendet wird).
  Rect _shareAnchorRect() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    final size = MediaQuery.of(context).size;
    return Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2), width: 1, height: 1);
  }

  /// Issue #78: Öffnet eine lokal zwischengespeicherte Datei. Audio wird
  /// extern abgespielt; PDFs gehen in den nativen QuickLook-Editor
  /// (Issue #86.3); alles andere direkt ins Share-Sheet mit Quick-Look.
  Future<void> _openOrShareLocalFile(String path, String name,
      {required bool isAudio}) async {
    if (isAudio) {
      try {
        final ok = await launchUrl(Uri.file(path),
            mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {}
    }
    if (!mounted) return;
    // Issue #86.3: PDFs im nativen QuickLook-Markup-Editor öffnen.
    // Bearbeitet der User die Datei (zeichnen, Text, Signatur), bieten
    // wir an, das Ergebnis als NEUE Version an die Karte zu hängen —
    // unter automatisch abgewandeltem Dateinamen, das Original bleibt.
    if (name.toLowerCase().endsWith('.pdf')) {
      final edited = await QuickLookService.editFile(path);
      if (edited == null) {
        // Editor nicht verfügbar → bisheriger Share-Sheet-Flow
        if (!mounted) return;
        await Share.shareXFiles([XFile(path)],
            subject: name, sharePositionOrigin: _shareAnchorRect());
        return;
      }
      if (edited && mounted) {
        await _offerUploadEditedFile(path, name);
      }
      return;
    }
    await Share.shareXFiles([XFile(path)],
        subject: name, sharePositionOrigin: _shareAnchorRect());
  }

  /// Issue #86.3: fragt nach dem Bearbeiten, ob die geänderte Datei als
  /// neue Version angehängt werden soll, und lädt sie dann mit
  /// Auto-Suffix im Namen hoch (z. B. report_bearbeitet_20260917-2130.pdf).
  Future<void> _offerUploadEditedFile(String path, String originalName) async {
    final l10n = L10n.of(context);
    final attach = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(l10n.attachEditedTitle),
        content: Text(l10n.attachEditedMessage),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.discardChanges)),
          CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.attachAsNewVersion)),
        ],
      ),
    );
    if (attach != true || !mounted) return;

    final app = context.read<AppState>();
    final base = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    final boardId = widget.boardId ?? app.activeBoard?.id;
    final stackId = _currentStackId ?? widget.stackId;
    if (base == null ||
        user == null ||
        pass == null ||
        boardId == null ||
        stackId == null) return;

    // Auto-Suffix: name.pdf → name_bearbeitet_yyyyMMdd-HHmm.pdf
    final now = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}';
    final dot = originalName.lastIndexOf('.');
    final base_ = dot > 0 ? originalName.substring(0, dot) : originalName;
    final ext = dot > 0 ? originalName.substring(dot) : '';
    final newName = '${base_}_bearbeitet_$stamp$ext';

    try {
      final bytes = await File(path).readAsBytes();
      final token = TransferCancelToken();
      final ok = await _runWithTransferOverlay<bool>(
            title: l10n.attachmentUploading,
            token: token,
            run: () => app.api.uploadCardAttachment(base, user, pass,
                boardId: boardId,
                stackId: stackId,
                cardId: widget.cardId,
                bytes: bytes,
                filename: newName,
                cancelToken: token),
          ) ??
          false;
      if (!mounted || token.cancelled) return;
      if (ok) {
        await _loadAttachments();
      } else {
        await showCupertinoDialog(
          context: context,
          builder: (ctx) => CupertinoAlertDialog(
            title: Text(l10n.uploadFailed),
            content: Text(l10n.fileAttachFailed),
            actions: [
              CupertinoDialogAction(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(l10n.ok))
            ],
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _showShare() async {
    final app = context.read<AppState>();
    final boardId = widget.boardId ?? app.activeBoard?.id;
    final stackId = _currentStackId ?? widget.stackId;
    final baseUrl = app.baseUrl;
    final title = _titleCtrl.text.isEmpty
        ? (_card?.title ?? L10n.of(context).card)
        : _titleCtrl.text;
    final desc = _descCtrl.text.trim();
    String? webUrl;
    if (baseUrl != null && boardId != null && stackId != null) {
      final base = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;
      webUrl =
          '$base/apps/deck/#/board/$boardId/stack/$stackId/card/${widget.cardId}';
    }
    await showCupertinoModalPopup(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(L10n.of(context).share),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.of(ctx).pop();
              final content = [
                title,
                if (webUrl != null) webUrl,
                if (desc.isNotEmpty) '\n$desc',
              ].join('\n');
              // Issue #78: iPad braucht sharePositionOrigin (Popover-Anker)
              Share.share(content,
                  subject: title, sharePositionOrigin: _shareAnchorRect());
            },
            child: Text(L10n.of(context).systemShare),
          ),
          if (webUrl != null)
            CupertinoActionSheetAction(
              onPressed: () async {
                Navigator.of(ctx).pop();
                await Clipboard.setData(ClipboardData(text: webUrl!));
              },
              child: Text(L10n.of(context).copyLink),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          isDefaultAction: true,
          child: Text(L10n.of(context).cancel),
        ),
      ),
    );
  }

  Future<void> _pickDueDate(BuildContext context) async {
    final now = DateTime.now();
    var selected = _due?.toLocal() ??
        DateTime(now.year, now.month, now.day + 1, 9);
    final confirmed = await _showPickerSheet(
      confirmLabel: L10n.of(context).editDone,
      picker: CupertinoDatePicker(
        initialDateTime: selected,
        minimumYear: now.year - 5,
        maximumYear: now.year + 10,
        use24hFormat: MediaQuery.of(context).alwaysUse24HourFormat ||
            L10n.of(context).locale.languageCode != 'en',
        onDateTimeChanged: (v) => selected = v,
      ),
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _due = selected;
      _dueDirty = true;
    });
    await _savePatch({'duedate': selected.toUtc().toIso8601String()});
  }

  /// Auswahl-Blatt mit Rad. Nur der Bestätigen-Knopf liefert `true`,
  /// Abbrechen und Danebentippen ändern nichts.
  Future<bool> _showPickerSheet(
      {required Widget picker, required String confirmLabel}) async {
    final ok = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: CupertinoColors.systemBackground.resolveFrom(ctx),
          borderRadius:
              const BorderRadius.vertical(top: Radius.circular(DT.radiusXl)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CupertinoButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(L10n.of(context).cancel),
                  ),
                  CupertinoButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(confirmLabel,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              SizedBox(height: 216, child: picker),
            ],
          ),
        ),
      ),
    );
    return ok ?? false;
  }

  Future<void> _pickStack(BuildContext context) async {
    if (_columns.isEmpty) return;
    final idxCurrent = _columns.indexWhere((c) => c.id == _currentStackId);
    int sel = idxCurrent >= 0 ? idxCurrent : 0;
    final confirmed = await _showPickerSheet(
      confirmLabel: L10n.of(context).move,
      picker: CupertinoPicker(
        itemExtent: 36,
        scrollController: FixedExtentScrollController(initialItem: sel),
        onSelectedItemChanged: (v) => sel = v,
        children: _columns.map((c) => Center(child: Text(c.title))).toList(),
      ),
    );
    if (!confirmed || !mounted) return;
    final prevStack = _currentStackId;
    final newStack = _columns[sel].id;
    if (prevStack == null || newStack == prevStack) return;
    final boardId = widget.boardId ?? _app.activeBoard?.id;
    void moveLocally(int from, int to) {
      _update(() => _currentStackId = to);
      if (boardId != null) {
        _app.updateLocalCard(
            boardId: boardId,
            stackId: from,
            cardId: widget.cardId,
            moveToStackId: to);
      }
    }

    // Offenen Text noch unter der alten Liste sichern
    await _saveTextNow();
    moveLocally(prevStack, newStack);
    final ok = await _savePatch({'stackId': newStack}, useStackId: prevStack);
    if (!ok) moveLocally(newStack, prevStack);
  }

  Future<void> _editLabels(BuildContext context) async {
    // Build label list: aggregate from cards + complement with board detail/boards list if available
    final app = context.read<AppState>();
    final labelBoardId = widget.boardId ?? app.activeBoard?.id;
    final cols = labelBoardId == null
        ? const <deck.Column>[]
        : app.columnsForBoard(labelBoardId);
    final map = <int, Label>{};
    for (final c in cols.expand((c) => c.cards)) {
      for (final l in c.labels) {
        map[l.id] = l;
      }
    }
    try {
      final baseUrl = app.baseUrl;
      final user = app.username;
      final pass = await app.storage.read(key: 'password');
      final boardId = widget.boardId ?? app.activeBoard?.id;
      if (baseUrl != null && user != null && pass != null && boardId != null) {
        // Prefer board detail (tends to include labels)
        final detail =
            await app.api.fetchBoardDetail(baseUrl, user, pass, boardId);
        List? lbls;
        if (detail != null) {
          lbls = detail['labels'] as List?;
        }
        if (lbls == null) {
          // Fallback: boards list entry
          final boards = await app.api.fetchBoardsRaw(baseUrl, user, pass);
          final current = boards.firstWhere(
              (b) => (b['id'] as num?)?.toInt() == boardId,
              orElse: () => const {});
          lbls = current['labels'] as List?;
        }
        if (lbls != null) {
          for (final e in lbls.whereType<Map>()) {
            final id = (e['id'] as num?)?.toInt();
            final title = (e['title'] ?? e['name'] ?? '').toString();
            final color = (e['color'] ?? '').toString();
            if (id != null) map[id] = Label(id: id, title: title, color: color);
          }
        }
      }
    } catch (_) {}
    _allLabels = map.values.toList();
    final selected =
        Set<int>.from((_card?.labels ?? const []).map((l) => l.id));
    if (!mounted) return;
    final before = Set<int>.from(selected);
    Label? created;
    await showCupertinoModalPopup(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Container(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.6),
          decoration: BoxDecoration(
            color: CupertinoColors.systemBackground.resolveFrom(sheetContext),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(DT.radiusXl)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const SizedBox(width: 20),
                    Expanded(
                      child: Text(L10n.of(context).labelsCaption,
                          style: CupertinoTheme.of(sheetContext)
                              .textTheme
                              .navTitleTextStyle),
                    ),
                    CupertinoButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: Text(L10n.of(context).editDone,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                    children: [
                      for (final l in _allLabels)
                        CupertinoButton(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          onPressed: () => setSheet(() {
                            if (!selected.remove(l.id)) selected.add(l.id);
                          }),
                          child: Row(
                            children: [
                              Container(
                                width: 14,
                                height: 14,
                                decoration: BoxDecoration(
                                    color: _labelColor(l),
                                    shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  l.title.isEmpty ? 'Label ${l.id}' : l.title,
                                  style: TextStyle(
                                      color: CupertinoColors.label
                                          .resolveFrom(sheetContext)),
                                ),
                              ),
                              if (selected.contains(l.id))
                                const Icon(CupertinoIcons.check_mark, size: 20),
                            ],
                          ),
                        ),
                      if (app.localMode)
                        CupertinoButton(
                          onPressed: () async {
                            final title = await _askLabelTitle(sheetContext);
                            if (title == null || !sheetContext.mounted) return;
                            created = Label(
                                id: -DateTime.now().millisecondsSinceEpoch,
                                title: title,
                                color: '#AAAAAA');
                            Navigator.of(sheetContext).pop();
                          },
                          child: Text(L10n.of(context).addNewLabel),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted) return;
    for (final l in _allLabels) {
      if (before.contains(l.id) != selected.contains(l.id)) {
        await _toggleLabel(l, remove: before.contains(l.id));
        if (!mounted) return;
      }
    }
    if (created != null) await _toggleLabel(created!, remove: false);
  }

  Future<String?> _askLabelTitle(BuildContext ctx) async {
    final ctrl = TextEditingController();
    final ok = await showCupertinoDialog<bool>(
      context: ctx,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(L10n.of(context).newLabel),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: CupertinoTextField(
              controller: ctrl,
              placeholder: L10n.of(context).title,
              autofocus: true),
        ),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(L10n.of(context).cancel)),
          CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(L10n.of(context).create)),
        ],
      ),
    );
    final title = ctrl.text.trim();
    return ok == true && title.isNotEmpty ? title : null;
  }

  Future<void> _toggleLabel(Label label, {required bool remove}) async {
    if (_card == null) return;
    final current = List<Label>.from(_card!.labels);
    final next = remove
        ? current.where((l) => l.id != label.id).toList()
        : [...current.where((l) => l.id != label.id), label];
    // Optimistic local update
    setState(() {
      _saving = true;
      _labelsDirty = true;
      _card = _card!.copyWith(labels: next);
    });
    // push to app state immediately for board list consistency
    final app = context.read<AppState>();
    final bIdInit = widget.boardId ?? app.activeBoard?.id;
    final sIdInit = _currentStackId ?? widget.stackId;
    if (bIdInit != null && sIdInit != null) {
      app.updateLocalCard(
          boardId: bIdInit,
          stackId: sIdInit,
          cardId: widget.cardId,
          setLabels: next);
    }
    // Persist: try API v1.1 assign/remove first, then updateCard; else rollback
    final baseUrl = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    final bId = widget.boardId ?? app.activeBoard?.id;
    final sId = _currentStackId ?? widget.stackId;
    bool ok = false;
    if (baseUrl != null &&
        user != null &&
        pass != null &&
        bId != null &&
        sId != null) {
      try {
        if (remove) {
          await app.api.removeLabelFromCard(
              baseUrl, user, pass, widget.cardId, label.id,
              boardId: bId, stackId: sId);
        } else {
          await app.api.addLabelToCard(
              baseUrl, user, pass, widget.cardId, label.id,
              boardId: bId, stackId: sId);
        }
        ok = true;
        if (app.activeBoard != null)
          unawaited(app.refreshColumnsFor(app.activeBoard!));
      } catch (_) {}
    }
    // Kein Ausweichen auf das Speichern der ganzen Karte: Deck ignoriert
    // Schlagworte dort und meldet trotzdem Erfolg.
    if (!ok) {
      setState(() {
        _card = _card!.copyWith(labels: current);
        _labelsDirty = false;
      });
      if (mounted) {
        unawaited(_showSimpleInfo(
            L10n.of(context).hint, L10n.of(context).notSaved));
      }
    }
    // sync app state columns immediately
    final boardId = widget.boardId ?? app.activeBoard?.id;
    final stackId = _currentStackId ?? widget.stackId;
    if (boardId != null && stackId != null) {
      app.updateLocalCard(
          boardId: boardId,
          stackId: stackId,
          cardId: widget.cardId,
          setLabels: ok ? next : current);
    }
    // after success, fetch fresh card to ensure final state matches server
    if (ok &&
        boardId != null &&
        stackId != null &&
        app.baseUrl != null &&
        app.username != null) {
      unawaited(() async {
        try {
          final pass2 = await app.storage.read(key: 'password');
          final fresh = await app.api.fetchCard(app.baseUrl!, app.username!,
              pass2 ?? '', boardId, stackId, widget.cardId);
          if (fresh != null && mounted) {
            final c = CardItem.fromJson(fresh);
            setState(() {
              _card = c;
              _labelsDirty = false;
            });
            app.updateLocalCard(
                boardId: boardId,
                stackId: stackId,
                cardId: widget.cardId,
                setLabels: c.labels);
          }
        } catch (_) {}
      }());
    }
    // Do not trigger full board refresh here to keep UI snappy; autosync/next actions will refresh
    if (mounted)
      setState(() {
        _saving = false;
      });
  }

  Future<void> _assignUser(BuildContext context) async {
    final app = context.read<AppState>();
    final baseUrl = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (baseUrl == null || user == null || pass == null) return;
    final queryCtrl = TextEditingController();
    List<UserRef> results = const [];
    Timer? debounce;
    bool searching = false;
    // Persist current user and board owner across StatefulBuilder rebuilds
    UserRef? meRef;
    UserRef? ownerRef;
    List<UserRef> boardMemberRefs = const [];
    // Restrict to board members when available
    Set<String> members = {};
    final boardId = widget.boardId ?? app.activeBoard?.id;
    if (boardId != null) {
      try {
        members =
            await app.api.fetchBoardMemberUids(baseUrl, user, pass, boardId);
      } catch (_) {}
      // Normalize to lowercase to avoid case-mismatch between sharees.id and board member uids
      members = members.map((e) => e.toLowerCase()).toSet();
    }
    // Preload current user and board owner once to avoid per-keystroke requests
    try {
      meRef = await app.api.fetchCurrentUser(baseUrl, user, pass);
    } catch (_) {}
    if (boardId != null) {
      try {
        final detail =
            await app.api.fetchBoardDetail(baseUrl, user, pass, boardId);
        if (detail != null) {
          final refs = <UserRef>[];
          void addRef(UserRef ref) {
            final id = ref.id.trim();
            if (id.isEmpty) return;
            final dn = ref.displayName.trim();
            final normalized = UserRef(
              id: id,
              displayName: dn.isEmpty ? id : dn,
              shareType: ref.shareType,
              altId: ref.altId,
            );
            final idLower = id.toLowerCase();
            final exists = refs.any((r) => r.id.toLowerCase() == idLower);
            if (!exists) {
              refs.add(normalized);
              members.add(idLower);
            }
          }

          void addFrom(dynamic v) {
            if (v is List) {
              for (final e in v) {
                if (e is Map) {
                  final map = e.cast<String, dynamic>();
                  final participant = map['participant'];
                  if (participant is Map) {
                    addRef(
                        UserRef.fromJson(participant.cast<String, dynamic>()));
                  } else {
                    addRef(UserRef.fromJson(map));
                  }
                } else if (e is String || e is num) {
                  final id = e.toString();
                  addRef(UserRef(id: id, displayName: id));
                }
              }
            }
          }

          final owner = detail['owner'];
          if (owner is Map) {
            final uid = (owner['uid'] ?? owner['id'] ?? '').toString();
            final dnRaw = (owner['displayname'] ??
                    owner['displayName'] ??
                    owner['name'] ??
                    owner['label'] ??
                    '')
                .toString();
            if (uid.isNotEmpty) {
              final dn = dnRaw.isEmpty ? uid : dnRaw;
              ownerRef = UserRef(id: uid, displayName: dn, shareType: 0);
              addRef(ownerRef!);
            }
          }
          addFrom(detail['users']);
          addFrom(detail['acl']);
          addFrom(detail['activeSessions']);
          boardMemberRefs = refs;
        }
      } catch (_) {}
    }
    // Start with a visible spinner and trigger initial search once the sheet is shown
    searching = true;
    bool _initialSearchTriggered = false;
    await showCupertinoModalPopup(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        Future<void> Function()? runSearch;
        runSearch = () async {
          setS(() {
            searching = true;
          });
          try {
            results = await app.api
                .searchSharees(baseUrl, user, pass, queryCtrl.text.trim());
          } finally {
            setS(() {
              searching = false;
            });
          }
        };
        if (!_initialSearchTriggered) {
          _initialSearchTriggered = true;
          // run once after build
          Future.microtask(() => runSearch?.call());
        }
        final q = queryCtrl.text.trim().toLowerCase();
        var filtered = results
            .where((r) => (r.shareType ?? 0) == 0)
            // Client-side name matching: ONLY display name or account id (case-insensitive)
            .where((r) {
          if (q.isEmpty) return true;
          final dn = r.displayName.toLowerCase();
          final id = r.id.toLowerCase();
          return dn.contains(q) || id.contains(q);
        }).toList();
        // Restrict to board members when we have the set
        if (members.isNotEmpty) {
          filtered = filtered
              .where((r) => members.contains(r.id.toLowerCase()))
              .toList();
        }
        // Ensure current user is visible when query matches own name/id
        if (meRef != null) {
          final meId = meRef!.id.toLowerCase();
          final meDn = meRef!.displayName.toLowerCase();
          final match = q.isEmpty || meId.contains(q) || meDn.contains(q);
          final already = filtered.any((r) => r.id.toLowerCase() == meId);
          final allowed = members.isEmpty || members.contains(meId);
          if (match && !already && allowed) {
            filtered = [meRef!, ...filtered];
          }
        }
        // Ensure board owner is also visible if matches and not present
        if (ownerRef != null) {
          final oid = ownerRef!.id.toLowerCase();
          final odn = ownerRef!.displayName.toLowerCase();
          final match = q.isEmpty || oid.contains(q) || odn.contains(q);
          final already = filtered.any((r) => r.id.toLowerCase() == oid);
          final allowed = members.isEmpty || members.contains(oid);
          if (match && !already && allowed) {
            filtered = [ownerRef!, ...filtered];
          }
        }
        // Ensure board members from board detail are visible even if sharees search is incomplete
        if (boardMemberRefs.isNotEmpty) {
          for (final r in boardMemberRefs) {
            final idLower = r.id.toLowerCase();
            if (idLower.isEmpty) continue;
            final dnLower = r.displayName.toLowerCase();
            final match =
                q.isEmpty || idLower.contains(q) || dnLower.contains(q);
            final already = filtered.any((u) => u.id.toLowerCase() == idLower);
            final allowed = members.isEmpty || members.contains(idLower);
            if (match && !already && allowed) {
              filtered.add(r);
            }
          }
        }
        return CupertinoActionSheet(
          title: Text(L10n.of(context).assignTo),
          message: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CupertinoTextField(
                controller: queryCtrl,
                placeholder: L10n.of(context).userOrGroupSearch,
                onChanged: (v) {
                  debounce?.cancel();
                  debounce = Timer(const Duration(milliseconds: 500),
                      () => runSearch?.call());
                },
                onSubmitted: (_) => runSearch?.call(),
              ),
              const SizedBox(height: 8),
              if (searching)
                const CupertinoActivityIndicator()
              else ...[
                SizedBox(
                  height: 260,
                  child: ListView(
                    children: filtered
                        .map((u) => CupertinoActionSheetAction(
                              onPressed: () async {
                                Navigator.of(ctx).pop();
                                await _toggleAssignee(u, remove: false);
                              },
                              child: Text(
                                (() {
                                  final dn = u.displayName.trim();
                                  final id = u.id.trim();
                                  if (dn.isEmpty) return id;
                                  if (dn.toLowerCase() == id.toLowerCase())
                                    return dn;
                                  return '$dn ($id)';
                                })(),
                                style: TextStyle(
                                    color:
                                        CupertinoColors.label.resolveFrom(ctx)),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ],
          ),
          cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.of(ctx).pop(),
            isDefaultAction: true,
            child: Text(L10n.of(context).cancel),
          ),
        );
      }),
    );
  }

  Future<void> _toggleAssignee(UserRef userRef, {required bool remove}) async {
    final app = context.read<AppState>();
    final baseUrl = app.baseUrl;
    final user = app.username;
    final pass = await app.storage.read(key: 'password');
    if (baseUrl == null || user == null || pass == null) return;
    if (_card == null) return;
    setState(() {
      _saving = true;
      _assigneesDirty = true;
    });
    // Immediate visual feedback: hide pill optimistically on remove; unhide on add
    final idLower = userRef.id.toLowerCase();
    if (remove) {
      setState(() {
        _assigneesHide.add(idLower);
      });
    } else {
      setState(() {
        _assigneesHide.remove(idLower);
      });
    }
    // optimistic local update
    final current = List<UserRef>.from(_card!.assignees);
    final next = remove
        ? current.where((u) => u.id != userRef.id).toList()
        : [...current.where((u) => u.id != userRef.id), userRef];
    setState(() {
      _card = _card!.copyWith(assignees: next);
    });
    final bId2 = widget.boardId ?? app.activeBoard?.id;
    final sId2 = _currentStackId ?? widget.stackId;
    if (bId2 != null && sId2 != null) {
      app.updateLocalCard(
          boardId: bId2,
          stackId: sId2,
          cardId: widget.cardId,
          setAssignees: next);
    }
    bool ok = false;
    String? err;
    try {
      if (bId2 != null && sId2 != null) {
        if (remove) {
          await app.api.unassignUserFromCard(baseUrl, user, pass,
              boardId: bId2,
              stackId: sId2,
              cardId: widget.cardId,
              userId: userRef.id);
        } else {
          await app.api.assignUserToCard(baseUrl, user, pass,
              boardId: bId2,
              stackId: sId2,
              cardId: widget.cardId,
              userId: userRef.id);
        }
        ok = true;
      }
      if (!ok) {
        // Try updateCard with assignedUsers list
        final ids = next.map((u) => u.id).toList();
        try {
          ok = await _savePatch({'assignedUsers': ids});
        } catch (e) {
          err = e.toString();
        }
      }
      if (!ok) {
        // fallback old endpoints
        try {
          if (remove) {
            await app.api.removeAssigneeFromCard(
                baseUrl, user, pass, widget.cardId, userRef.id);
          } else {
            await app.api.addAssigneeToCard(
                baseUrl, user, pass, widget.cardId, userRef.id);
          }
          ok = true;
        } catch (e) {
          err = e.toString();
        }
      }
      if (ok) {
        // fetch fresh card to ensure UI and board state exactly match server
        final boardId = widget.boardId ?? app.activeBoard?.id;
        final stackId = _currentStackId ?? widget.stackId;
        if (boardId != null && stackId != null) {
          unawaited(() async {
            try {
              final fresh = await app.api.fetchCard(
                  baseUrl, user, pass, boardId, stackId, widget.cardId);
              if (fresh != null && mounted) {
                final c = CardItem.fromJson(fresh);
                setState(() {
                  _card = c;
                  _assigneesDirty = false;
                });
                app.updateLocalCard(
                    boardId: boardId,
                    stackId: stackId,
                    cardId: widget.cardId,
                    setAssignees: c.assignees);
              }
            } catch (_) {}
          }());
        }
      }
    } finally {
      if (!ok) {
        // revert
        setState(() {
          _assigneesHide.remove(idLower); // show back if operation failed
          _card = _card!.copyWith(assignees: current);
        });
        if (bId2 != null && sId2 != null) {
          app.updateLocalCard(
              boardId: bId2,
              stackId: sId2,
              cardId: widget.cardId,
              setAssignees: current);
        }
        // show friendly error if user not part of board
        final msg = (err != null &&
                err!.toLowerCase().contains('not part of the board'))
            ? L10n.of(context).assignNotMember
            : L10n.of(context).assignFailed;
        // non-blocking info dialog
        // ignore if context is not mounted
        if (mounted) {
          // Use a lightweight CupertinoAlertDialog
          // Delay slightly to avoid setState conflicts
          Future.microtask(() {
            showCupertinoDialog(
              context: context,
              builder: (ctx) => CupertinoAlertDialog(
                title: Text(L10n.of(context).hint),
                content: Text(msg),
                actions: [
                  CupertinoDialogAction(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(L10n.of(context).ok)),
                ],
              ),
            );
          });
        }
      }
      if (mounted)
        setState(() {
          _saving = false;
        });
    }
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    // Zurück innerhalb der 0,8 s nach dem Tippen: Rest noch speichern.
    // Als Microtask, weil dispose() mitten im Frame läuft.
    final pending = _pendingTextPatch();
    if (pending.isNotEmpty) Future.microtask(() => _savePatch(pending));
    _commentCtrl.dispose();
    _mentionDebounce?.cancel();
    _descFocus.dispose();
    _titleCtrl.dispose();
    _titleFocus.dispose();
    _descCtrl.dispose();
    super.dispose();
  }
}

class _PickedFile {
  final String name;
  final List<int>? bytes;
  _PickedFile({required this.name, required this.bytes});
}

enum _AttachmentSource { file, photo }

Future<_PickedFile?> _pickAttachment(BuildContext context) async {
  if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) {
    return _pickFile();
  }
  final choice = await showCupertinoModalPopup<_AttachmentSource>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: Text(L10n.of(ctx).addAttachment),
      actions: [
        CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(_AttachmentSource.photo),
          child: Text(L10n.of(ctx).photoLibrary),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(_AttachmentSource.file),
          child: Text(L10n.of(ctx).files),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        onPressed: () => Navigator.of(ctx).pop(),
        isDefaultAction: true,
        child: Text(L10n.of(ctx).cancel),
      ),
    ),
  );
  if (choice == null) return null;
  if (choice == _AttachmentSource.photo) return _pickPhotoFromLibrary();
  return _pickFile();
}

Future<_PickedFile?> _pickPhotoFromLibrary() async {
  try {
    final picker = ImagePicker();
    final file = await picker.pickImage(
        source: ImageSource.gallery, requestFullMetadata: false);
    if (file == null) return null;
    final data = await file.readAsBytes();
    var name = file.name;
    if (name.isEmpty || name.startsWith('image_picker')) {
      name = _fallbackPhotoName(file.path);
    }
    return _PickedFile(name: name, bytes: data);
  } catch (_) {
    return null;
  }
}

String _fallbackPhotoName(String path) {
  final ext = _fileExtension(path);
  final ts = _formatTimestamp(DateTime.now().toLocal());
  return 'photo_$ts$ext';
}

String _fileExtension(String path) {
  final idx = path.lastIndexOf('.');
  if (idx == -1 || idx == path.length - 1) return '.jpg';
  return path.substring(idx);
}

String _formatTimestamp(DateTime dt) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)}_${two(dt.hour)}-${two(dt.minute)}-${two(dt.second)}';
}

Future<_PickedFile?> _pickFile() async {
  try {
    final res = await FilePicker.pickFiles(
      withData: false, // prefer stream/path on iOS for reliability
      withReadStream: true,
      allowMultiple: false,
      type: FileType.any,
      compressionQuality: 0,
    );
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.first;
    List<int>? data = f.bytes;
    // Try readStream first (best for iOS security-scoped URLs)
    if (data == null && f.readStream != null) {
      try {
        final chunks = <int>[];
        await for (final chunk in f.readStream!) {
          chunks.addAll(chunk);
        }
        data = chunks;
      } catch (_) {}
    }
    // Fallback to file path
    if (data == null && f.path != null && !kIsWeb) {
      try {
        data = await File(f.path!).readAsBytes();
      } catch (_) {}
    }
    return _PickedFile(name: f.name, bytes: data);
  } catch (_) {
    return null;
  }
}

class _MentionQuery {
  final String query;
  final int atIndex;
  final int cursor;
  const _MentionQuery(
      {required this.query, required this.atIndex, required this.cursor});
}

class _MentionMatch {
  final int start;
  final int end;
  final CommentMention mention;
  _MentionMatch(
      {required this.start, required this.end, required this.mention});
}

// Erkennt nackte URLs (http/https/mailto) für Auto-Verlinkung in Kommentaren.
// Pragmatisch und tolerant: stoppt an Whitespace und schließenden Klammern,
// um auch URLs in Klammern wie "(https://…)" sauber zu linken.
final RegExp _kCommentUrlRegex = RegExp(
  r'(?:https?://|mailto:)[^\s<>"\)]+',
  caseSensitive: false,
);

Future<void> _openCommentLink(String href) async {
  final uri = Uri.tryParse(href);
  if (uri == null) return;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https' && scheme != 'mailto') return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Silent fail — Tap soll nicht crashen, wenn keine App den Link
    // verarbeiten kann.
  }
}

class _CommentSegment {
  final int start;
  final int end;
  final String type; // 'mention' | 'url'
  final dynamic payload;
  const _CommentSegment(
      {required this.start,
      required this.end,
      required this.type,
      required this.payload});
}

List<InlineSpan> _buildCommentSpans(
    CommentItem comment, TextStyle baseStyle, TextStyle mentionStyle) {
  final message = comment.message;
  if (message.isEmpty) {
    return [TextSpan(text: message, style: baseStyle)];
  }

  // 1) Mentions sammeln
  final segments = <_CommentSegment>[];
  for (final m in comment.mentions) {
    final id = m.mentionId;
    if (id.isEmpty) continue;
    final tokens = ['@"$id"', '@$id'];
    for (final t in tokens) {
      var idx = message.indexOf(t);
      while (idx >= 0) {
        segments.add(_CommentSegment(
            start: idx, end: idx + t.length, type: 'mention', payload: m));
        idx = message.indexOf(t, idx + t.length);
      }
    }
  }

  // 2) URLs sammeln (sofern sie nicht in einem Mention-Bereich liegen)
  for (final match in _kCommentUrlRegex.allMatches(message)) {
    final overlaps = segments.any((s) =>
        match.start < s.end && match.end > s.start && s.type == 'mention');
    if (overlaps) continue;
    segments.add(_CommentSegment(
        start: match.start,
        end: match.end,
        type: 'url',
        payload: match.group(0)!));
  }

  if (segments.isEmpty) {
    return [TextSpan(text: message, style: baseStyle)];
  }

  segments.sort((a, b) => a.start.compareTo(b.start));

  final linkStyle = baseStyle.copyWith(
    color: CupertinoColors.activeBlue,
    decoration: TextDecoration.underline,
  );

  final spans = <InlineSpan>[];
  var pos = 0;
  for (final seg in segments) {
    if (seg.start < pos) continue; // Überlappung -> verwerfen
    if (seg.start > pos) {
      spans.add(TextSpan(
          text: message.substring(pos, seg.start), style: baseStyle));
    }
    if (seg.type == 'mention') {
      final m = seg.payload;
      final dn = m.mentionDisplayName.isNotEmpty
          ? m.mentionDisplayName
          : m.mentionId;
      spans.add(TextSpan(text: '@$dn', style: mentionStyle));
    } else {
      final href = seg.payload as String;
      spans.add(TextSpan(
        text: message.substring(seg.start, seg.end),
        style: linkStyle,
        recognizer: TapGestureRecognizer()..onTap = () => _openCommentLink(href),
      ));
    }
    pos = seg.end;
  }
  if (pos < message.length) {
    spans.add(TextSpan(text: message.substring(pos), style: baseStyle));
  }
  return spans;
}

class _CommentTileInline extends StatelessWidget {
  final CommentItem comment;
  final bool isMine;
  final ValueChanged<int> onReply;
  final ValueChanged<int> onDelete;
  const _CommentTileInline(
      {required this.comment,
      required this.isMine,
      required this.onReply,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final ts = comment.creationDateTime.toLocal().toString().substring(0, 16);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoTheme.of(context).barBackgroundColor.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CupertinoColors.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(
                      comment.actorDisplayName.isEmpty
                          ? comment.actorId
                          : comment.actorDisplayName,
                      style: const TextStyle(fontWeight: FontWeight.w600))),
              Text(ts,
                  style: const TextStyle(
                      fontSize: 12, color: CupertinoColors.systemGrey)),
            ],
          ),
          const SizedBox(height: 6),
          if (comment.replyTo != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: CupertinoColors.systemGrey5.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_short(comment.replyTo!.message),
                  style: const TextStyle(
                      fontSize: 12, color: CupertinoColors.systemGrey)),
            ),
          RichText(
            text: TextSpan(
              style: CupertinoTheme.of(context).textTheme.textStyle,
              children: _buildCommentSpans(
                comment,
                CupertinoTheme.of(context).textTheme.textStyle,
                CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                      color: CupertinoColors.activeBlue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                onPressed: () => onReply(comment.id),
                child: Text(L10n.of(context).reply.replaceAll(' …', ''),
                    style: const TextStyle(fontSize: 12)),
              ),
              if (isMine)
                CupertinoButton(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  onPressed: () => onDelete(comment.id),
                  child: Text(L10n.of(context).delete,
                      style: const TextStyle(
                          fontSize: 12, color: CupertinoColors.destructiveRed)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _short(String src) =>
      src.length > 100 ? (src.substring(0, 100) + '…') : src;
}

class _LabelPill extends StatelessWidget {
  final Label label;
  const _LabelPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final bg = _labelColor(label);
    final textColor = _bestTextColor(bg);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(label.title.isEmpty ? 'Label' : label.title,
          style: TextStyle(
              color: textColor, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

Color _labelColor(Label label) {
  Color bg = CupertinoColors.systemGrey4;
  // best-effort parse
  String s = label.color.trim();
  if (s.isNotEmpty) {
    if (s.startsWith('#')) s = s.substring(1);
    if (s.length == 3) s = s.split('').map((c) => '$c$c').join();
    if (s.length == 6) s = 'FF$s';
    final val = int.tryParse(s, radix: 16);
    if (val != null) bg = Color(val);
  }
  return bg;
}

Color _bestTextColor(Color bg) {
  final r = bg.red / 255.0;
  final g = bg.green / 255.0;
  final b = bg.blue / 255.0;
  double lum(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  final L = 0.2126 * lum(r) + 0.7152 * lum(g) + 0.0722 * lum(b);
  return L > 0.179 ? CupertinoColors.black : CupertinoColors.white;
}

class _PropertyRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget? value;
  final Widget? trailing;
  final VoidCallback onTap;
  final bool last;
  const _PropertyRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.trailing,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final muted = CupertinoColors.secondaryLabel.resolveFrom(context);
    // Bei sehr großer Schrift passen Name und Wert nicht nebeneinander.
    final stacked = MediaQuery.textScalerOf(context).scale(10) >= 18;
    final content = Align(
        alignment: stacked ? Alignment.centerLeft : Alignment.centerRight,
        child: value ?? const SizedBox.shrink());
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: last
            ? null
            : BoxDecoration(
                border: Border(
                    bottom: BorderSide(
                        color: CupertinoColors.separator.resolveFrom(context),
                        width: DT.dividerThin))),
        child: Row(
          children: [
            Icon(icon, size: 20, color: muted),
            const SizedBox(width: 10),
            if (stacked)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(label, style: TextStyle(color: muted)),
                    content,
                  ],
                ),
              )
            else ...[
              Text(label, style: TextStyle(color: muted)),
              const SizedBox(width: 16),
              Expanded(child: content),
            ],
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    // NC 2.0: Sektions-Header in UPPERCASE-Caption-Optik — ruhiger
    // Rhythmus in der Detailansicht, klare Gliederung.
    return Row(
      children: [
        Expanded(
            child: Text(title.toUpperCase(),
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: CupertinoColors.secondaryLabel
                        .resolveFrom(context)))),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _AssigneePill extends StatelessWidget {
  final UserRef user;
  final VoidCallback onRemove;
  const _AssigneePill({required this.user, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final bg = CupertinoColors.tertiarySystemFill.resolveFrom(context);
    final fg = CupertinoColors.label.resolveFrom(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              user.displayName.isEmpty ? user.id : user.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  color: fg, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onRemove,
            child:
                Icon(CupertinoIcons.clear_circled_solid, size: 16, color: fg),
          ),
        ],
      ),
    );
  }
}

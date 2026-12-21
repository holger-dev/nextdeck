import 'package:flutter/cupertino.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_localizations.dart';
import 'package:markdown/markdown.dart' as md;

/// Beschreibung einer Karte: lesen, Aufgaben abhaken, per Tipp bearbeiten.
///
/// Gelesen wird nur der Text. Sobald das Feld den Fokus hat, erscheint eine
/// Formatleiste über der Tastatur. Gespeichert wird vom Aufrufer über den
/// [controller].
class MarkdownEditor extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String title;
  final String placeholder;
  final bool saving;
  const MarkdownEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.title,
    required this.placeholder,
    this.saving = false,
  });

  @override
  State<MarkdownEditor> createState() => _MarkdownEditorState();
}

class _MarkdownEditorState extends State<MarkdownEditor> {
  bool _editing = false;
  // Solange das „Aa"-Menü offen ist, verliert das Feld kurz den Fokus —
  // das darf die Bearbeitung nicht beenden.
  bool _menuOpen = false;
  final _bar = OverlayPortalController();
  // Letzter bekannter Text — für die Enter-Erkennung in _handleTextChanged.
  String _lastText = '';

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onFocusChanged() {
    if (!mounted) return;
    if (widget.focusNode.hasFocus) {
      _bar.show();
    } else {
      _bar.hide();
      if (!_menuOpen) setState(() => _editing = false);
    }
  }

  void _enterEdit() {
    _lastText = widget.controller.text;
    // Bei jedem Einstieg ans Textende, statt an eine alte Position
    widget.controller.selection =
        TextSelection.collapsed(offset: _lastText.length);
    setState(() => _editing = true);
    widget.focusNode.requestFocus();
  }

  /// Issue #82: Enter in einer Task-/Bullet-Zeile führt die Liste fort.
  /// - `- [ ] Foo` + Enter  → neue Zeile beginnt mit `- [ ] `
  /// - `- Foo` + Enter      → neue Zeile beginnt mit `- `
  /// - leere Listenzeile + Enter → Marker wird entfernt (Liste beendet),
  ///   wie man es aus üblichen Markdown-Editoren kennt.
  void _handleTextChanged(String newText) {
    final old = _lastText;
    _lastText = newText;
    // Nur reagieren, wenn genau EIN Zeichen dazukam und das ein \n ist —
    // schließt Paste-Operationen und Löschungen aus.
    if (newText.length != old.length + 1) return;
    final sel = widget.controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return;
    final pos = sel.start;
    if (pos < 1 || newText[pos - 1] != '\n') return;

    // Zeile VOR dem frisch eingefügten \n bestimmen
    final beforeNewline = newText.substring(0, pos - 1);
    final lineStart = beforeNewline.lastIndexOf('\n') + 1;
    final prevLine = beforeNewline.substring(lineStart);

    final taskMatch =
        RegExp(r'^(\s*)- \[( |x|X)\] (.*)$').firstMatch(prevLine);
    final bulletMatch = RegExp(r'^(\s*)- (.*)$').firstMatch(prevLine);

    String? continuationPrefix;
    bool emptyItem = false;
    if (taskMatch != null) {
      emptyItem = taskMatch.group(3)!.trim().isEmpty;
      continuationPrefix = '${taskMatch.group(1)!}- [ ] ';
    } else if (bulletMatch != null) {
      emptyItem = bulletMatch.group(2)!.trim().isEmpty;
      continuationPrefix = '${bulletMatch.group(1)!}- ';
    }
    if (continuationPrefix == null) return;

    if (emptyItem) {
      // Leeres Listenelement + Enter → Marker UND das neue \n entfernen;
      // Cursor bleibt auf der (jetzt leeren) Zeile.
      final cleaned = newText.replaceRange(lineStart, pos, '');
      _lastText = cleaned;
      widget.controller.value = TextEditingValue(
        text: cleaned,
        selection: TextSelection.collapsed(offset: lineStart),
      );
    } else {
      final continued = newText.replaceRange(pos, pos, continuationPrefix);
      _lastText = continued;
      widget.controller.value = TextEditingValue(
        text: continued,
        selection:
            TextSelection.collapsed(offset: pos + continuationPrefix.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final muted = CupertinoColors.secondaryLabel.resolveFrom(context);
    final empty = widget.controller.text.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 32),
          child: Row(
            children: [
              Expanded(
                child: Text(widget.title.toUpperCase(),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: muted)),
              ),
              if (widget.saving)
                Text(l10n.savingLabel,
                    style: TextStyle(fontSize: 13, color: muted)),
              if (_editing)
                CupertinoButton(
                  padding: const EdgeInsets.only(left: 16),
                  minimumSize: const Size(44, 32),
                  onPressed: widget.focusNode.unfocus,
                  child: Text(l10n.editDone,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        if (_editing)
          OverlayPortal(
            controller: _bar,
            overlayLocation: OverlayChildLocation.rootOverlay,
            overlayChildBuilder: _buildFormatBar,
            child: CupertinoTextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              placeholder: widget.placeholder,
              minLines: 4,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: null,
              padding: EdgeInsets.zero,
              // Platz für die Formatleiste über der Tastatur
              scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
              onChanged: _handleTextChanged,
            ),
          )
        else
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _enterEdit,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: empty
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text(widget.placeholder,
                          style: TextStyle(color: muted)))
                  : _Preview(
                      text: widget.controller.text,
                      onToggleTask: _toggleTaskAt,
                    ),
            ),
          ),
      ],
    );
  }

  Widget _buildFormatBar(BuildContext context) {
    final l10n = L10n.of(context);
    Widget button(IconData icon, String label, _MdAction action) => Expanded(
          child: CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 48),
            onPressed: () => _applyAction(action),
            child: Icon(icon, size: 21, semanticLabel: label),
          ),
        );
    // Die Seite selbst kennt die Tastaturhöhe nicht mehr (das Scaffold
    // verbraucht sie) — deshalb direkt vom Fenster lesen.
    return MediaQuery.fromView(
      view: View.of(context),
      child: Builder(builder: (context) {
        final mq = MediaQuery.of(context);
        final keyboard = mq.viewInsets.bottom;
        return Positioned(
          left: 0,
          right: 0,
          bottom: keyboard,
          child: TextFieldTapRegion(
            child: Container(
              padding: EdgeInsets.only(
                  left: 8,
                  right: 8,
                  bottom: keyboard > 0 ? 0 : mq.padding.bottom),
              decoration: BoxDecoration(
                color: CupertinoColors.secondarySystemBackground
                    .resolveFrom(context),
                border: Border(
                    top: BorderSide(
                        color: CupertinoColors.separator.resolveFrom(context),
                        width: 0.5)),
              ),
              child: Row(
                children: [
                  button(CupertinoIcons.checkmark_square, l10n.fmtTask,
                      _MdAction.task),
                  button(CupertinoIcons.list_bullet, l10n.fmtBullets,
                      _MdAction.ul),
                  button(CupertinoIcons.bold, l10n.fmtBold, _MdAction.bold),
                  button(
                      CupertinoIcons.italic, l10n.fmtItalic, _MdAction.italic),
                  button(CupertinoIcons.link, l10n.fmtLink, _MdAction.link),
                  Expanded(
                    child: Semantics(
                      label: l10n.fmtMore,
                      excludeSemantics: true,
                      button: true,
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 48),
                        onPressed: _showMoreFormats,
                        child: const Text('Aa'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Future<void> _showMoreFormats() async {
    final l10n = L10n.of(context);
    _menuOpen = true;
    final selection = widget.controller.selection;
    final choice = await showCupertinoModalPopup<Object>(
      context: context,
      builder: (ctx) {
        Widget item(String label, Object value) => CupertinoActionSheetAction(
              onPressed: () => Navigator.of(ctx).pop(value),
              child: Text(label),
            );
        return CupertinoActionSheet(
          actions: [
            item(l10n.fmtNumbers, _MdAction.ol),
            item(l10n.fmtQuote, _MdAction.quote),
            item(l10n.fmtStrike, _MdAction.strike),
            item(l10n.fmtCode, _MdAction.code),
            item(l10n.fmtDetails, _MdAction.details),
            item(l10n.markdownHelp, 'help'),
          ],
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
        );
      },
    );
    if (choice == 'help' && mounted) await _showHelp();
    _menuOpen = false;
    if (!mounted) return;
    widget.controller.selection = selection;
    widget.focusNode.requestFocus();
    if (choice is _MdAction) _applyAction(choice);
  }

  Future<void> _showHelp() {
    return showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(L10n.of(context).markdownHelp),
        message: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L10n.of(context).helpHeading),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpBoldItalic),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpStrike),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpCode),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpList),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpTasks),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpLink),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpLinebreak),
            const SizedBox(height: 4),
            Text(L10n.of(context).helpDetails),
          ],
        ),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          isDefaultAction: true,
          child: Text(L10n.of(context).close),
        ),
      ),
    );
  }

  /// Zeilenformate ohne Markierung wirken auf die aktuelle Zeile: Marker
  /// davor setzen, vorhandenen gleichen Marker entfernen, anderen ersetzen.
  /// Liefert false, wenn die Zeile leer ist (dann Platzhalter einfügen).
  bool _toggleLinePrefix(String prefix) {
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    if (!sel.isValid || !sel.isCollapsed) return false;
    final start = sel.start == 0 ? 0 : text.lastIndexOf('\n', sel.start - 1) + 1;
    final nl = text.indexOf('\n', sel.start);
    final line = text.substring(start, nl < 0 ? text.length : nl);
    if (line.trim().isEmpty) return false;
    final m = RegExp(r'^(\s*)([-*+] \[[ xX]\] |[-*+] |\d+\. |> )?')
        .firstMatch(line)!;
    final old = m.group(2) ?? '';
    final same = prefix == '- [ ] '
        ? old.contains('[')
        : prefix == '1. '
            ? RegExp(r'^\d').hasMatch(old)
            : old == prefix;
    final from = start + m.group(1)!.length;
    final replacement = same ? '' : prefix;
    final newText = text.replaceRange(from, from + old.length, replacement);
    final offset = (sel.start + replacement.length - old.length)
        .clamp(from, newText.length)
        .toInt();
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: offset),
    );
    _lastText = newText;
    return true;
  }

  void _applyAction(_MdAction a) {
    const linePrefixes = {
      _MdAction.ul: '- ',
      _MdAction.ol: '1. ',
      _MdAction.task: '- [ ] ',
      _MdAction.quote: '> ',
    };
    final linePrefix = linePrefixes[a];
    if (linePrefix != null && _toggleLinePrefix(linePrefix)) return;
    final text = widget.controller.text;
    final sel = widget.controller.selection;
    final hasSel = sel.isValid && sel.start >= 0 && sel.end >= sel.start;
    final before = hasSel ? text.substring(0, sel.start) : text;
    final selected = hasSel ? text.substring(sel.start, sel.end) : '';
    final after = hasSel ? text.substring(sel.end) : '';

    String replace;
    int cursorOffset = 0;
    // Wenn ein Placeholder-Text eingefügt wurde, geben wir hier den
    // [start, end]-Range INNERHALB von `replace` zurück, sodass er
    // automatisch markiert wird und der User einfach drüber-tippt
    // (statt erst selektieren oder löschen zu müssen).
    int? placeholderStart;
    int? placeholderEnd;

    switch (a) {
      case _MdAction.bold:
        final ph = L10n.of(context).mdBold;
        replace = '**${selected.isEmpty ? ph : selected}**';
        if (selected.isEmpty) {
          placeholderStart = 2;
          placeholderEnd = 2 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.italic:
        final ph = L10n.of(context).mdItalic;
        replace = '*${selected.isEmpty ? ph : selected}*';
        if (selected.isEmpty) {
          placeholderStart = 1;
          placeholderEnd = 1 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.strike:
        final ph = L10n.of(context).mdStrike;
        replace = '~~${selected.isEmpty ? ph : selected}~~';
        if (selected.isEmpty) {
          placeholderStart = 2;
          placeholderEnd = 2 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.code:
        final ph = L10n.of(context).mdCode;
        replace = '`${selected.isEmpty ? ph : selected}`';
        if (selected.isEmpty) {
          placeholderStart = 1;
          placeholderEnd = 1 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.link:
        final label = selected.isEmpty ? L10n.of(context).mdLinkText : selected;
        replace = '[$label](https://)';
        // Cursor zwischen den runden Klammern parken, damit der User
        // direkt die URL eintippen kann.
        cursorOffset = replace.length - 1;
        break;
      case _MdAction.ul:
        final ph = L10n.of(context).mdListItem;
        replace = selected.isEmpty
            ? '- $ph'
            : selected
                .split('\n')
                .map((l) => l.isEmpty ? '- ' : '- $l')
                .join('\n');
        if (selected.isEmpty) {
          placeholderStart = 2; // nach "- "
          placeholderEnd = 2 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.ol:
        int i = 1;
        final ph = L10n.of(context).mdListItem;
        replace = selected.isEmpty
            ? '1. $ph'
            : selected
                .split('\n')
                .map((l) => l.isEmpty ? '${i++}. ' : '${i++}. $l')
                .join('\n');
        if (selected.isEmpty) {
          placeholderStart = 3; // nach "1. "
          placeholderEnd = 3 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.task:
        final ph = L10n.of(context).mdTask;
        replace = selected.isEmpty
            ? '- [ ] $ph'
            : selected
                .split('\n')
                .map((l) => l.isEmpty ? '- [ ] ' : '- [ ] $l')
                .join('\n');
        if (selected.isEmpty) {
          placeholderStart = 6; // nach "- [ ] "
          placeholderEnd = 6 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.quote:
        final ph = L10n.of(context).mdQuote;
        replace = selected.isEmpty
            ? '> $ph'
            : selected
                .split('\n')
                .map((l) => l.isEmpty ? '> ' : '> $l')
                .join('\n');
        if (selected.isEmpty) {
          placeholderStart = 2; // nach "> "
          placeholderEnd = 2 + ph.length;
        }
        cursorOffset = replace.length;
        break;
      case _MdAction.details:
        // Aufklappbereich (<details>/<summary>) — wird von Nextcloud Deck
        // unterstützt und in unserer Vorschau als aufklappbares Panel
        // gerendert. Selektierter Text wird zum Titel.
        final phTitle = L10n.of(context).mdDetailsSummary;
        final phContent = L10n.of(context).mdDetailsContent;
        final title = selected.isEmpty ? phTitle : selected;
        // Block auf eigener Zeile beginnen lassen
        final prefix =
            (before.isNotEmpty && !before.endsWith('\n')) ? '\n' : '';
        replace =
            '$prefix<details><summary>$title</summary>\n\n$phContent\n\n</details>\n';
        if (selected.isEmpty) {
          placeholderStart = prefix.length + '<details><summary>'.length;
          placeholderEnd = placeholderStart + phTitle.length;
        } else {
          // Titel stand schon fest → direkt den Inhalts-Platzhalter markieren
          placeholderStart =
              '$prefix<details><summary>$title</summary>\n\n'.length;
          placeholderEnd = placeholderStart + phContent.length;
        }
        cursorOffset = replace.length;
        break;
    }
    final newText = hasSel ? before + replace + after : before + replace;
    final base = before.length;
    final TextSelection newSelection;
    if (placeholderStart != null && placeholderEnd != null) {
      // Placeholder-Bereich markieren — beim Tippen wird er ersetzt.
      newSelection = TextSelection(
        baseOffset: base + placeholderStart,
        extentOffset: base + placeholderEnd,
      );
    } else {
      newSelection = TextSelection.collapsed(offset: base + cursorOffset);
    }
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: newSelection,
    );
    _lastText = newText;
  }

  void _toggleTaskAt(int lineIndex) {
    final lines = widget.controller.text.replaceAll('\r', '').split('\n');
    if (lineIndex < 0 || lineIndex >= lines.length) return;
    final line = lines[lineIndex];
    final re = RegExp(r'^(\s*)[-*+] \[( |x|X)\] (.*)$');
    final m = re.firstMatch(line);
    if (m == null) return;
    final indent = m.group(1) ?? '';
    final checked = (m.group(2) ?? ' ').trim().toLowerCase() == 'x';
    final rest = m.group(3) ?? '';
    final toggled = '$indent- [${checked ? ' ' : 'x'}] $rest';
    lines[lineIndex] = toggled;
    final newText = lines.join('\n');
    widget.controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newText.length),
    );
    if (mounted) setState(() {});
  }
}

class _Preview extends StatelessWidget {
  final String text;
  final ValueChanged<int> onToggleTask;
  const _Preview({required this.text, required this.onToggleTask});

  static final _taskRe = RegExp(r'^(\s*)[-*+] \[( |x|X)\] (.*)$');
  // Platzhalterzeile für eine Aufgabe (Steuerzeichen kommt in Texten nicht
  // vor). So bleibt die Aufgabe an ihrer Stelle, auch in Aufklappbereichen.
  static final _taskMarkRe = RegExp(r'^\s*\u0001(\d+)\s*$');

  @override
  Widget build(BuildContext context) {
    final lines = text.replaceAll('\r', '').split('\n');
    var total = 0;
    var done = 0;
    var inCode = false;
    final marked = <String>[];
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].trimLeft().startsWith('```')) inCode = !inCode;
      final m = inCode ? null : _taskRe.firstMatch(lines[i]);
      if (m == null) {
        marked.add(lines[i]);
        continue;
      }
      total++;
      if (m.group(2) != ' ') done++;
      marked.add('\u0001$i');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._buildSegments(context, _withSoftBreaks(marked.join('\n')), lines),
        if (total > 0)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(L10n.of(context).tasksProgress(done, total),
                style: TextStyle(
                    fontSize: 13,
                    color:
                        CupertinoColors.secondaryLabel.resolveFrom(context))),
          ),
      ],
    );
  }

  /// Rendert Markdown und setzt an den Platzhaltern die Aufgabenzeilen ein.
  List<Widget> _mdBlocks(
      BuildContext context, String data, List<String> lines) {
    final out = <Widget>[];
    final buffer = <String>[];
    void flush() {
      final body = buffer.join('\n').trim();
      buffer.clear();
      if (body.isEmpty) return;
      if (out.isNotEmpty) out.add(const SizedBox(height: 8));
      out.add(_mdBody(context, body));
      out.add(const SizedBox(height: 8));
    }

    for (final line in data.split('\n')) {
      final m = _taskMarkRe.firstMatch(line);
      if (m == null) {
        buffer.add(line);
        continue;
      }
      flush();
      final index = int.parse(m.group(1)!);
      final task = _taskRe.firstMatch(lines[index])!;
      out.add(_TaskRow(
        indent: task.group(1)!.replaceAll('\t', '  ').length,
        checked: task.group(2) != ' ',
        label: task.group(3)!,
        onTap: () => onToggleTask(index),
      ));
    }
    flush();
    if (out.isNotEmpty && out.last is SizedBox) out.removeLast();
    return out;
  }

  // Nextcloud Deck unterstützt <details>/<summary> in Beschreibungen.
  // flutter_markdown rendert kein HTML — ohne Sonderbehandlung stünden die
  // Tags als Rohtext in der Vorschau. Wir zerlegen den Text deshalb in
  // normale Markdown-Segmente und Details-Blöcke, die als aufklappbare
  // Panels gerendert werden (Standard: zugeklappt, außer <details open> —
  // wie im Web). Verschachtelte Blöcke werden rekursiv gerendert; bei
  // kaputtem Markup (fehlendes </details>) greift der Fallback: Tags
  // ausblenden, Summary fett, Inhalt normal sichtbar.
  // Bekannte Einschränkung: <details> innerhalb von ```-Codeblöcken wird
  // ebenfalls erkannt — in Kartenbeschreibungen praktisch nicht relevant.
  static final _detailsOpenRe =
      RegExp(r'<details\b([^>]*)>', caseSensitive: false);
  static final _detailsCloseRe = RegExp(r'</details\s*>', caseSensitive: false);
  static final _summaryRe = RegExp(r'<summary\b[^>]*>(.*?)</summary\s*>',
      caseSensitive: false, dotAll: true);

  List<Widget> _buildSegments(
      BuildContext context, String data, List<String> lines) {
    final widgets = <Widget>[];
    int pos = 0;
    while (pos < data.length) {
      final m = _detailsOpenRe.firstMatch(data.substring(pos));
      if (m == null) {
        final tail = data.substring(pos).trim();
        if (tail.isNotEmpty) widgets.addAll(_mdBlocks(context, tail, lines));
        break;
      }
      final head = data.substring(pos, pos + m.start).trim();
      if (head.isNotEmpty) widgets.addAll(_mdBlocks(context, head, lines));
      final initiallyOpen = (m.group(1) ?? '').toLowerCase().contains('open');
      // Zugehöriges </details> suchen — verschachtelte Blöcke mitzählen.
      int depth = 1;
      int cursor = pos + m.end;
      int contentEnd = -1;
      int afterClose = -1;
      while (cursor < data.length) {
        final rest = data.substring(cursor);
        final o = _detailsOpenRe.firstMatch(rest);
        final c = _detailsCloseRe.firstMatch(rest);
        if (c == null) break;
        if (o != null && o.start < c.start) {
          depth++;
          cursor += o.end;
        } else {
          depth--;
          if (depth == 0) {
            contentEnd = cursor + c.start;
            afterClose = cursor + c.end;
            break;
          }
          cursor += c.end;
        }
      }
      if (contentEnd < 0) {
        // Fallback bei kaputtem Markup
        var rest = data.substring(pos + m.end);
        String summary = '';
        final sm = _summaryRe.firstMatch(rest);
        if (sm != null) {
          summary = _stripTags(sm.group(1)!);
          rest = rest.replaceRange(sm.start, sm.end, '');
        }
        final fallback =
            (summary.isEmpty ? '' : '**$summary**\n\n') + rest.trim();
        if (fallback.trim().isNotEmpty) {
          widgets.addAll(_mdBlocks(context, fallback, lines));
        }
        break;
      }
      var inner = data.substring(pos + m.end, contentEnd);
      String summary = '';
      final sm = _summaryRe.firstMatch(inner);
      if (sm != null) {
        summary = _stripTags(sm.group(1)!);
        inner = inner.replaceRange(sm.start, sm.end, '');
      }
      final innerTrimmed = inner.trim();
      widgets.add(_DetailsBlock(
        summary: summary.isEmpty ? L10n.of(context).detailsLabel : summary,
        initiallyOpen: initiallyOpen,
        contentBuilder: (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _buildSegments(ctx, innerTrimmed, lines),
        ),
      ));
      pos = afterClose;
    }
    return widgets;
  }

  String _stripTags(String s) =>
      s.replaceAll(RegExp(r'<[^>]+>'), '').trim();

  Widget _mdBody(BuildContext context, String data) {
    final theme = CupertinoTheme.of(context);
    return MarkdownBody(
      data: data,
      extensionSet: md.ExtensionSet.gitHubFlavored,
      onTapLink: (text, href, title) => _openMarkdownLink(href),
      styleSheet: MarkdownStyleSheet(
        p: theme.textTheme.textStyle,
        code: theme.textTheme.textStyle.copyWith(
          fontFamily: 'monospace',
          backgroundColor: const Color(0x11000000),
        ),
      ),
    );
  }

  String _withSoftBreaks(String input) {
    final lines = input.split('\n');
    final out = <String>[];
    bool inCode = false;
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trimRight();
      if (trimmed.startsWith('```')) {
        inCode = !inCode;
        out.add(line);
        continue;
      }
      final isPara = line.isNotEmpty &&
          !RegExp(r'^\s*([#>]|[-*+]\s|\d+\.\s)').hasMatch(line);
      final nextExists = i < lines.length - 1 && lines[i + 1].isNotEmpty;
      out.add((!inCode && isPara && nextExists) ? (line + '  ') : line);
    }
    return out.join('\n');
  }
}

class _TaskRow extends StatelessWidget {
  final int indent;
  final bool checked;
  final String label;
  final VoidCallback onTap;
  const _TaskRow({
    required this.indent,
    required this.checked,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final base = CupertinoTheme.of(context).textTheme.textStyle;
    final muted = CupertinoColors.secondaryLabel.resolveFrom(context);
    return Semantics(
      checked: checked,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: EdgeInsets.only(left: indent * 8.0, top: 10, bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                checked
                    ? CupertinoIcons.check_mark_circled_solid
                    : CupertinoIcons.circle,
                size: 22,
                color: checked ? CupertinoTheme.of(context).primaryColor : muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: MarkdownBody(
                  data: label,
                  extensionSet: md.ExtensionSet.gitHubFlavored,
                  onTapLink: (text, href, title) => _openMarkdownLink(href),
                  styleSheet: MarkdownStyleSheet(
                    p: checked
                        ? base.copyWith(
                            color: muted,
                            decoration: TextDecoration.lineThrough)
                        : base,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openMarkdownLink(String? href) async {
  final raw = href?.trim();
  if (raw == null || raw.isEmpty) return;
  final uri = Uri.tryParse(raw);
  if (uri == null) return;
  final scheme = uri.scheme.toLowerCase();
  if (scheme != 'http' && scheme != 'https' && scheme != 'mailto') return;
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
}

enum _MdAction { bold, italic, strike, code, link, ul, ol, task, quote, details }

/// Aufklappbares Panel für <details>/<summary>-Bereiche in der
/// Markdown-Vorschau — Pendant zum nativen HTML-Element der Deck-Web-UI.
/// Zustand (auf/zu) lebt nur in der Ansicht und wird nicht gespeichert,
/// genau wie im Browser.
class _DetailsBlock extends StatefulWidget {
  final String summary;
  final bool initiallyOpen;
  final WidgetBuilder contentBuilder;
  const _DetailsBlock({
    required this.summary,
    required this.initiallyOpen,
    required this.contentBuilder,
  });

  @override
  State<_DetailsBlock> createState() => _DetailsBlockState();
}

class _DetailsBlockState extends State<_DetailsBlock> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final labelColor = CupertinoColors.label.resolveFrom(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: CupertinoColors.systemGrey.withOpacity(0.10),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header toggelt — der GestureDetector gewinnt gegen den
          // "Tap = Bearbeiten"-Detector der umgebenden Vorschau.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              child: Row(
                children: [
                  AnimatedRotation(
                    turns: _open ? 0.25 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Icon(CupertinoIcons.chevron_right,
                        size: 15, color: labelColor.withOpacity(0.7)),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      widget.summary,
                      style: TextStyle(
                          fontWeight: FontWeight.w600, color: labelColor),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _open
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                    child: widget.contentBuilder(context),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

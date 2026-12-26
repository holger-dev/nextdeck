import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/card_item.dart';
import '../theme/app_theme.dart';
import '../theme/design_tokens.dart';
import '../models/label.dart';
import 'dart:math' as Math;
import '../l10n/app_localizations.dart';
import '../widgets/nav_icon_button.dart';
import 'card_detail_page.dart';
import 'board_search_page.dart';
import '../utils/description_preview.dart';
import '../utils/due_format.dart';

/// Alle offenen Karten aller sichtbaren Boards, nach Fälligkeit gruppiert.
///
/// Die Liste entsteht bei jedem Aufbau direkt aus dem aktuellen Stand im
/// Speicher. Damit kann sie nie veralten, und Zwischenspeicher samt
/// Abgleichlogik entfallen.
class UpcomingPage extends StatelessWidget {
  const UpcomingPage({super.key});

  static bool _isDoneColumn(String title) {
    final t = title.toLowerCase();
    return t.contains('done') || t.contains('erledigt');
  }

  static List<_Section> _collect(AppState app, L10n l10n) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final dayAfter = DateTime(now.year, now.month, now.day + 2);
    final weekEnd = DateTime(now.year, now.month, now.day + 8);
    final sections = [
      _Section(l10n.overdueLabel, overdue: true),
      _Section(l10n.today),
      _Section(l10n.tomorrow),
      _Section(l10n.next7Days),
      _Section(l10n.later),
      _Section(l10n.noDueLabel),
    ];
    for (final board in app.boards) {
      if (board.archived || app.isBoardHidden(board.id)) continue;
      for (final column in app.columnsForBoard(board.id)) {
        if (_isDoneColumn(column.title)) continue;
        for (final card in column.cards) {
          if (card.done != null || card.archived) continue;
          if (!app.shouldIncludeAssignedCard(card)) continue;
          final due = card.due;
          final target = due == null
              ? 5
              : due.isBefore(now)
                  ? 0
                  : due.isBefore(tomorrow)
                      ? 1
                      : due.isBefore(dayAfter)
                          ? 2
                          : due.isBefore(weekEnd)
                              ? 3
                              : 4;
          sections[target].hits.add(_DueHit(
              boardId: board.id,
              boardTitle: board.title,
              stackId: column.id,
              stackTitle: column.title,
              card: card));
        }
      }
    }
    for (final s in sections.take(5)) {
      s.hits.sort((a, b) => a.card.due!.compareTo(b.card.due!));
    }
    sections[5].hits.sort((a, b) {
      final byBoard =
          a.boardTitle.toLowerCase().compareTo(b.boardTitle.toLowerCase());
      if (byBoard != 0) return byBoard;
      return a.card.title.toLowerCase().compareTo(b.card.title.toLowerCase());
    });
    return sections.where((s) => s.hits.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final l10n = L10n.of(context);
    final sections = _collect(app, l10n);
    // Flache Liste aus Überschriften und Karten: So baut Flutter nur, was
    // auf dem Bildschirm ist, auch bei Hunderten Karten.
    final rows = <Object>[
      for (final s in sections) ...[s, ...s.hits],
    ];
    final busy = app.upcomingScanActive || app.isSyncing || app.bootSyncing;
    return CupertinoPageScaffold(
      backgroundColor: AppTheme.appBackground(app),
      navigationBar: CupertinoNavigationBar(
        // Anstehend ist boardübergreifend, also startet die Suche hier in
        // allen Boards.
        leading: NavIconButton(
          icon: CupertinoIcons.search,
          label: l10n.search,
          onPressed: () => Navigator.of(context).push(CupertinoPageRoute(
              builder: (_) =>
                  const BoardSearchPage(initialScope: SearchScope.all))),
        ),
        middle: Text(l10n.upcomingTitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy && rows.isNotEmpty) ...[
              const CupertinoActivityIndicator(),
              const SizedBox(width: 10),
            ],
            NavIconButton(
              icon: app.upcomingAssignedOnly
                  ? CupertinoIcons.person_fill
                  : CupertinoIcons.person,
              label: app.upcomingAssignedOnly
                  ? l10n.showAllCards
                  : l10n.showOnlyMyCardsLabel,
              onPressed: () {
                final next = !app.upcomingAssignedOnly;
                app.setUpcomingAssignedOnly(next);
                if (next) app.refreshUpcomingAssigneesIfNeeded();
              },
            ),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverRefreshControl(
              onRefresh: () async {
                if (!busy) await app.refreshUpcomingDelta();
              },
            ),
            if (rows.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: busy
                      ? const CupertinoActivityIndicator()
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(
                              32, 0, 32, DT.tabBarReserve),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(CupertinoIcons.checkmark_circle,
                                  size: 44, color: CupertinoColors.systemGrey),
                              const SizedBox(height: 12),
                              Text(
                                app.boards.isEmpty
                                    ? l10n.noBoardsYet
                                    : l10n.nothingUpcoming,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: CupertinoColors.secondaryLabel
                                        .resolveFrom(context)),
                              ),
                            ],
                          ),
                        ),
                ),
              )
            else
              SliverPadding(
                padding:
                    const EdgeInsets.fromLTRB(12, 0, 12, DT.tabBarReserve),
                sliver: SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    return Center(
                      child: ConstrainedBox(
                        // iPad: Zeilen lesbar halten statt bildschirmbreit
                        constraints: const BoxConstraints(maxWidth: 760),
                        child: row is _Section
                            ? _SectionTitle(section: row)
                            : _tile(context, app, row as _DueHit, i),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, AppState app, _DueHit h, int index) {
    // Jede Liste behält ihre Farbe aus der Board-Ansicht
    final base = app.cardColorsFromLabels && app.smartColors
        ? AppTheme.preferredColumnColor(app, h.stackTitle, 0)
        : AppTheme.neutralCardBase(app);
    final bg = AppTheme.cardBgFromBase(app, h.card.labels, base, index);
    return Padding(
      key: ValueKey('${h.boardId}:${h.card.id}'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: _UpcomingTile(
        title: h.card.title,
        description: h.card.description,
        labels: h.card.labels,
        due: h.card.due,
        meta: '${h.boardTitle} · ${h.stackTitle}',
        background: bg,
        contextColor: AppTheme.textOn(bg),
        onTap: () => Navigator.of(context).push(CupertinoPageRoute(
            builder: (_) => CardDetailPage(
                cardId: h.card.id,
                boardId: h.boardId,
                stackId: h.stackId,
                bgColor: bg))),
      ),
    );
  }
}

class _Section {
  final String title;
  final bool overdue;
  final List<_DueHit> hits = [];
  _Section(this.title, {this.overdue = false});
}

class _SectionTitle extends StatelessWidget {
  final _Section section;
  const _SectionTitle({required this.section});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
      child: Row(
        children: [
          Flexible(
            child: Text(section.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: section.overdue
                        ? CupertinoColors.destructiveRed.resolveFrom(context)
                        : CupertinoColors.label.resolveFrom(context))),
          ),
          const SizedBox(width: 8),
          Text('${section.hits.length}',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color:
                      CupertinoColors.secondaryLabel.resolveFrom(context))),
        ],
      ),
    );
  }
}

class _UpcomingTile extends StatelessWidget {
  final String title;
  final String? description;
  final List<Label> labels;
  final DateTime? due;
  final String meta;
  final Color background;
  final Color contextColor;
  final VoidCallback onTap;
  const _UpcomingTile({
    required this.title,
    required this.description,
    required this.labels,
    required this.due,
    required this.meta,
    required this.background,
    required this.contextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = AppTheme.textOn(background);
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    // NC 2.0: identische Design-Sprache wie die Board-Karten — Licht-
    // Oberkante, weiche Elevation, Due-Badge als getönte Pill.
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(DT.radiusL),
          border: Border(
            top: BorderSide(
                color:
                    CupertinoColors.white.withOpacity(isDark ? 0.10 : 0.55),
                width: 1),
          ),
          boxShadow: DT.shadowM(isDark),
        ),
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    height: 1.25,
                    color: textColor)),
            if (labels.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.start,
                children: labels.map((l) => _LabelChipMini(label: l)).toList(),
              ),
            ],
            if ((description ?? '').isNotEmpty)
              Builder(builder: (context) {
                final app = context.watch<AppState>();
                // <details>-Blöcke aus der Kachel-Vorschau ausklammern —
                // rohes Markup hat auf der Karte nichts verloren.
                final previewDesc =
                    descriptionPreview(markdownPreviewLine(description ?? ''));
                if (app.showDescriptionText && previewDesc != null) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(previewDesc,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: textColor.withOpacity(0.72),
                            fontSize: 13.5,
                            height: 1.35)),
                  );
                }
                return const SizedBox.shrink();
              }),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Builder(builder: (context) {
                // Issue #84: Meta (Board · Stack) auch für Karten OHNE
                // Fälligkeit anzeigen — sonst wüsste man in der neuen
                // „Ohne Fälligkeit"-Sektion nicht, wo die Karte liegt.
                final where = Text(meta,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                        fontSize: 12, color: textColor.withOpacity(0.75)),
                    overflow: TextOverflow.ellipsis);
                final date = due;
                if (date == null) return SizedBox(width: double.infinity, child: where);
                final pill = Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _dueFill(date) ?? textColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(DT.radiusFull),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(CupertinoIcons.time,
                          size: 13, color: _dueText(date, textColor)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          formatDue(date),
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _dueText(date, textColor)),
                        ),
                      ),
                    ],
                  ),
                );
                // Bei sehr großer Schrift untereinander
                if (MediaQuery.textScalerOf(context).scale(10) >= 18) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [pill, const SizedBox(height: 4), where],
                  );
                }
                return Row(
                  children: [
                    pill,
                    const SizedBox(width: 8),
                    Expanded(child: where),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabelChipMini extends StatelessWidget {
  final Label label;
  const _LabelChipMini({required this.label});
  @override
  Widget build(BuildContext context) {
    final bg = _parseDeckColor(label.color) ?? CupertinoColors.systemGrey4;
    final tc = _bestTextColor(bg);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label.title.isEmpty ? 'Label' : label.title,
          style:
              TextStyle(color: tc, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

/// Füllfarbe der Fälligkeits-Pill, null wenn nicht dringend.
Color? _dueFill(DateTime due) {
  final now = DateTime.now();
  if (due.isBefore(now)) return AppTheme.dueOverdue;
  if (due.difference(now).inHours <= 24) return AppTheme.dueSoon;
  return null;
}

Color _dueText(DateTime due, Color cardText) =>
    _dueFill(due) != null ? CupertinoColors.white : cardText.withOpacity(0.9);

Color? _parseDeckColor(String raw) {
  if (raw.isEmpty) return null;
  var s = raw.trim();
  if (s.startsWith('#')) s = s.substring(1);
  if (s.length == 3) {
    s = s.split('').map((c) => '$c$c').join();
  }
  if (s.length == 6) {
    s = 'FF$s';
  }
  if (s.length != 8) return null;
  final val = int.tryParse(s, radix: 16);
  if (val == null) return null;
  return Color(val);
}

Color _bestTextColor(Color bg) {
  final r = bg.red / 255.0;
  final g = bg.green / 255.0;
  final b = bg.blue / 255.0;
  double lum(double c) =>
      c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) as double;
  final L = 0.2126 * lum(r) + 0.7152 * lum(g) + 0.0722 * lum(b);
  return L > 0.179 ? CupertinoColors.black : CupertinoColors.white;
}

class _DueHit {
  final int boardId;
  final String boardTitle;
  final int stackId;
  final String stackTitle;
  final CardItem card;
  _DueHit(
      {required this.boardId,
      required this.boardTitle,
      required this.stackId,
      required this.stackTitle,
      required this.card});
}

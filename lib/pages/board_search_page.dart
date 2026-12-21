import 'package:flutter/cupertino.dart';
import 'dart:async';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/design_tokens.dart';
import '../models/card_item.dart';
import '../theme/app_theme.dart';
import '../l10n/app_localizations.dart';
import 'card_detail_page.dart';
import '../widgets/glass_back_button.dart';

enum SearchScope { current, all }

class BoardSearchPage extends StatefulWidget {
  final SearchScope initialScope;
  const BoardSearchPage({super.key, this.initialScope = SearchScope.current});
  @override
  State<BoardSearchPage> createState() => _BoardSearchPageState();
}

class _BoardSearchPageState extends State<BoardSearchPage> {
  static const _minChars = 2;
  final TextEditingController _query = TextEditingController();
  List<_SearchHit> _hits = const [];
  Timer? _debounce;
  late SearchScope _scope;

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope;
    _query.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 200), _search);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  /// Alle Karten liegen im Speicher: ein Durchlauf, ein Neuaufbau.
  /// Treffer im Titel stehen vor Treffern in der Beschreibung.
  void _search() {
    if (!mounted) return;
    final q = _query.text.trim().toLowerCase();
    if (q.length < _minChars) {
      setState(() => _hits = const []);
      return;
    }
    final app = context.read<AppState>();
    final active = app.activeBoard;
    final boards = _scope == SearchScope.current
        ? [if (active != null) active]
        : app.boards.where((b) => !b.archived);
    final inTitle = <_SearchHit>[];
    final inText = <_SearchHit>[];
    for (final b in boards) {
      for (final c in app.columnsForBoard(b.id)) {
        for (final k in c.cards) {
          final titleHit = k.title.toLowerCase().contains(q);
          if (!titleHit &&
              !(k.description ?? '').toLowerCase().contains(q)) {
            continue;
          }
          (titleHit ? inTitle : inText).add(_SearchHit(
              boardId: b.id,
              boardTitle: b.title,
              stackId: c.id,
              stackTitle: c.title,
              card: k));
        }
      }
    }
    setState(() => _hits = [...inTitle, ...inText]);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final l10n = L10n.of(context);
    final title = _scope == SearchScope.all
        ? l10n.searchAllBoards
        : (app.activeBoard == null ? l10n.search : l10n.searchInBoard(app.activeBoard!.title));
    return CupertinoPageScaffold(
      backgroundColor: AppTheme.appBackground(app),
      navigationBar: CupertinoNavigationBar(
          leading: const GlassBackButton(), middle: Text(title)),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
              child: CupertinoSlidingSegmentedControl<SearchScope>(
                groupValue: _scope,
                children: {
                  SearchScope.current: Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8), child: Text(l10n.searchScopeCurrent)),
                  SearchScope.all: Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8), child: Text(l10n.searchScopeAll)),
                },
                onValueChanged: (v) {
                  if (v == null) return;
                  setState(() { _scope = v; _hits = const []; });
                  _search();
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: CupertinoSearchTextField(
                controller: _query,
                autofocus: true,
                placeholder: l10n.searchPlaceholder,
                style: TextStyle(
                    color: CupertinoColors.label.resolveFrom(context)),
                backgroundColor: CupertinoColors.systemGrey.withOpacity(0.12),
                borderRadius: BorderRadius.circular(DT.radiusFull),
                padding:
                    const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                onSubmitted: (_) => _search(),
              ),
            ),
            if (_hits.isEmpty && _query.text.trim().length >= _minChars)
              Padding(
                padding: const EdgeInsets.only(top: 32),
                child: Text(l10n.noSearchResults,
                    style: TextStyle(
                        color: CupertinoColors.secondaryLabel
                            .resolveFrom(context))),
              ),
            Expanded(
                child: ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: DT.tabBarReserve),
                  itemCount: _hits.length,
                  itemBuilder: (ctx, i) {
                    final h = _hits[i];
                    return CupertinoButton(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                      onPressed: () {
                        Navigator.of(context).push(CupertinoPageRoute(builder: (_) {
                          final app = context.read<AppState>();
                          final cols = app.columnsForBoard(h.boardId);
                          final colIdx = cols.indexWhere((c) => c.id == h.stackId);
                          final bg = AppTheme.cardBg(app, h.card.labels, colIdx < 0 ? 0 : colIdx, 0);
                          return CardDetailPage(cardId: h.card.id, boardId: h.boardId, stackId: h.stackId, bgColor: bg);
                        }));
                      },
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(h.card.title, style: TextStyle(fontWeight: FontWeight.w600, color: CupertinoColors.label.resolveFrom(context))),
                            const SizedBox(height: 4),
                            Text(_scope == SearchScope.all ? '${h.boardTitle} · ${h.stackTitle}' : h.stackTitle, style: TextStyle(fontSize: 13, color: CupertinoColors.secondaryLabel.resolveFrom(context))),
                          ],
                        ),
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
}

class _SearchHit {
  final int boardId;
  final String boardTitle;
  final int stackId;
  final String stackTitle;
  final CardItem card;
  _SearchHit({required this.boardId, required this.boardTitle, required this.stackId, required this.stackTitle, required this.card});
}

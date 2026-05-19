import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';

import '../models/account.dart';
import '../state/app_state.dart';

/// Kleines Avatar-Icon, das oben rechts in der Board-Toolbar sitzt.
/// Tap öffnet ein Sheet mit allen verfügbaren Accounts; der User kann
/// blitzschnell zwischen Instanzen wechseln.
///
/// Sichtbar nur, wenn mindestens ein Account angelegt ist. Ohne Account
/// fällt das Widget unsichtbar aus (returnt `SizedBox.shrink`).
class AccountSwitcherAvatar extends StatelessWidget {
  const AccountSwitcherAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final accounts = app.accounts;
    if (accounts.isEmpty) return const SizedBox.shrink();
    final active = app.activeAccount;
    if (active == null || active.id.isEmpty) return const SizedBox.shrink();

    return CupertinoButton(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
      minSize: 32,
      onPressed: accounts.length <= 1
          ? () => _showSheet(context, app)
          : () => _showSheet(context, app),
      child: _AvatarCircle(account: active, size: 30, showBorder: true),
    );
  }

  Future<void> _showSheet(BuildContext context, AppState app) async {
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetCtx) {
        return CupertinoActionSheet(
          title: const Text('Account wechseln'),
          message: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final a in app.accounts)
                  _AccountSheetTile(
                    account: a,
                    isActive: a.id == app.activeAccountId,
                    onTap: () async {
                      Navigator.of(sheetCtx).pop();
                      if (a.id != app.activeAccountId) {
                        await app.switchAccount(a.id);
                      }
                    },
                  ),
                if (app.accounts.length < 2) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Weitere Accounts kannst du in den Einstellungen → Accounts hinzufügen.',
                    style: TextStyle(
                        color: CupertinoColors.systemGrey, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          cancelButton: CupertinoActionSheetAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(sheetCtx).pop(),
            child: const Text('Schließen'),
          ),
        );
      },
    );
  }
}

class _AccountSheetTile extends StatelessWidget {
  final Account account;
  final bool isActive;
  final VoidCallback onTap;
  const _AccountSheetTile({
    required this.account,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _AvatarCircle(account: account, size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.shortName,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  Text(account.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: CupertinoColors.systemGrey)),
                ],
              ),
            ),
            if (isActive)
              const Icon(CupertinoIcons.checkmark_seal_fill,
                  color: CupertinoColors.activeGreen, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Runder Account-Avatar mit Initialen, in der Account-Farbe.
class _AvatarCircle extends StatelessWidget {
  final Account account;
  final double size;
  final bool showBorder;
  const _AvatarCircle({
    required this.account,
    this.size = 32,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Color(account.color),
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(
                color: CupertinoColors.white.withOpacity(0.6), width: 1.5)
            : null,
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(account),
        style: TextStyle(
          color: CupertinoColors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
        ),
      ),
    );
  }

  static String _initials(Account a) {
    final src = a.shortName.isNotEmpty ? a.shortName : a.username;
    final parts =
        src.split(RegExp(r'[\s._-]+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

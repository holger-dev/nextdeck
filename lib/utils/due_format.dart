import 'package:intl/intl.dart';

DateFormat? _format;
String? _formatLocale;

/// „14. Jan. 12:00" in der Sprache der App. Der Formatierer wird
/// wiederverwendet, weil Kacheln beim Scrollen ständig neu entstehen.
String formatDue(DateTime due) {
  final locale = Intl.getCurrentLocale();
  if (_format == null || _formatLocale != locale) {
    _format = DateFormat.MMMd(locale).add_Hm();
    _formatLocale = locale;
  }
  return _format!.format(due.toLocal());
}

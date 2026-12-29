import '../../core/l10n/text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../core/money.dart';

/// A detail view's title (e.g. a person's name); '' = the page title. Web `usePageTitle`.
final pageTitleProvider = StateProvider<String>((ref) => '');

/// A detail view's back action; null = no back arrow. Web `usePageBack`.
final pageBackProvider = StateProvider<VoidCallback?>((ref) => null);

/// A detail view's own subtitle; '' = the page's note (e.g. the তথ্য detail under রিপোর্ট).
final pageNoteProvider = StateProvider<String>((ref) => '');

/// Sets the header title and back arrow while it is on screen, and clears them when
/// it leaves (web `usePageTitle` + `usePageBack`). The Android back button follows
/// the same handler (AppShell's PopScope).
class PageChrome extends ConsumerStatefulWidget {
  const PageChrome({super.key, this.title = '', this.note = '', this.onBack, required this.child});
  final String title;
  final String note;
  final VoidCallback? onBack;
  final Widget child;

  @override
  ConsumerState<PageChrome> createState() => _PageChromeState();
}

class _PageChromeState extends ConsumerState<PageChrome> {
  /// The chrome that published last. A chrome that leaves clears the header only if it
  /// is still the owner, so a detail replacing another detail keeps its title.
  static _PageChromeState? _active;

  late final StateController<String> _title;
  late final StateController<String> _note;
  late final StateController<VoidCallback?> _back;

  @override
  void initState() {
    super.initState();
    _title = ref.read(pageTitleProvider.notifier);
    _note = ref.read(pageNoteProvider.notifier);
    _back = ref.read(pageBackProvider.notifier);
    _publish();
  }

  @override
  void didUpdateWidget(PageChrome old) {
    super.didUpdateWidget(old);
    if (old.title != widget.title || old.note != widget.note || old.onBack != widget.onBack) _publish();
  }

  void _publish() {
    final title = widget.title;
    final note = widget.note;
    final back = widget.onBack;
    // Providers can't change while the tree builds; publish right after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _active = this;
      _title.state = title;
      _note.state = note;
      _back.state = back;
    });
  }

  @override
  void dispose() {
    final title = _title;
    final note = _note;
    final back = _back;
    final self = this;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_active != self) return;
      _active = null;
      if (title.mounted) title.state = '';
      if (note.mounted) note.state = '';
      if (back.mounted) back.state = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// Copy from src/features/foundations/Shell.tsx.
Map<String, String> get _pageTitle => {
  '/': tr('shell.026'),
  '/entry': tr('shell.013'),
  '/people': tr('shell.012'),
  '/reports': tr('shell.014'),
  '/settings': tr('shell.015'),
  '/employees': tr('shell.027'),
};
Map<String, String> get _pageNote => {
  '/': tr('shell.028'),
  '/entry': tr('shell.029'),
  '/people': tr('shell.030'),
  '/reports': tr('shell.031'),
  '/settings': tr('shell.032'),
  '/employees': tr('shell.033'),
};

String shellTitle(String path, String? role, String detail) {
  if (detail.isNotEmpty) return detail;
  if (role == 'employee' && path == '/reports') return tr('shell.034');
  return _pageTitle[path] ?? tr('shell.005');
}

String shellNote(String path, String? role, String detail, {String note = ''}) {
  if (detail.isNotEmpty) {
    if (note.isNotEmpty) return note;
    // KI-10 fix: only staff detail is "this employee's work"; a khata person keeps the khata note.
    return path == '/employees' ? tr('shell.035') : (_pageNote[path] ?? tr('shell.036'));
  }
  if (role == 'employee' && path == '/') return tr('shell.037');
  if (role == 'employee' && path == '/reports') return tr('shell.038');
  return _pageNote[path] ?? tr('shell.036');
}

/// The header status suffix (Shell.tsx `link`).
String shellLink({required bool online, required bool serverOk, required int pending, required Digits digits}) {
  final phone = tr('shell.039', {'p': formatNumber(pending, digits)});
  if (!online) return pending > 0 ? tr('shell.040', {'phone': phone}) : tr('shell.041');
  if (!serverOk) return pending > 0 ? phone : tr('shell.018');
  return pending > 0 ? phone : '';
}

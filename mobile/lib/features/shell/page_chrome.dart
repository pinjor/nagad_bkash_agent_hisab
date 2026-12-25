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
const _pageTitle = {
  '/': 'আজকের হিসাব',
  '/entry': 'নতুন হিসাব',
  '/people': 'খাতা',
  '/reports': 'রিপোর্ট',
  '/settings': 'সেটিংস',
  '/employees': 'কর্মচারী',
};
const _pageNote = {
  '/': 'আজ কত টাকা আছে',
  '/entry': 'টাকা ঢোকান বা বের করুন',
  '/people': 'কার কাছে কত ধার',
  '/reports': 'দিনের হিসাব দেখুন',
  '/settings': 'দোকান ও পিন',
  '/employees': 'যাঁরা হিসাব লেখেন',
};

String shellTitle(String path, String? role, String detail) {
  if (detail.isNotEmpty) return detail;
  if (role == 'employee' && path == '/reports') return 'আগের হিসাব';
  return _pageTitle[path] ?? 'আমার হিসাব';
}

String shellNote(String path, String? role, String detail, {String note = ''}) {
  if (detail.isNotEmpty) {
    if (note.isNotEmpty) return note;
    // KI-10 fix: only staff detail is "this employee's work"; a khata person keeps the khata note.
    return path == '/employees' ? 'এই কর্মচারীর কাজ' : (_pageNote[path] ?? 'আপনার প্রতিদিনের খাতা');
  }
  if (role == 'employee' && path == '/') return 'নতুন হিসাব লিখুন';
  if (role == 'employee' && path == '/reports') return 'প্রতিটি হিসাব';
  return _pageNote[path] ?? 'আপনার প্রতিদিনের খাতা';
}

/// The header status suffix (Shell.tsx `link`).
String shellLink({required bool online, required bool serverOk, required int pending, required Digits digits}) {
  final phone = 'ফোনে ${formatNumber(pending, digits)}';
  if (!online) return pending > 0 ? 'অফলাইন · $phone' : 'অফলাইন';
  if (!serverOk) return pending > 0 ? phone : 'সার্ভার ধীর';
  return pending > 0 ? phone : '';
}

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../core/money.dart';

/// A detail view's title (e.g. a person's name); '' = the page title. Web `usePageTitle`.
final pageTitleProvider = StateProvider<String>((ref) => '');

/// A detail view's back action; null = no back arrow. Web `usePageBack`.
final pageBackProvider = StateProvider<VoidCallback?>((ref) => null);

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

String shellNote(String path, String? role, String detail) {
  if (detail.isNotEmpty) {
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

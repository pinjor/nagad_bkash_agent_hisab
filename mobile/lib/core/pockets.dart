/// One money pocket. Ported from `seedPockets` in src/features/foundations/db.ts.
class Pocket {
  const Pocket(this.id, this.nameBn, this.color);
  final String id;
  final String nameBn;

  /// The colour key, matching the CSS custom property (e.g. `--bkash`).
  final String color;
}

/// The 7 pockets, in the web's order.
const List<Pocket> seedPockets = [
  Pocket('CASH', 'হাতে নগদ', 'cash'),
  Pocket('BKASH', 'বিকাশ', 'bkash'),
  Pocket('NAGAD', 'নগদ', 'nagad'),
  Pocket('ROCKET', 'রকেট', 'rocket'),
  Pocket('FLEXI', 'ফ্লেক্সিলোড', 'flexi'),
  Pocket('PHARMA', 'ফার্মেসি', 'pharma'),
  Pocket('MOBILE', 'মোবাইল', 'mobile'),
];

/// The pocket with [id], or CASH when unknown (as the web's PocketMark does).
Pocket pocketById(String id) => seedPockets.firstWhere((p) => p.id == id, orElse: () => seedPockets.first);

/// Pockets whose bubble is tinted with their colour (web `.pocket-circle.cash/.flexi/.pharma`).
const tintedPockets = {'CASH', 'FLEXI', 'PHARMA'};

/// System text the clients and the server write into the database (ADR-0026, web src/i18n/stored.ts). It is
/// stored in Bangla and never rewritten; `storedText` shows it in the reader's language.
const stored = {
  'personGone': 'মানুষ মুছে ফেলা হয়েছে',
  'loanGone': 'ধার বাতিল হয়েছে',
  'undone': 'ফিরিয়ে নিন',
  'shopDefault': 'আমার দোকান',
  'ownerDefault': 'মালিক',
};

/// The default shop name a new phone or shop starts with.
final String storedShopDefault = stored['shopDefault']!;

/// The reason written on an entry that is undone right after saving.
final String storedUndone = stored['undone']!;

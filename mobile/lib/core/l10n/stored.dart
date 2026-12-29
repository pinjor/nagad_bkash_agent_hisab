/// System text the clients and the server write into the database (ADR-0026, web src/i18n/stored.ts). It is
/// stored in Bangla and never rewritten; `storedText` shows it in the reader's language.
const stored = {
  'personGone': 'মানুষ মুছে ফেলা হয়েছে',
  'loanGone': 'ধার বাতিল হয়েছে',
  'undone': storedUndone,
  'shopDefault': storedShopDefault,
  'ownerDefault': 'মালিক',
};

/// The default shop name a new phone or shop starts with.
const storedShopDefault = 'আমার দোকান';

/// The reason written on an entry that is undone right after saving.
const storedUndone = 'ফিরিয়ে নিন';

/// The word `/api/reset` expects as its confirm (ADR-0024). It is an API value, typed as is in every language.
const resetWord = 'রিসেট';

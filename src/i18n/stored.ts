// System text the clients and the server write into the database (ADR-0026). It is stored in Bangla and never
// rewritten; storedText() shows it in the reader's language. The server keeps its own copies in src/server.
export const STORED = {
  personGone: 'মানুষ মুছে ফেলা হয়েছে',
  loanGone: 'ধার বাতিল হয়েছে',
  undone: 'ফিরিয়ে নিন',
  shopDefault: 'আমার দোকান',
  ownerDefault: 'মালিক',
} as const;

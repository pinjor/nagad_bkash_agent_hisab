export const POCKETS = ["CASH", "BKASH", "NAGAD", "ROCKET", "FLEXI", "PHARMA", "MOBILE"] as const;
export type Role = "admin" | "employee";

export interface SyncTxn {
  id: string;
  txn_type: string;
  amount_paisa: number;
  date: string;
  status: "active" | "void";
  created_at: number;
  void_reason?: string;
  phone?: string;
  party?: string;
  /** The loan this LEND/BORROW belongs to (ADR-0017); older clients leave it out and the server matches it. */
  loan_id?: string;
  /** The repayment this REPAY_IN/REPAY_OUT belongs to (ADR-0017). */
  loan_event_id?: string;
}
export interface SyncLeg { id: string; txn_id: string; pocket_id: string; amount_paisa: number }
export interface SyncPerson { id: string; name: string; phone?: string; created_at: number }
export interface SyncLoan {
  id: string;
  person_id: string;
  direction: "lend" | "borrow";
  principal_paisa: number;
  pocket_id: string;
  opened_at: number;
  due_at?: number | null;
}
export interface SyncEvent {
  id: string;
  loan_id: string;
  type: "open" | "repayment";
  amount_paisa: number;
  at: number;
  note?: string;
}
/** A তথ্য record (BR-36): customer details that ride on one entry. */
export interface SyncInfo { txn_id: string; phone: string; name: string; address?: string; remarks?: string; created_at: number }
export interface SyncBody {
  device_id: string;
  transactions: SyncTxn[];
  legs: SyncLeg[];
  people: SyncPerson[];
  loans: SyncLoan[];
  loan_events: SyncEvent[];
  txn_info?: SyncInfo[];
  /** The shop's reset count the phone last saw (ADR-0024). Absent from older builds. */
  data_epoch?: number;
}

/** Rows written before the shop's test reset, from a build that does not send data_epoch (ADR-0024): drop them with
 * reason data_reset so the phone purges them. An entry takes its legs and info with it; a loan its open events. */
export function dropStale(body: SyncBody, resetAt: number) {
  const rejected: { id: string; reason: string }[] = [];
  const old = (at: unknown) => { const n = Number(at); return Number.isFinite(n) && n < resetAt; };
  const keep = <T,>(rows: T[] | undefined, stale: (row: T) => boolean, id: (row: T) => string) =>
    (rows ?? []).filter((row) => { if (!stale(row)) return true; rejected.push({ id: id(row) ?? "?", reason: "data_reset" }); return false; });
  const gone = new Set((body.transactions ?? []).filter((t) => old(t?.created_at)).map((t) => t.id));
  const goneLoans = new Set((body.loans ?? []).filter((l) => old(l?.opened_at)).map((l) => l.id));
  return {
    rejected,
    body: {
      ...body,
      transactions: keep(body.transactions, (t) => gone.has(t?.id), (t) => t?.id),
      legs: keep(body.legs, (l) => gone.has(l?.txn_id), (l) => l?.id),
      txn_info: keep(body.txn_info, (i) => gone.has(i?.txn_id) || old(i?.created_at), (i) => i?.txn_id),
      people: keep(body.people, (p) => old(p?.created_at), (p) => p?.id),
      loans: keep(body.loans, (l) => goneLoans.has(l?.id), (l) => l?.id),
      loan_events: keep(body.loan_events, (e) => goneLoans.has(e?.loan_id) || old(e?.at), (e) => e?.id),
    },
  };
}

const LINK = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const ADD_TYPES = new Set(["CASH_IN", "CASH_OUT", "FLEXI", "LEND", "BORROW", "OPENING", "REPAY_IN", "REPAY_OUT"]);
const ADMIN_TYPES = new Set(["OPENING", "REPAY_IN", "REPAY_OUT"]);
/** The entry types নতুন হিসাব writes; only these carry a তথ্য record (BR-36). */
export const INFO_TYPES = new Set(["CASH_IN", "CASH_OUT", "FLEXI"]);

/** BR-30 after Bangla digits are converted and non-digits removed; '' when invalid. */
export function validPhone(value: unknown) {
  const digits = String(value ?? "").replace(/[০-৯]/g, (d) => String("০১২৩৪৫৬৭৮৯".indexOf(d))).replace(/\D/g, "");
  return /^01\d{9}$/.test(digits) ? digits : "";
}

function validPaisa(value: number, signed = false) {
  if (!Number.isInteger(value)) return false;
  const amount = Math.abs(value);
  if (!signed && value < 0) return false;
  return amount <= 100_000_000_000;
}

export function reviewSync(role: Role, body: SyncBody) {
  const rejected: { id: string; reason: string }[] = [];
  const reject = (id: string, reason: string) => rejected.push({ id, reason });
  const transactions: SyncTxn[] = [];
  const voids: SyncTxn[] = [];
  for (const txn of body.transactions ?? []) {
    if (!txn?.id || !ADD_TYPES.has(txn.txn_type) || !validPaisa(txn.amount_paisa) || !/^\d{4}-\d{2}-\d{2}$/.test(txn.date ?? "")) {
      reject(txn?.id ?? "?", "bad_txn");
      continue;
    }
    if (txn.status === "void") {
      if (role !== "admin") reject(txn.id, "admin_only");
      else voids.push(txn);
      continue;
    }
    if (ADMIN_TYPES.has(txn.txn_type) && role !== "admin") {
      reject(txn.id, "admin_only");
      continue;
    }
    if (txn.status !== "active") {
      reject(txn.id, "bad_status");
      continue;
    }
    const link = (value: unknown) => (typeof value === "string" && LINK.test(value) ? value : undefined);
    transactions.push({ ...txn, phone: String(txn.phone ?? "").replace(/[^\d০-৯]/g, "").slice(0, 15), party: String(txn.party ?? "").trim().slice(0, 80), loan_id: link(txn.loan_id), loan_event_id: link(txn.loan_event_id) });
  }
  const txnIds = new Set(transactions.map((txn) => txn.id));
  const legs = (body.legs ?? []).filter((leg) => {
    if (!leg?.id || !txnIds.has(leg.txn_id) || !POCKETS.includes(leg.pocket_id as (typeof POCKETS)[number]) || !validPaisa(leg.amount_paisa, true)) {
      reject(leg?.id ?? "?", "bad_leg");
      return false;
    }
    return true;
  });
  const people = (body.people ?? []).filter((person) => {
    if (!person?.id || !String(person.name ?? "").trim()) {
      reject(person?.id ?? "?", "bad_person");
      return false;
    }
    return true;
  });
  const loans = (body.loans ?? []).filter((loan) => {
    if (!loan?.id || (loan.direction !== "lend" && loan.direction !== "borrow") || !validPaisa(loan.principal_paisa) || !POCKETS.includes(loan.pocket_id as (typeof POCKETS)[number])) {
      reject(loan?.id ?? "?", "bad_loan");
      return false;
    }
    return true;
  });
  const loanIds = new Set(loans.map((loan) => loan.id));
  const loan_events = (body.loan_events ?? []).filter((event) => {
    if (!event?.id || (event.type !== "open" && event.type !== "repayment") || !validPaisa(event.amount_paisa)) {
      reject(event?.id ?? "?", "bad_event");
      return false;
    }
    if (event.type === "repayment" && role !== "admin") {
      reject(event.id, "admin_only");
      return false;
    }
    if (event.type === "open" && !loanIds.has(event.loan_id)) {
      reject(event.id, "missing_loan");
      return false;
    }
    return true;
  });
  const infoTxns = new Set(transactions.filter((txn) => INFO_TYPES.has(txn.txn_type)).map((txn) => txn.id));
  const txn_info: SyncInfo[] = [];
  for (const info of body.txn_info ?? []) {
    const phone = validPhone(info?.phone);
    const name = String(info?.name ?? "").trim().slice(0, 80);
    if (!info?.txn_id || !infoTxns.has(info.txn_id) || !phone || !name) {
      reject(info?.txn_id ?? "?", "bad_info");
      continue;
    }
    txn_info.push({
      txn_id: info.txn_id,
      phone,
      name,
      address: String(info.address ?? "").trim().slice(0, 200),
      remarks: String(info.remarks ?? "").trim().slice(0, 300),
      created_at: Number(info.created_at) || 0,
    });
  }
  return {
    accept: {
      device_id: String(body.device_id ?? "local").slice(0, 64),
      transactions,
      legs,
      people,
      loans,
      loan_events,
      txn_info,
    },
    voids,
    rejected,
  };
}

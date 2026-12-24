// Runs the web's own functions against docs/reference/fixtures/parity-cases.json.
// The fixture describes what the live web does today; HISAB360 (mobile/) runs the same file.
// If a case fails here, the fixture is wrong — never change web code to satisfy it.
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterAll, beforeAll, describe, expect, it, vi } from "vitest";
import type { LedgerCache, LoanEventRow, LoanRow } from "@/features/foundations/db";
import { mergeLedger } from "@/features/foundations/ledger-view";
import { inDhakaWindow, matchesQuery, phoneOk, taka, toPaisa, type Digits } from "@/features/foundations/money";
import { dharPaisa } from "@/features/reports/Reports";
import { reviewSync, type Role, type SyncBody } from "@/server/policy";

interface LocalCase {
  pockets: string[];
  transactions: { id: string; status: "active" | "void"; txn_type: string; amount_paisa: number; date: string }[];
  legs: { txn_id: string; pocket_id: string; amount_paisa: number }[];
  loans: LoanRow[];
  events: LoanEventRow[];
}
interface Fixture {
  now: string;
  toPaisa: { in: string; out?: number; error?: boolean }[];
  taka: { paisa: number; digits: Digits; out: string }[];
  phoneOk: { in: string; out: boolean }[];
  matchesQuery: { query: string; parts: (string | number | null)[]; out: boolean }[];
  inDhakaWindow: { at: string; range: string; out: boolean }[];
  dharPaisa: { items: { txn_type: string; amount_paisa: number }[]; out: ReturnType<typeof dharPaisa> }[];
  mergeLedger: { name: string; base: LedgerCache | null; local: LocalCase; out: ReturnType<typeof mergeLedger> }[];
  reviewSync: { name: string; role: Role; body: SyncBody; acceptedTxnIds: string[]; voidIds: string[]; rejected: { id: string; reason: string }[] }[];
}

const fixture = JSON.parse(readFileSync(resolve(__dirname, "../../docs/reference/fixtures/parity-cases.json"), "utf8")) as Fixture;

beforeAll(() => { vi.useFakeTimers({ toFake: ["Date"] }); vi.setSystemTime(new Date(fixture.now)); });
afterAll(() => { vi.useRealTimers(); });

describe("parity fixture: money", () => {
  it.each(fixture.toPaisa)("toPaisa($in)", (row) => {
    if (row.error) expect(() => toPaisa(row.in)).toThrow();
    else expect(toPaisa(row.in)).toBe(row.out);
  });
  it.each(fixture.taka)("taka($paisa, $digits)", (row) => { expect(taka(row.paisa, row.digits)).toBe(row.out); });
  it.each(fixture.phoneOk)("phoneOk($in)", (row) => { expect(phoneOk(row.in)).toBe(row.out); });
  it.each(fixture.matchesQuery)("matchesQuery($query)", (row) => { expect(matchesQuery(row.query, row.parts)).toBe(row.out); });
  it.each(fixture.inDhakaWindow)("inDhakaWindow($at, $range)", (row) => { expect(inDhakaWindow(row.at, row.range)).toBe(row.out); });
});

describe("parity fixture: reports", () => {
  it.each(fixture.dharPaisa)("dharPaisa #%#", (row) => { expect(dharPaisa(row.items)).toEqual(row.out); });
});

describe("parity fixture: ledger merge", () => {
  it.each(fixture.mergeLedger)("$name", (row) => {
    const view = mergeLedger(row.base ?? undefined, { ...row.local, pockets: row.local.pockets.map((id) => ({ id })) });
    expect(view).toEqual(row.out);
  });
});

describe("parity fixture: sync policy", () => {
  it.each(fixture.reviewSync)("$name", (row) => {
    const result = reviewSync(row.role, row.body);
    expect(result.accept.transactions.map((txn) => txn.id)).toEqual(row.acceptedTxnIds);
    expect(result.voids.map((txn) => txn.id)).toEqual(row.voidIds);
    expect(result.rejected).toEqual(row.rejected);
  });
});

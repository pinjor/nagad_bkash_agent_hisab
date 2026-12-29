import { appVersion } from "./app-version";
import { customerByPhone, listInfo } from "./info";
import { deletePhoto, getPhoto, PHOTO_MAX_BYTES, putPhoto } from "./photos";
import { clearSessionCookie, sessionCookie, userFromRequest } from "./auth";
import { setEmployeeActive, setEmployeeName, setEmployeeRole } from "./staff";
import { editEntry, entryHistory, voidAny } from "./edits";
import { deletePerson, editLoan, editPerson, voidLoan, voidRepayment } from "./khata-edits";
import { editInfo, editOpening, openingOf } from "./info-opening-edits";
import { exportFile, exportRange } from "./export";
import { resetShop } from "./reset";
import { applySync } from "./sync-apply";
import { addEmployee, balances, changeOwnPin, checkOwnPin, dayHistory, listEmployees, loans, login, ownProfile, people, recentEntries, registerShop, renameShop, repayLoan, report, setEmployeePhone, setEmployeePin, setOwnLang, setOwnName, setOwnPhone, shopReady, today } from "./ledger";

function json(data: unknown, status = 200, headers?: HeadersInit) {
  const head = new Headers(headers);
  head.set("content-type", "application/json; charset=utf-8");
  return new Response(JSON.stringify(data), { status, headers: head });
}

/** Owner edit and বাতিল refusals (ADR-0017). */
const CONFLICTS = new Set(["already_void", "over_balance", "below_repaid", "unlinked", "not_editable", "data_reset"]);

function fail(error: unknown) {
  const message = error instanceof Error ? error.message : "server";
  const status = message === "forbidden" || message === "reset_off" ? 403 : message === "bad_login" ? 401 : message === "shop_exists" || message === "name_taken" || message === "phone_taken" || CONFLICTS.has(message) ? 409 : message.startsWith("bad_") ? 400 : 500;
  if (status === 500) console.error(error);
  return json({ error: status === 500 ? "server" : message }, status);
}

async function readJson(request: Request) {
  try { return await request.json(); } catch { return {}; }
}

export async function handleApi(request: Request) {
  const url = new URL(request.url);
  const path = url.pathname.replace(/\/$/, "") || "/";
  try {
    if (request.method === "GET" && path === "/api/setup") return json(await shopReady());
    if (request.method === "GET" && path === "/api/app/version") return json(appVersion());
    if (request.method === "POST" && path === "/api/register") {
      const result = await registerShop(await readJson(request));
      return json(result, 200, { "set-cookie": sessionCookie(result.token, request) });
    }
    if (request.method === "POST" && path === "/api/login") {
      const result = await login(await readJson(request));
      return json(result, 200, { "set-cookie": sessionCookie(result.token, request) });
    }
    if (request.method === "POST" && path === "/api/logout") return json({ ok: true }, 200, { "set-cookie": clearSessionCookie(request) });
    const user = await userFromRequest(request);
    if (!user) return json({ error: "unauthorized" }, 401);
    if (request.method === "GET" && path === "/api/me") return json(await ownProfile(user));
    if (request.method === "POST" && path === "/api/pin/check") return json(await checkOwnPin(user, String((await readJson(request)).pin ?? "")));
    if (request.method === "GET" && path === "/api/balances") return json(await balances(user));
    if (request.method === "GET" && path === "/api/today") return json(await today(user));
    if (request.method === "GET" && path === "/api/entries") return json(await recentEntries(user));
    if (request.method === "GET" && path === "/api/people") return json(await people(user));
    if (request.method === "GET" && path === "/api/loans") return json(await loans(user));
    if (request.method === "GET" && path === "/api/employees") return json(await listEmployees(user, { all: url.searchParams.get("all") === "1" }));
    if (request.method === "GET" && path === "/api/reports/day") return json(await report(user));
    if (request.method === "GET" && path === "/api/reports/days") return json(await dayHistory(user, { range: url.searchParams.get("range") ?? "", kind: url.searchParams.get("kind") ?? "", pocket: url.searchParams.get("pocket") ?? "", from: url.searchParams.get("from") ?? "", to: url.searchParams.get("to") ?? "", voided: url.searchParams.get("voided") === "1" }));
    if (request.method === "POST" && path === "/api/reset") return json(await resetShop(user, await readJson(request)));
    if (request.method === "POST" && path === "/api/sync") return json(await applySync(user, await readJson(request)));
    if (request.method === "POST" && path === "/api/pin") return json(await changeOwnPin(user, await readJson(request)));
    if (request.method === "POST" && path === "/api/me/phone") return json(await setOwnPhone(user, String((await readJson(request)).phone ?? "")));
    if (request.method === "POST" && path === "/api/me/name") return json(await setOwnName(user, String((await readJson(request)).name ?? "")));
    if (request.method === "POST" && path === "/api/me/lang") return json(await setOwnLang(user, (await readJson(request)).lang));
    if (request.method === "POST" && path === "/api/employees") return json(await addEmployee(user, await readJson(request)));
    const staffPin = path.match(/^\/api\/employees\/([^/]+)\/pin$/);
    if (request.method === "POST" && staffPin) return json(await setEmployeePin(user, staffPin[1], String((await readJson(request)).pin ?? "")));
    const staffName = path.match(/^\/api\/employees\/([^/]+)\/name$/);
    if (request.method === "POST" && staffName) return json(await setEmployeeName(user, staffName[1] ?? "", String((await readJson(request)).name ?? "")));
    const staffActive = path.match(/^\/api\/employees\/([^/]+)\/active$/);
    if (request.method === "POST" && staffActive) {
      const active = (await readJson(request)).active;
      if (typeof active !== "boolean") throw new Error("bad_active");
      return json(await setEmployeeActive(user, staffActive[1] ?? "", active));
    }
    const staffRole = path.match(/^\/api\/employees\/([^/]+)\/role$/);
    if (request.method === "POST" && staffRole) return json(await setEmployeeRole(user, staffRole[1] ?? "", (await readJson(request)).role));
    const staffPhone = path.match(/^\/api\/employees\/([^/]+)\/phone$/);
    if (request.method === "POST" && staffPhone) return json(await setEmployeePhone(user, staffPhone[1], String((await readJson(request)).phone ?? "")));
    if (request.method === "PATCH" && path === "/api/shop") return json(await renameShop(user, String((await readJson(request)).name ?? "")));
    const loanPatch = path.match(/^\/api\/loans\/([^/]+)$/);
    if (request.method === "PATCH" && loanPatch) return json(await repayLoan(user, loanPatch[1], await readJson(request)));
    const voidMatch = path.match(/^\/api\/transactions\/([^/]+)\/void$/);
    if (request.method === "POST" && voidMatch) return json(await voidAny(user, voidMatch[1] ?? ""));
    const entryEdit = path.match(/^\/api\/transactions\/([^/]+)\/edit$/);
    if (request.method === "POST" && entryEdit) return json(await editEntry(user, entryEdit[1] ?? "", await readJson(request)));
    const personEdit = path.match(/^\/api\/people\/([^/]+)\/edit$/);
    if (request.method === "POST" && personEdit) return json(await editPerson(user, personEdit[1] ?? "", await readJson(request)));
    const personDelete = path.match(/^\/api\/people\/([^/]+)\/delete$/);
    if (request.method === "POST" && personDelete) return json(await deletePerson(user, personDelete[1] ?? ""));
    const loanEdit = path.match(/^\/api\/loans\/([^/]+)\/edit$/);
    if (request.method === "POST" && loanEdit) return json(await editLoan(user, loanEdit[1] ?? "", await readJson(request)));
    const loanVoid = path.match(/^\/api\/loans\/([^/]+)\/void$/);
    if (request.method === "POST" && loanVoid) return json(await voidLoan(user, loanVoid[1] ?? ""));
    const repayVoid = path.match(/^\/api\/loan-events\/([^/]+)\/void$/);
    if (request.method === "POST" && repayVoid) return json(await voidRepayment(user, repayVoid[1] ?? ""));
    if (request.method === "GET" && path === "/api/edits") return json(await entryHistory(user, url.searchParams.get("entity") ?? "", url.searchParams.get("id") ?? ""));
    const infoEdit = path.match(/^\/api\/info\/([^/]+)\/edit$/);
    if (request.method === "POST" && infoEdit) return json(await editInfo(user, infoEdit[1] ?? "", await readJson(request)));
    if (request.method === "GET" && path === "/api/opening") return json(await openingOf(user));
    if (request.method === "GET" && path === "/api/export") {
      const file = await exportFile(user, exportRange(url.searchParams.get("from"), url.searchParams.get("to")));
      return new Response(new Blob([file.bytes as BlobPart]), { headers: { "content-type": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "content-disposition": `attachment; filename="${file.name}"`, "cache-control": "no-store" } });
    }
    if (request.method === "POST" && path === "/api/opening/edit") return json(await editOpening(user, await readJson(request)));
    if (request.method === "GET" && path === "/api/info") return json(await listInfo(user, { from: url.searchParams.get("from"), to: url.searchParams.get("to"), q: url.searchParams.get("q") }));
    const customer = path.match(/^\/api\/customers\/([^/]+)$/);
    if (request.method === "GET" && customer) return json(await customerByPhone(user, customer[1]!));
    const photo = path.match(/^\/api\/photos\/([^/]+)$/);
    if (request.method === "PUT" && photo) {
      if (Number(request.headers.get("content-length") ?? 0) > PHOTO_MAX_BYTES) {
        // Refuse without buffering it, but end the body so the connection doesn't stall.
        await request.body?.cancel().catch(() => undefined);
        throw new Error("bad_photo");
      }
      const bytes = new Uint8Array(await request.arrayBuffer());
      return json(await putPhoto(user, { id: photo[1]!, phone: url.searchParams.get("phone") ?? "", kind: url.searchParams.get("kind") ?? "", contentType: request.headers.get("content-type") ?? "" }, bytes));
    }
    if (request.method === "GET" && photo) {
      const found = await getPhoto(user, photo[1]!);
      if (!found) return json({ error: "not_found" }, 404);
      return new Response(new Blob([found.data as BlobPart]), { headers: { "content-type": found.contentType, "cache-control": "private, max-age=86400" } });
    }
    if (request.method === "DELETE" && photo) return json(await deletePhoto(user, photo[1]!));
    if (request.method === "PATCH" || request.method === "DELETE") return json({ error: "forbidden" }, user.role === "admin" ? 405 : 403);
    return json({ error: "not_found" }, 404);
  } catch (error) {
    return fail(error);
  }
}

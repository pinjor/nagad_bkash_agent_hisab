import { describe, expect, it } from "vitest";
import { canSeePhotos, checkPhoto, infoRange } from "./photos";

const ID = "6f1c2d3e-4b5a-4c6d-8e7f-0a1b2c3d4e5f";
const good = { id: ID, phone: "০১৭১১১১১১১১", kind: "nid", contentType: "image/jpeg", size: 2_000_000 };

describe("তথ্য photos", () => {
  it("checkPhoto accepts a jpeg of 2,000,000 bytes and normalises Bangla phone digits", () => {
    expect(checkPhoto(good)).toEqual({ ok: true, phone: "01711111111" });
    expect(checkPhoto({ ...good, contentType: "image/png", kind: "photo" }).ok).toBe(true);
    expect(checkPhoto({ ...good, contentType: "image/webp", kind: "birth" }).ok).toBe(true);
    expect(checkPhoto({ ...good, contentType: "image/jpeg; charset=binary", kind: "other" }).ok).toBe(true);
  });

  it("checkPhoto refuses 2,000,001 bytes, image/gif, kind selfie, phone 123, id x, and an empty body", () => {
    for (const bad of [{ size: 2_000_001 }, { contentType: "image/gif" }, { kind: "selfie" }, { phone: "123" }, { id: "x" }, { size: 0 }]) {
      expect(checkPhoto({ ...good, ...bad })).toEqual({ ok: false, error: "bad_photo" });
    }
  });

  it("canSeePhotos: admin true, employee false", () => {
    expect(canSeePhotos("admin")).toBe(true);
    expect(canSeePhotos("employee")).toBe(false);
  });

  it("infoRange: no params gives the last 30 days; a bad date falls back; from > to is swapped", () => {
    expect(infoRange({ today: "2026-12-25" })).toEqual({ from: "2026-11-26", to: "2026-12-25" });
    expect(infoRange({ from: "nope", to: "2026-12-25", today: "2026-12-25" })).toEqual({ from: "2026-11-26", to: "2026-12-25" });
    expect(infoRange({ from: "2026-12-20", to: "2026-12-01", today: "2026-12-25" })).toEqual({ from: "2026-12-01", to: "2026-12-20" });
    expect(infoRange({ from: "2026-12-01", to: "2026-12-10", today: "2026-12-25" })).toEqual({ from: "2026-12-01", to: "2026-12-10" });
  });
});

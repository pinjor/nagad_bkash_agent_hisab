// @vitest-environment node
import { inflateRawSync } from "node:zlib";
import { describe, expect, it } from "vitest";
import { crc32, workbook } from "./xlsx";

/** Reads a zip's local file entries: name → text, checking each CRC-32. */
function unzip(bytes: Uint8Array) {
  const view = Buffer.from(bytes);
  const files = new Map<string, string>();
  let at = 0;
  while (view.readUInt32LE(at) === 0x04034b50) {
    const method = view.readUInt16LE(at + 8);
    const crc = view.readUInt32LE(at + 14);
    const size = view.readUInt32LE(at + 18);
    const nameLength = view.readUInt16LE(at + 26);
    const extra = view.readUInt16LE(at + 28);
    const name = view.subarray(at + 30, at + 30 + nameLength).toString("utf8");
    const start = at + 30 + nameLength + extra;
    const raw = view.subarray(start, start + size);
    const data = method === 8 ? inflateRawSync(raw) : raw;
    expect(crc32(data), `crc of ${name}`).toBe(crc);
    files.set(name, data.toString("utf8"));
    at = start + size;
  }
  expect(view.readUInt32LE(at), "central directory follows").toBe(0x02014b50);
  return files;
}

describe("xlsx writer", () => {
  it("writes every part, Bangla sheet names and escaped text", () => {
    const files = unzip(workbook([
      { name: "হিসাব", rows: [["নাম", "টাকা"], ["রহিম & <করিম> \"ভাই\"", 123.45], ["বাদ\u0001চিহ্ন", -50], [null, 0]] },
      { name: "বদলের ইতিহাস", rows: [["কখন"]] },
    ]));
    expect([...files.keys()]).toEqual([
      "[Content_Types].xml", "_rels/.rels", "xl/workbook.xml", "xl/_rels/workbook.xml.rels", "xl/styles.xml",
      "xl/worksheets/sheet1.xml", "xl/worksheets/sheet2.xml",
    ]);
    expect(files.get("xl/workbook.xml")).toContain('<sheet name="হিসাব" sheetId="1" r:id="rId1"/>');
    expect(files.get("xl/workbook.xml")).toContain('<sheet name="বদলের ইতিহাস" sheetId="2" r:id="rId2"/>');
    const sheet = files.get("xl/worksheets/sheet1.xml")!;
    expect(sheet).toContain('<c r="A1" s="1" t="inlineStr"><is><t xml:space="preserve">নাম</t></is></c>');
    expect(sheet).toContain("রহিম &amp; &lt;করিম&gt; &quot;ভাই&quot;");
    expect(sheet).toContain("বাদচিহ্ন");
    expect(sheet).toContain('<c r="B2" t="n"><v>123.45</v></c>');
    expect(sheet).toContain('<c r="B3" t="n"><v>-50</v></c>');
    expect(sheet).not.toContain('r="A4"');
    expect(files.get("[Content_Types].xml")).toContain('PartName="/xl/worksheets/sheet2.xml"');
  });

  it("cleans and shortens sheet names, and names columns past Z", () => {
    const row = Array.from({ length: 28 }, (_, i) => i);
    const files = unzip(workbook([{ name: "ক/খ[গ]:*?\\" + "ঘ".repeat(40), rows: [row] }]));
    const name = /<sheet name="([^"]*)"/.exec(files.get("xl/workbook.xml")!)![1]!;
    expect(name).toBe(("কখগ" + "ঘ".repeat(40)).slice(0, 31));
    expect(files.get("xl/worksheets/sheet1.xml")).toContain('<c r="AB1" s="1" t="n"><v>27</v></c>');
  });

  it("crc32 matches the standard check value", () => {
    expect(crc32(Buffer.from("123456789"))).toBe(0xcbf43926);
  });
});

import { describe, expect, it } from "vitest";
import { appVersion } from "./app-version";

const STORE = "https://play.google.com/store/apps/details?id=com.apptriangle.hisab360";

describe("app version", () => {
  it("defaults when unset", () => {
    expect(appVersion({})).toEqual({ android: { min_build: 1, latest_build: 1, store_url: STORE } });
  });
  it("reads positive integers", () => {
    expect(appVersion({ ANDROID_MIN_BUILD: "3", ANDROID_LATEST_BUILD: "5", ANDROID_STORE_URL: "https://x.test/a" }).android)
      .toEqual({ min_build: 3, latest_build: 5, store_url: "https://x.test/a" });
  });
  it("ignores garbage and never lets latest fall below min", () => {
    expect(appVersion({ ANDROID_MIN_BUILD: "abc", ANDROID_LATEST_BUILD: "-2" }).android).toMatchObject({ min_build: 1, latest_build: 1 });
    expect(appVersion({ ANDROID_MIN_BUILD: "7", ANDROID_LATEST_BUILD: "4" }).android).toMatchObject({ min_build: 7, latest_build: 7 });
  });
  it("rejects a non-https store url", () => {
    expect(appVersion({ ANDROID_STORE_URL: "javascript:alert(1)" }).android.store_url).toBe(STORE);
  });
});

// Public build info for the HISAB360 Android app (update banner / forced update).
// Values come from env so a release only needs an env change and a restart.
const STORE_URL = "https://play.google.com/store/apps/details?id=com.apptriangle.hisab360";

function build(value: string | undefined) {
  const text = String(value ?? "").trim();
  if (!/^\d+$/.test(text)) return 1;
  const number = Number(text);
  return number > 0 ? number : 1;
}

export function appVersion(env: NodeJS.ProcessEnv = process.env) {
  const min = build(env.ANDROID_MIN_BUILD);
  const latest = Math.max(build(env.ANDROID_LATEST_BUILD), min);
  const url = String(env.ANDROID_STORE_URL ?? "").trim();
  return { android: { min_build: min, latest_build: latest, store_url: url.startsWith("https://") ? url : STORE_URL } };
}

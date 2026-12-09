/**
 * K130 (launch plan): the purchase function's settings in one place. When the Team ID comes, the only thing to set is
 * the secret APPLE_TEAM_ID (10 capital letters or digits, from developer.apple.com > Membership details). Then App
 * Attest's app id is "<TEAMID>.<bundle id>" and the welcome credits are on. A malformed Team ID turns App Attest off
 * and is named in the log and in /purchase status, never a silent "wrong app" for every user.
 *   APP_BUNDLE_ID           default se.earmind.app (D312, project.yml after A187)
 *   APP_LEGACY_BUNDLE_IDS   K137: old bundle ids still accepted, comma-separated; default com.rsolutions.lumen until
 *                           TestFlight, then "none" (or remove the default here)
 *   APP_ATTEST_DEVELOPMENT  "1" only for Xcode development builds (TestFlight and the App Store use production)
 */
export interface PurchaseConfig {
  bundleId: string;
  /** K137: the accepted bundle ids, the current one first, then the old ones still allowed */
  bundleIds: string[];
  appId: string | null;
  /** K137: "<TEAMID>.<id>" for every accepted bundle id; empty without a Team ID */
  appIds: string[];
  allowDevelopment: boolean;
  problems: string[];
}

/** K137 (D312): the ids before se.earmind, allowed until TestFlight. */
export const LEGACY_BUNDLE_IDS = "com.rsolutions.lumen";
const BUNDLE_ID = /^[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$/;

export function purchaseConfigFromEnv(get: (k: string) => string | undefined): PurchaseConfig {
  const bundleId = (get("APP_BUNDLE_ID") ?? "").trim() || "se.earmind.app";
  const legacyRaw = (get("APP_LEGACY_BUNDLE_IDS") ?? LEGACY_BUNDLE_IDS).trim();
  const bundleIds = [bundleId];
  if (legacyRaw.toLowerCase() !== "none") {
    for (const id of legacyRaw.split(",").map((x) => x.trim())) if (BUNDLE_ID.test(id) && !bundleIds.includes(id)) bundleIds.push(id);
  }
  const raw = (get("APPLE_TEAM_ID") ?? "").trim().toUpperCase();
  const problems: string[] = [];
  let appId: string | null = null;
  if (raw) {
    if (/^[A-Z0-9]{10}$/.test(raw)) appId = `${raw}.${bundleId}`;
    else problems.push("APPLE_TEAM_ID must be the 10-character Team ID (letters and digits) – App Attest stays off");
  }
  const appIds = appId ? bundleIds.map((b) => `${appId!.split(".")[0]}.${b}`) : [];
  return { bundleId, bundleIds, appId, appIds, allowDevelopment: get("APP_ATTEST_DEVELOPMENT") === "1", problems };
}

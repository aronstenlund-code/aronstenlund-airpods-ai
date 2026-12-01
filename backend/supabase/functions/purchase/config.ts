/**
 * K130 (launch plan): the purchase function's settings in one place. When the Team ID comes, the only thing to set is
 * the secret APPLE_TEAM_ID (10 capital letters or digits, from developer.apple.com > Membership details). Then App
 * Attest's app id is "<TEAMID>.<bundle id>" and the welcome credits are on. A malformed Team ID turns App Attest off
 * and is named in the log and in /purchase status, never a silent "wrong app" for every user.
 *   APP_BUNDLE_ID           default com.rsolutions.lumen (project.yml)
 *   APP_ATTEST_DEVELOPMENT  "1" only for Xcode development builds (TestFlight and the App Store use production)
 */
export interface PurchaseConfig {
  bundleId: string;
  appId: string | null;
  allowDevelopment: boolean;
  problems: string[];
}

export function purchaseConfigFromEnv(get: (k: string) => string | undefined): PurchaseConfig {
  const bundleId = (get("APP_BUNDLE_ID") ?? "").trim() || "com.rsolutions.lumen";
  const raw = (get("APPLE_TEAM_ID") ?? "").trim().toUpperCase();
  const problems: string[] = [];
  let appId: string | null = null;
  if (raw) {
    if (/^[A-Z0-9]{10}$/.test(raw)) appId = `${raw}.${bundleId}`;
    else problems.push("APPLE_TEAM_ID must be the 10-character Team ID (letters and digits) – App Attest stays off");
  }
  return { bundleId, appId, allowDevelopment: get("APP_ATTEST_DEVELOPMENT") === "1", problems };
}

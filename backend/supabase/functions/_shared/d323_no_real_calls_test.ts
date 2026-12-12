// D323 (and D180): no backend test may reach Anthropic or ElevenLabs for real – tests use the fake provider and fake
// audio. This test fails if the test run has network permission for those hosts: `deno task test` allows only
// 127.0.0.1 and localhost, so a test that forgets its fake fails with a permission error instead of spending credits.
// Running the suite with -A or a broader --allow-net makes THIS test fail, on purpose.
import { assertEquals } from "jsr:@std/assert@1.0.8";

const REAL = ["api.anthropic.com", "api.elevenlabs.io", "api.us.elevenlabs.io", "api.eu.residency.elevenlabs.io"];

Deno.test("D323: the test run cannot reach Anthropic or ElevenLabs (net permission not granted)", async () => {
  for (const host of REAL) {
    const s = await Deno.permissions.query({ name: "net", host });
    assertEquals(s.state === "granted", false, `${host}: the tests must run without net access to it (deno task test)`);
  }
});

Deno.test("D323: deno task test keeps the network to localhost (no -A, no open --allow-net)", async () => {
  const cfg = JSON.parse(await Deno.readTextFile(new URL("../../../deno.json", import.meta.url)));
  const t: string = cfg.tasks.test;
  assertEquals(/(^|\s)(-A|--allow-all)(\s|$)/.test(t), false, t);
  assertEquals(/--allow-net(?:\s|$)/.test(t), false, "a bare --allow-net opens every host");
  const nets = /--allow-net=(\S+)/.exec(t)?.[1].split(",") ?? [];
  assertEquals(nets.every((h) => ["127.0.0.1", "localhost"].includes(h.replace(/:\d+$/, ""))), true, nets.join(","));
});

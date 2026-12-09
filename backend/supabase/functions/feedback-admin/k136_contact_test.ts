// K136 (D305): messages from the web contact form are stored as type "contact", source "web", and show in feedback-admin.
import { assertEquals, assertStringIncludes } from "jsr:@std/assert@1.0.8";
import { createAdminHandler } from "./handler.ts";

const rows = [{
  id: "a", created_at: "2026-12-05T16:00:00Z", status: "new", type: "contact", source: "web",
  contact_email: "anna@example.com", comment: "Hej <b>", mode: null, persona: null,
}];
function h(seen: string[]) {
  return createAdminHandler({
    serviceKey: "sb_secret_runtimekey",
    select: (q: string) => (seen.push(q), Promise.resolve(rows)),
  });
}
const get = (q: string) => new Request(`http://x/feedback-admin?${q}`, { headers: { authorization: "Bearer sb_secret_runtimekey" } });

Deno.test("feedback-admin K136: ?type=contact filters on the web messages", async () => {
  const seen: string[] = [];
  assertEquals((await h(seen)(get("type=contact"))).status, 200);
  assertStringIncludes(seen[0], "&type=eq.contact");
});

Deno.test("feedback-admin K136: the HTML table shows the source and the reply address, escaped", async () => {
  const html = await (await h([])(get("format=html"))).text();
  assertStringIncludes(html, "<th>källa</th>");
  assertStringIncludes(html, "<th>e-post</th>");
  assertStringIncludes(html, "<td>web</td>");
  assertStringIncludes(html, "<td>anna@example.com</td>");
  assertStringIncludes(html, "Hej &#60;b&#62;");
});

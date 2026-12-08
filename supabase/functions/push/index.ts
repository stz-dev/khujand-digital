// Отправляет накопившиеся push-сообщения через Firebase Cloud Messaging.
// Вызывается расписанием базы (supabase/push_cron.sql).
// Развёртывание: Supabase → Edge Functions → push, проверку JWT выключить.
// Секрет FCM_SERVICE_ACCOUNT — JSON сервисного аккаунта Firebase целиком;
// он хранится только в настройках функции.

const url = Deno.env.get("SUPABASE_URL")!;
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

async function rpc(name: string, body: object = {}) {
  const response = await fetch(`${url}/rest/v1/rpc/${name}`, {
    method: "POST",
    headers: { apikey: serviceKey, Authorization: `Bearer ${serviceKey}`, "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
  if (!response.ok) throw new Error(`${name}: ${response.status} ${await response.text()}`);
  const text = await response.text();
  return text ? JSON.parse(text) : null;
}

const base64url = (data: ArrayBuffer | string) =>
  btoa(String.fromCharCode(...new Uint8Array(typeof data === "string" ? new TextEncoder().encode(data) : data)))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

/** Временный пропуск Google по ключу сервисного аккаунта. */
async function accessToken(account: { client_email: string; private_key: string }) {
  const pem = account.private_key.replace(/-----[^-]+-----|\s/g, "");
  const key = await crypto.subtle.importKey(
    "pkcs8", Uint8Array.from(atob(pem), (c) => c.charCodeAt(0)),
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"]);
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${base64url(JSON.stringify({ alg: "RS256", typ: "JWT" }))}.${base64url(JSON.stringify({
    iss: account.client_email, scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token", iat: now, exp: now + 3600,
  }))}`;
  const signature = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(unsigned));
  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion: `${unsigned}.${base64url(signature)}` }),
  });
  if (!response.ok) throw new Error(`google: ${response.status}`);
  return (await response.json()).access_token as string;
}

type Message = { kind: "new" | "invite" | "day" | "hour"; event: string; title: string; place: string; starts: string; token: string; lang: "ru" | "tg" | "en" };

const headings = {
  ru: { new: "Новое событие", invite: "Вас пригласили", day: "Скоро событие", hour: "Событие вот-вот начнётся" },
  tg: { new: "Чорабинии нав", invite: "Шуморо даъват карданд", day: "Ба зудӣ чорабинӣ", hour: "Чорабинӣ қариб оғоз мешавад" },
  en: { new: "New event", invite: "You are invited", day: "Event coming up", hour: "Event starts soon" },
};

/** Время Худжанда: UTC+5. */
function when(iso: string) {
  const d = new Date(Date.parse(iso) + 5 * 3600_000);
  const two = (n: number) => String(n).padStart(2, "0");
  return `${two(d.getUTCDate())}.${two(d.getUTCMonth() + 1)} ${two(d.getUTCHours())}:${two(d.getUTCMinutes())}`;
}

Deno.serve(async (request) => {
  try {
    const secret = await rpc("push_secret");
    if (!secret || request.headers.get("x-push-secret") !== secret) return new Response("forbidden", { status: 403 });
    const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
    // Без ключа очередь не трогаем, чтобы сообщения не пропали.
    if (!raw) return new Response("FCM_SERVICE_ACCOUNT is not set", { status: 503 });
    const account = JSON.parse(raw);
    const access = await accessToken(account);
    const messages: Message[] = await rpc("take_push");
    let sent = 0;
    for (let i = 0; i < messages.length; i += 20) {
      await Promise.all(messages.slice(i, i + 20).map(async (m) => {
        const response = await fetch(`https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`, {
          method: "POST",
          headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
          body: JSON.stringify({ message: {
            token: m.token,
            notification: { title: `${headings[m.lang][m.kind]}: ${m.title}`, body: `${when(m.starts)}, ${m.place}` },
            data: { event: m.event },
            android: { priority: "HIGH", notification: { channel_id: "events", tag: `${m.kind}-${m.event}` } },
          } }),
        });
        if (response.ok) { sent++; return; }
        const reason = await response.text();
        // Приложение удалили: номер устройства больше не действует.
        if (response.status === 404 || reason.includes("UNREGISTERED")) await rpc("delete_device", { p_token: m.token });
        else console.error("fcm", response.status, reason.slice(0, 300));
      }));
    }
    return Response.json({ sent, total: messages.length });
  } catch (error) {
    console.error(error);
    return new Response("error", { status: 500 });
  }
});

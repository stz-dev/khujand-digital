// Уведомления о новых событиях, пока сайт открыт. При закрытом — только в приложении.
import { connected, newEventsSince } from "./api.ts";
import { formatDateTime, link, toast } from "./ui.ts";

const enabledKey = "kd-notify";
const seenKey = "kd-notify-seen";

export const notificationsOn = () => localStorage.getItem(enabledKey) === "1";

export async function setNotifications(on: boolean): Promise<string> {
  if (!on) {
    localStorage.removeItem(enabledKey);
    return "Уведомления выключены.";
  }
  if (!("Notification" in window)) return "Этот браузер не поддерживает уведомления.";
  if ((await Notification.requestPermission()) !== "granted") {
    return "Браузер запретил уведомления. Разрешите их в настройках сайта.";
  }
  await navigator.serviceWorker?.register(link("sw.js"));
  localStorage.setItem(enabledKey, "1");
  localStorage.setItem(seenKey, new Date().toISOString());
  return "Уведомления включены. Они приходят, пока сайт открыт.";
}

async function check() {
  if (!notificationsOn() || !connected) return;
  const since = localStorage.getItem(seenKey) ?? new Date().toISOString();
  const events = await newEventsSince(since);
  for (const event of events) {
    localStorage.setItem(seenKey, event.published_at!);
    const body = `${formatDateTime(event.starts_at)}, ${event.place_name}`;
    toast(`Новое событие: ${event.title}`);
    if (Notification.permission !== "granted") continue;
    const worker = await navigator.serviceWorker?.getRegistration();
    await worker?.showNotification(event.title, { body, tag: event.id, data: link("events/"), icon: link("logo.png?v=3") });
  }
}

export function watchEvents() {
  const run = () => check().catch(() => {});
  run();
  setInterval(run, 60_000);
}

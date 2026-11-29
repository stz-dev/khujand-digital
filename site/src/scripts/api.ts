// Supabase по REST без тяжёлой библиотеки. Права проверяет сервер (supabase/schema.sql).
import type { Category, Place } from "./search.ts";

const url: string = import.meta.env.PUBLIC_SUPABASE_URL ?? "";
const key: string = import.meta.env.PUBLIC_SUPABASE_ANON_KEY ?? "";
export const connected = !!url && !!key;

interface Session { access_token: string; refresh_token: string; expires_at: number; user_id: string; username: string }
const sessionKey = "kd-account";
// Служебный домен: на нём нет почты. Человек видит только логин.
const loginDomain = "users.stz-dev.github.io";

export class ApiError extends Error {
  readonly code: string;
  constructor(code: string) {
    super(code);
    this.code = code;
  }
}

const messages: Record<string, string> = {
  own_item: "Свою заявку одобрить нельзя: это делают другие люди.",
  already_voted: "Вы уже голосовали.",
  closed: "Проверка этой заявки уже закончена.",
  too_many: "Слишком много заявок. Попробуйте позже.",
  bad_time: "Проверьте дату: событие должно быть в будущем и не позже чем через год.",
  login: "Войдите в аккаунт, чтобы это сделать.",
  bad_login: "Неверный логин или пароль.",
  user_exists: "Такой логин уже занят.",
  weak_password: "Слишком простой пароль: нужно не меньше 8 символов.",
  confirm_email: "Регистрация ещё не настроена на сервере: отключите Confirm email в Supabase.",
  slow_down: "Слишком много попыток. Подождите немного.",
  not_yours: "Изменить может только автор с того же устройства.",
  big_photo: "Не получилось загрузить фото. Выберите картинку JPG, PNG или WebP.",
};
export const errorText = (e: unknown) =>
  (e instanceof ApiError && messages[e.code]) || "Не получилось. Проверьте интернет и попробуйте ещё раз.";

async function call(path: string, init: RequestInit = {}, token?: string): Promise<any> {
  const headers: Record<string, string> = { apikey: key, "Content-Type": "application/json", ...(init.headers as object) };
  if (token) headers.Authorization = `Bearer ${token}`;
  else if (key.startsWith("eyJ")) headers.Authorization = `Bearer ${key}`;
  const response = await fetch(url + path, { ...init, headers, signal: AbortSignal.timeout(12000) });
  const text = await response.text();
  const body = text ? JSON.parse(text) : null;
  if (!response.ok) throw new ApiError(body?.message ?? body?.error_code ?? body?.msg ?? String(response.status));
  return body;
}

function readSession(): Session | null {
  try { return JSON.parse(localStorage.getItem(sessionKey) ?? "null"); } catch { return null; }
}

let pending: Promise<string> | null = null;

function remember(data: any): Session {
  const session: Session = {
    access_token: data.access_token,
    refresh_token: data.refresh_token,
    expires_at: data.expires_at ?? Date.now() / 1000 + data.expires_in,
    user_id: data.user.id,
    username: data.user.user_metadata?.username ?? String(data.user.email).split("@")[0],
  };
  localStorage.setItem(sessionKey, JSON.stringify(session));
  return session;
}

export const usernameRule = /^[a-z0-9_]{3,20}$/;
export const currentUser = (): string | undefined => readSession()?.username;
export const signOut = () => localStorage.removeItem(sessionKey);

const authCodes: Record<string, string> = {
  invalid_credentials: "bad_login", "Invalid login credentials": "bad_login",
  user_already_exists: "user_exists", "User already registered": "user_exists",
  weak_password: "weak_password", over_request_rate_limit: "slow_down", over_email_send_rate_limit: "confirm_email",
  email_not_confirmed: "confirm_email", "Email not confirmed": "confirm_email",
};

async function auth(path: string, body: object): Promise<any> {
  try {
    return await call(path, { method: "POST", body: JSON.stringify(body) });
  } catch (e) {
    if (e instanceof ApiError) throw new ApiError(authCodes[e.code] ?? (e.code.includes("Password") ? "weak_password" : e.code));
    throw e;
  }
}

/** Пароль уходит только в Supabase и нигде не сохраняется. */
export async function signUp(username: string, password: string) {
  const data = await auth("/auth/v1/signup", { email: `${username}@${loginDomain}`, password, data: { username } });
  if (!data.access_token) throw new ApiError(data.identities?.length === 0 ? "user_exists" : "confirm_email");
  remember(data);
}

export async function signIn(username: string, password: string) {
  remember(await auth("/auth/v1/token?grant_type=password", { email: `${username}@${loginDomain}`, password }));
}

/** Действующий пропуск вошедшего человека. */
async function refresh(): Promise<string> {
  const session = readSession();
  if (!session) throw new ApiError("login");
  if (session.expires_at - 60 > Date.now() / 1000) return session.access_token;
  try {
    return remember(await call("/auth/v1/token?grant_type=refresh_token", {
      method: "POST", body: JSON.stringify({ refresh_token: session.refresh_token }),
    })).access_token;
  } catch (e) {
    if (!(e instanceof ApiError)) throw e;
    signOut();
    throw new ApiError("login");
  }
}
const token = () => (pending ??= refresh().finally(() => (pending = null)));

export const myId = (): string | undefined => readSession()?.user_id;

export const photoUrl = (path?: string | null) => (path ? `${url}/storage/v1/object/public/photos/${path}` : undefined);

/** Уменьшает картинку на устройстве и загружает в свою папку. */
export async function uploadPhoto(file: File): Promise<string> {
  const access = await token();
  const image = await createImageBitmap(file).catch(() => { throw new ApiError("big_photo"); });
  const scale = Math.min(1, 1280 / Math.max(image.width, image.height));
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(image.width * scale);
  canvas.height = Math.round(image.height * scale);
  canvas.getContext("2d")!.drawImage(image, 0, 0, canvas.width, canvas.height);
  const blob = await new Promise<Blob | null>((r) => canvas.toBlob(r, "image/jpeg", 0.82));
  if (!blob) throw new ApiError("big_photo");
  const path = `${myId()}/${crypto.randomUUID()}.jpg`;
  const response = await fetch(`${url}/storage/v1/object/photos/${path}`, {
    method: "POST", body: blob, signal: AbortSignal.timeout(30000),
    headers: { apikey: key, Authorization: `Bearer ${access}`, "Content-Type": "image/jpeg" },
  });
  if (!response.ok) throw new ApiError("big_photo");
  return path;
}

export const toPlace = (r: any): Place & { replaces?: string } => ({
  id: `user-${r.id}`, rowId: r.id, mine: !!r.author && r.author === myId(), replaces: r.replaces ?? undefined,
  name: r.name, category: r.category, typeLabel: "Добавлено жителем",
  address: r.address ?? undefined, description: r.description ?? undefined,
  lat: r.lat ?? undefined, lng: r.lng ?? undefined, phone: r.phone ?? undefined,
  instagram: r.instagram ?? undefined, photo: photoUrl(r.photo), source: "user",
});

export async function publishedPlaces() {
  if (!connected) return [];
  const rows = await call("/rest/v1/places?select=*&status=eq.published&order=published_at&limit=500");
  return rows.map(toPlace);
}

/** Своя заявка: автор видит её и до публикации. */
export async function row(table: "places" | "events", id: string): Promise<any> {
  const access = await token();
  const rows = await call(`/rest/v1/${table}?select=*&id=eq.${encodeURIComponent(id)}`, {}, access);
  if (!rows.length || rows[0].author !== myId()) throw new ApiError("not_yours");
  return rows[0];
}

export async function update(table: "places" | "events", id: string, values: object) {
  await call(`/rest/v1/rpc/update_${table === "places" ? "place" : "event"}`, {
    method: "POST", body: JSON.stringify({ p_id: id, p: values }),
  }, await token());
}

export interface EventItem {
  id: string; title: string; starts_at: string; place_name: string;
  description?: string | null; lat?: number | null; lng?: number | null;
  published_at?: string | null; status: string; photo?: string | null; author?: string;
}

export async function publishedEvents(): Promise<EventItem[]> {
  if (!connected) return [];
  const since = new Date(Date.now() - 24 * 3600_000).toISOString();
  return call(`/rest/v1/events?select=*&status=eq.published&starts_at=gte.${since}&order=starts_at&limit=200`);
}

export async function newEventsSince(iso: string): Promise<EventItem[]> {
  if (!connected) return [];
  return call(`/rest/v1/events?select=*&status=eq.published&published_at=gt.${encodeURIComponent(iso)}&order=published_at&limit=20`);
}

export interface NewPlace {
  name: string; category: Category; address?: string; lat?: number; lng?: number;
  phone?: string; instagram?: string; description?: string; photo?: string; replaces?: string;
}
export interface NewEvent {
  title: string; starts_at: string; place_name: string; description?: string; lat?: number; lng?: number; photo?: string;
}

export async function submit(table: "places", row: NewPlace): Promise<void>;
export async function submit(table: "events", row: NewEvent): Promise<void>;
export async function submit(table: string, row: object) {
  await call(`/rest/v1/${table}`, { method: "POST", body: JSON.stringify(row), headers: { Prefer: "return=minimal" } }, await token());
}

export interface ReviewItem {
  kind: "place" | "event"; id: string; title: string; data: any;
  mine: boolean; my_vote: boolean | null; approvals: number; rejections: number;
}

export async function reviewQueue(): Promise<{ approvals_needed: number; items: ReviewItem[] }> {
  // Смотреть очередь можно и без входа; голосовать — нет.
  const access = readSession() ? await token().catch(() => undefined) : undefined;
  return call("/rest/v1/rpc/review_queue", { method: "POST", body: "{}" }, access);
}

export async function vote(item: ReviewItem, approve: boolean): Promise<{ status: string; approvals: number }> {
  return call("/rest/v1/rpc/cast_vote", {
    method: "POST", body: JSON.stringify({ p_kind: item.kind, p_item: item.id, p_approve: approve }),
  }, await token());
}

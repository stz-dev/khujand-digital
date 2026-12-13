// Supabase по REST без тяжёлой библиотеки. Права проверяет сервер (supabase/schema.sql).
import type { Category, Place } from "./search.ts";
import { typeName } from "./filters.ts";
import { residentLabel } from "./merge.ts";

const url: string = import.meta.env.PUBLIC_SUPABASE_URL ?? "";
const key: string = import.meta.env.PUBLIC_SUPABASE_ANON_KEY ?? "";
export const connected = !!url && !!key;

interface Session { access_token: string; refresh_token: string; expires_at: number; user_id: string; username: string; email?: string }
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
  confirm_email: "Почта ещё не подтверждена.",
  email_exists: "Эта почта уже зарегистрирована.",
  bad_email: "Проверьте адрес почты.",
  bad_code: "Код неверный или устарел. Запросите новый.",
  captcha: "Проверка «я не робот» не пройдена. Попробуйте ещё раз.",
  mail_failed: "Не получилось отправить письмо. Почта на сервере ещё не настроена или превышен лимит.",
  same_password: "Новый пароль совпадает со старым.",
  blocked: "Ваш аккаунт заблокирован за нарушение правил.",
  already_reported: "Вы уже жаловались на это.",
  is_admin: "Администратора заблокировать нельзя.",
  last_admin: "Это единственный администратор: сначала назначьте другого.",
  short_text: "Напишите хотя бы несколько слов.",
  slow_down: "Слишком много попыток. Подождите немного.",
  not_yours: "Изменить может только автор с того же устройства.",
  big_photo: "Не получилось прочитать картинку. Выберите JPG, PNG или WebP.",
  no_storage: "Загрузка фото ещё не настроена на сервере. Опубликуйте без фото или попробуйте позже.",
  upload_denied: "Сервер не принял фото. Войдите в аккаунт ещё раз.",
  not_admin: "Это может только администратор.",
  bad_model: "Проверьте название модели.",
  not_ready: "База данных ещё не обновлена: выполните новые скрипты из папки supabase.",
  bad_invite: "Ссылка-приглашение больше не действует. Попросите у автора новую.",
  event_over: "Это событие уже прошло.",
  not_found: "Не найдено или у вас нет доступа.",
  not_allowed: "Для этого у вашей роли нет права.",
  own_role: "Свою роль и свою блокировку менять нельзя.",
  last_owner: "Это последний владелец: сначала назначьте другого.",
  bad_role: "Такой роли нет.",
  blocked_user: "Человек заблокирован: сначала разблокируйте.",
  is_owner: "Владельца заблокировать нельзя.",
  owner_only: "Это право есть только у владельца.",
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
  if (!response.ok) {
    // PGRST202/204 и 42703: функции или столбца ещё нет.
    const missing = ["PGRST202", "PGRST204", "42703"].includes(body?.code);
    throw new ApiError(missing ? "not_ready" : body?.message ?? body?.error_code ?? body?.msg ?? String(response.status));
  }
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
    email: data.user.email,
  };
  localStorage.setItem(sessionKey, JSON.stringify(session));
  return session;
}

export const usernameRule = /^[a-z0-9_]{3,20}$/;
export const emailRule = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
export const codeRule = /^\d{6,10}$/;
export const currentUser = (): string | undefined => readSession()?.username;
export const signOut = () => localStorage.removeItem(sessionKey);
/** Настоящая почта вошедшего. У старых аккаунтов по логину её нет. */
export const currentEmail = (): string | undefined => {
  const email = readSession()?.email;
  return email && !email.endsWith(`@${loginDomain}`) ? email : undefined;
};
/** Старый аккаунт входит по логину, новый — по почте. */
export const toEmail = (value: string) => (value.includes("@") ? value : `${value}@${loginDomain}`);

const authCodes: Record<string, string> = {
  invalid_credentials: "bad_login", "Invalid login credentials": "bad_login",
  user_already_exists: "user_exists", "User already registered": "user_exists",
  email_exists: "email_exists", email_address_invalid: "bad_email", validation_failed: "bad_email",
  weak_password: "weak_password", same_password: "same_password",
  over_request_rate_limit: "slow_down", over_email_send_rate_limit: "slow_down",
  email_not_confirmed: "confirm_email", "Email not confirmed": "confirm_email",
  otp_expired: "bad_code", otp_disabled: "bad_code", "Token has expired or is invalid": "bad_code",
  captcha_failed: "captcha", email_address_not_authorized: "mail_failed", unexpected_failure: "mail_failed",
};

async function auth(path: string, body: Record<string, unknown>, captcha?: string, init: RequestInit = {}, access?: string): Promise<any> {
  const full = captcha ? { ...body, gotrue_meta_security: { captcha_token: captcha } } : body;
  try {
    return await call(path, { method: "POST", ...init, body: JSON.stringify(full) }, access);
  } catch (e) {
    if (!(e instanceof ApiError)) throw e;
    const code = authCodes[e.code]
      ?? (/captcha/i.test(e.code) ? "captcha" : /sending/i.test(e.code) ? "mail_failed" : e.code.includes("Password") ? "weak_password" : e.code);
    throw new ApiError(code);
  }
}

/** Запоминает вход и уточняет логин: занятый получает номер на сервере. */
async function enter(data: any) {
  const session = remember(data);
  try {
    const mine = await call("/rest/v1/rpc/my_profile", { method: "POST", body: "{}" }, session.access_token);
    if (mine?.username) localStorage.setItem(sessionKey, JSON.stringify({ ...session, username: mine.username }));
  } catch { /* до обновления базы профилей нет */ }
}

/** Пароль уходит только в Supabase и нигде не сохраняется. «code»: нужно ввести код из письма. */
export async function signUp(username: string, email: string, password: string, captcha?: string): Promise<"ok" | "code"> {
  const free = await call("/rest/v1/rpc/username_free", { method: "POST", body: JSON.stringify({ p_name: username }) }).catch(() => true);
  if (free === false) throw new ApiError("user_exists");
  const data = await auth("/auth/v1/signup", { email, password, data: { username, terms: new Date().toISOString() } }, captcha);
  if (data.access_token) { await enter(data); return "ok"; }
  if (data.identities?.length === 0) throw new ApiError("email_exists");
  return "code";
}

export async function signIn(login: string, password: string, captcha?: string) {
  await enter(await auth("/auth/v1/token?grant_type=password", { email: toEmail(login), password }, captcha));
}

export type CodeKind = "signup" | "recovery" | "email_change";
/** Код из письма подтверждает почту и сразу впускает. */
export async function verifyCode(type: CodeKind, email: string, code: string) {
  await enter(await auth("/auth/v1/verify", { type, email, token: code }));
}
export const resendSignup = (email: string, captcha?: string) => auth("/auth/v1/resend", { type: "signup", email }, captcha);
export const recover = (email: string, captcha?: string) => auth("/auth/v1/recover", { email }, captcha);
export async function setPassword(password: string) {
  await auth("/auth/v1/user", { password }, undefined, { method: "PUT" }, await token());
}
/** Привязывает или меняет почту: на новый адрес уходит код. */
export async function changeEmail(email: string) {
  await auth("/auth/v1/user", { email }, undefined, { method: "PUT" }, await token());
}

export const myProfile = (): Promise<{ username: string; blocked: boolean }> => rpc("my_profile");

/** Удаляет свои файлы, затем аккаунт. Отменить нельзя. */
export async function deleteAccount() {
  // Проверка прежде файлов: до обновления базы ничего не стираем.
  await myProfile();
  const access = await token();
  const files: { name: string }[] = await call("/storage/v1/object/list/photos", {
    method: "POST", body: JSON.stringify({ prefix: myId(), limit: 1000 }),
  }, access).catch(() => []);
  if (files.length) {
    await call("/storage/v1/object/photos", {
      method: "DELETE", body: JSON.stringify({ prefixes: files.map((f) => `${myId()}/${f.name}`) }),
    }, access).catch(() => {});
  }
  await rpc("delete_my_account");
  signOut();
}

// ---------- жалобы ----------
export type ReportKind = "card" | "event" | "review" | "photo" | "history";
export const reportItem = (kind: ReportKind, item: string, reason: string, note: string) =>
  rpc("report_item", { p_kind: kind, p_item: item, p_reason: reason, p_note: note });
export interface Report {
  kind: ReportKind; item: string; count: number; reasons: string[]; notes: string[];
  author: string | null; text: string | null; path: string | null; card: string | null;
}
export const adminReports = (): Promise<Report[]> => rpc("admin_reports");
export const adminResolve = (kind: ReportKind, item: string, action: "dismiss" | "delete" | "block") =>
  rpc("admin_resolve", { p_kind: kind, p_item: item, p_action: action });
export const adminBlocked = (): Promise<string[]> => rpc("admin_blocked");
export const adminBlock = (login: string, blocked: boolean) => rpc("admin_block", { p_login: login, p_blocked: blocked });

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
  if (!response.ok) {
    const reason = await response.text().catch(() => "");
    throw new ApiError(/bucket not found/i.test(reason) ? "no_storage" : "upload_denied");
  }
  return path;
}

export type UserPlace = Place & { replaces?: string; clearPhoto?: boolean; publishedAt?: string };

export const toPlace = (r: any): UserPlace => ({
  id: `user-${r.id}`, rowId: r.id, mine: !!r.author && r.author === myId(), replaces: r.replaces ?? undefined,
  clearPhoto: !!r.clear_photo,
  // До обновления базы поля нет: прежние одобренные места проверены людьми.
  verified: r.verified !== false,
  checkedAt: r.verified_at ?? undefined, checkedBy: r.verified_how ?? undefined,
  name: r.name, category: r.category, typeLabel: typeName(r.place_type) ?? residentLabel,
  address: r.address ?? undefined, description: r.description ?? undefined,
  lat: r.lat ?? undefined, lng: r.lng ?? undefined, phone: r.phone ?? undefined,
  instagram: r.instagram ?? undefined, telegram: r.telegram ?? undefined, tiktok: r.tiktok ?? undefined, whatsapp: r.whatsapp ?? undefined,
  website: r.website ?? undefined, photo: photoUrl(r.photo), photoPath: r.photo ?? undefined, source: "user",
  publishedAt: r.published_at ?? undefined,
});

export async function publishedPlaces(): Promise<UserPlace[]> {
  if (!connected) return [];
  const rows = await call("/rest/v1/places?select=*&status=eq.published&order=published_at&limit=500");
  // Одобренные заявки на удаление карточками не являются.
  return rows.filter((r: any) => r.action !== "delete").map(toPlace);
}

/** Карточки, удалённые администратором или голосами жителей. */
export async function hiddenCards(): Promise<string[]> {
  if (!connected) return [];
  return (await call("/rest/v1/hidden_cards?select=card_id&limit=2000")).map((r: any) => r.card_id);
}

async function rpc(name: string, body: object = {}, signed = true): Promise<any> {
  const access = signed ? await token() : undefined;
  return call(`/rest/v1/rpc/${name}`, { method: "POST", body: JSON.stringify(body) }, access);
}

export async function isAdmin(): Promise<boolean> {
  if (!connected || !readSession()) return false;
  return rpc("is_admin").then((v) => v === true).catch(() => false);
}

export const admin = {
  places: () => rpc("admin_places"),
  savePlace: (id: string | null, p: object) => rpc("admin_save_place", { p_id: id, p }),
  setStatus: (id: string, status: string) => rpc("admin_set_status", { p_id: id, p_status: status }),
  removeCard: (card: string) => rpc("admin_remove_card", { p_card: card }),
  restoreCard: (card: string) => rpc("admin_restore_card", { p_card: card }),
  deletePlace: (id: string) => rpc("admin_delete_place", { p_id: id }),
  saveEvent: (id: string, p: object) => rpc("admin_save_event", { p_id: id, p }),
  deleteEvent: (id: string) => rpc("admin_delete_event", { p_id: id }),
  setSetting: (key: string, value: number) => rpc("admin_set_setting", { p_key: key, p_value: value }),
  setGemini: (key: string | null, model: string) => rpc("admin_set_gemini", { p_key: key, p_model: model }),
};

export type Role = "owner" | "admin" | "moderator";
export type Permission = "content.review" | "content.edit" | "content.delete" | "reports.handle" | "users.block"
  | "team.moderators" | "stats.read" | "settings.app" | "team.admins" | "team.permissions" | "audit.read" | "settings.ai";
export interface StaffAccess { role: Role | null; permissions: Permission[] }
const allPermissions: Permission[] = ["content.review", "content.edit", "content.delete", "reports.handle", "users.block",
  "team.moderators", "stats.read", "settings.app", "team.admins", "team.permissions", "audit.read", "settings.ai"];

/** Роль и права. До обновления 11 на сервере администратор равен владельцу. */
export async function myAccess(): Promise<StaffAccess> {
  if (!connected || !readSession()) return { role: null, permissions: [] };
  try {
    const access = await rpc("my_access");
    return { role: access?.role ?? null, permissions: access?.permissions ?? [] };
  } catch (e) {
    if (!(e instanceof ApiError && e.code === "not_ready")) throw e;
    return (await isAdmin()) ? { role: "owner", permissions: allPermissions.filter((p) => !p.startsWith("team.") && p !== "audit.read" && p !== "stats.read") } : { role: null, permissions: [] };
  }
}

export interface TeamMember { login: string; role: Role | "user"; blocked: boolean; me: boolean; joined: string; last_seen?: string; added_by?: string }
export interface AuditEntry { id: number; at: string; actor_login?: string; actor_role?: string; action: string; target_kind?: string; target_id?: string; target_name?: string; details?: Record<string, unknown>; result: string }
export interface StaffNote { login?: string; role?: string; body: string; at: string }
export const team = {
  list: (search = ""): Promise<TeamMember[]> => rpc("team_list", { p_search: search }),
  setRole: (login: string, role: Role | "user") => rpc("team_set_role", { p_login: login, p_role: role }),
  matrix: (): Promise<{ permissions: { code: Permission; owner_only: boolean }[]; admin: Permission[]; moderator: Permission[] }> => rpc("role_matrix"),
  setPermission: (role: "admin" | "moderator", perm: Permission, on: boolean) => rpc("set_role_permission", { p_role: role, p_perm: perm, p_on: on }),
  audit: (before?: number): Promise<AuditEntry[]> => rpc("admin_audit", { p_before: before ?? null, p_limit: 50 }),
  stats: (): Promise<Record<string, number>> => rpc("admin_stats"),
  notes: (kind: string, item: string): Promise<StaffNote[]> => rpc("staff_notes", { p_kind: kind, p_item: item }),
  addNote: (kind: string, item: string, body: string) => rpc("add_staff_note", { p_kind: kind, p_item: item, p_body: body }),
  checkCard: (card: string, ok: boolean) => rpc("admin_check_card", { p_card: card, p_ok: ok }),
};

/** Когда команда проверила карточку: { id: дата }. До обновления базы пусто. */
export const cardChecks = async (): Promise<Record<string, string>> =>
  connected ? open("card_checks").catch(() => ({})) : {};

export const geminiStatus = (): Promise<{ enabled: boolean; model: string }> => rpc("gemini_status", {}, false);

export interface AiCard { id: string; name: string; type: string; about?: string; tags?: string[] }
/** Ключ Gemini остаётся на сервере: сюда приходит только выбор. */
export async function aiRecommend(query: string, cards: AiCard[], lang: string): Promise<{ id: string; reason: string }[]> {
  if (!connected) return [];
  const answer = await call("/rest/v1/rpc/ai_recommend", {
    method: "POST", body: JSON.stringify({ p_query: query.slice(0, 200), p_cards: cards.slice(0, 40), p_lang: lang }),
  });
  return answer?.picks ?? [];
}

/** Пропуск, если человек вошёл: так он видит и закрытые события. */
const maybeToken = () => (readSession() ? token().catch(() => undefined) : Promise.resolve(undefined));
const read = async (path: string) => call(path, {}, await maybeToken());

/** Строка события для администратора: автор может быть другим. */
export async function eventRow(id: string): Promise<any> {
  const rows = await read(`/rest/v1/events?select=*&id=eq.${encodeURIComponent(id)}`);
  if (!rows.length) throw new ApiError("not_found");
  return rows[0];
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
  contact?: string | null; visibility?: "public" | "private";
}

export async function publishedEvents(): Promise<EventItem[]> {
  if (!connected) return [];
  // Ивент считается идущим ещё 6 часов после начала.
  const since = new Date(Date.now() - 6 * 3600_000).toISOString();
  return read(`/rest/v1/events?select=*&status=eq.published&starts_at=gte.${since}&order=starts_at&limit=200`);
}

/** Прошедшие события, самые свежие первыми. */
export async function pastEvents(): Promise<EventItem[]> {
  if (!connected) return [];
  const now = new Date(Date.now() - 6 * 3600_000).toISOString();
  return read(`/rest/v1/events?select=*&status=eq.published&starts_at=lt.${now}&order=starts_at.desc&limit=30`);
}

export async function newEventsSince(iso: string): Promise<EventItem[]> {
  if (!connected) return [];
  return read(`/rest/v1/events?select=*&status=eq.published&published_at=gt.${encodeURIComponent(iso)}&order=published_at&limit=20`);
}

export interface NewPlace {
  name: string; category: Category; place_type?: string; address?: string; lat?: number; lng?: number;
  phone?: string; instagram?: string; telegram?: string; tiktok?: string; whatsapp?: string; website?: string;
  description?: string; photo?: string; replaces?: string;
  action?: "delete"; clear_photo?: boolean;
}
export interface NewEvent {
  title: string; starts_at: string; place_name: string; description?: string; lat?: number; lng?: number; photo?: string;
  contact?: string; visibility?: "private";
}

export async function submit(table: "places", row: NewPlace): Promise<void>;
export async function submit(table: "events", row: NewEvent): Promise<void>;
export async function submit(table: string, row: object) {
  await call(`/rest/v1/${table}`, { method: "POST", body: JSON.stringify(row), headers: { Prefer: "return=minimal" } }, await token());
}

export type Checked = "published" | "flagged" | "pending";
/** Нейросеть на сервере решает, показать ли новое место на карте сразу. */
export async function aiCheck(id: string): Promise<Checked> {
  try {
    const result = await rpc("ai_check_place", { p_id: id });
    return result?.status === "published" ? "published" : result?.ai === "rejected" ? "flagged" : "pending";
  } catch {
    // Заявка уже сохранена: без проверки её подтвердят жители.
    return "pending";
  }
}

/** Новое место: сохраняет и сразу отдаёт на проверку нейросети. */
export async function submitPlace(row: NewPlace): Promise<Checked> {
  const access = await token();
  const send = (body: NewPlace) => call("/rest/v1/places?select=id", {
    method: "POST", body: JSON.stringify(body), headers: { Prefer: "return=representation" },
  }, access);
  // База ещё без migration_10: заявка уходит без типа места.
  const saved = await send(row).catch((e) => {
    if (!(e instanceof ApiError && e.code === "not_ready" && row.place_type)) throw e;
    return send({ ...row, place_type: undefined });
  });
  return row.replaces || row.action ? "pending" : aiCheck(saved[0].id);
}

export interface ReviewItem {
  kind: "place" | "event"; id: string; title: string; data: any;
  mine: boolean; my_vote: boolean | null; approvals: number; rejections: number;
}

export async function reviewQueue(): Promise<{ approvals_needed: number; rejections_needed?: number; items: ReviewItem[] }> {
  // Смотреть очередь можно и без входа; голосовать — нет.
  const access = readSession() ? await token().catch(() => undefined) : undefined;
  return call("/rest/v1/rpc/review_queue", { method: "POST", body: "{}" }, access);
}

export async function vote(item: ReviewItem, approve: boolean): Promise<{ status: string; approvals: number }> {
  return call("/rest/v1/rpc/cast_vote", {
    method: "POST", body: JSON.stringify({ p_kind: item.kind, p_item: item.id, p_approve: approve }),
  }, await token());
}

/** Новое событие; возвращает его номер, чтобы сразу пригласить людей. */
export async function submitEvent(row: NewEvent): Promise<string> {
  const saved = await call("/rest/v1/events?select=id", {
    method: "POST", body: JSON.stringify(row), headers: { Prefer: "return=representation" },
  }, await token());
  return saved[0].id;
}

// ---------- участие и приглашения ----------
export interface EventStat { id: string; count: number; going: boolean }
export async function eventStats(ids: string[]): Promise<Map<string, EventStat>> {
  if (!connected || !ids.length) return new Map();
  const list: EventStat[] = await call("/rest/v1/rpc/event_stats", { method: "POST", body: JSON.stringify({ p_ids: ids }) }, await maybeToken());
  return new Map(list.map((s) => [s.id, s]));
}
export const joinEvent = (id: string, going: boolean): Promise<{ count: number; going: boolean }> => rpc("join_event", { p_id: id, p_going: going });
export interface Access { code: string; logins: string[]; unknown?: string[] }
export const eventAccess = (id: string): Promise<Access> => rpc("event_access", { p_id: id });
export const setInvites = (id: string, logins: string[]): Promise<Access> => rpc("set_event_invites", { p_id: id, p_logins: logins });
export const joinByCode = (code: string): Promise<string> => rpc("join_by_code", { p_code: code });

// ---------- отзывы и фото ----------
export interface UserReview { id: string; login: string; stars: number; text: string | null; date: string; mine: boolean }
export interface PlacePhoto { id: string; path: string; status: string; mine: boolean }
export async function placeExtra(card: string): Promise<{ reviews: UserReview[]; photos: PlacePhoto[] }> {
  return call("/rest/v1/rpc/place_extra", { method: "POST", body: JSON.stringify({ p_card: card }) }, await maybeToken());
}
/** Средняя оценка и число отзывов по карточкам. */
export async function ratings(): Promise<Record<string, [number, number]>> {
  if (!connected) return {};
  return call("/rest/v1/rpc/ratings", { method: "POST", body: "{}" });
}
export const saveReview = (card: string, stars: number, text: string) => rpc("save_review", { p_card: card, p_stars: stars, p_text: text });
export const deleteReview = (id: string) => rpc("delete_review", { p_id: id });
export const addPlacePhoto = async (card: string, file: File): Promise<string> => rpc("add_place_photo", { p_card: card, p_path: await uploadPhoto(file) });
export const deletePlacePhoto = (id: string) => rpc("delete_place_photo", { p_id: id });

export interface PhotoItem {
  id: string; card: string; path: string; mine?: boolean; my_vote?: boolean | null;
  approvals: number; rejections: number; flagged?: boolean;
}
export async function photoQueue(): Promise<{ approvals_needed: number; rejections_needed: number; waiting?: number; items: PhotoItem[] }> {
  return call("/rest/v1/rpc/photo_queue", { method: "POST", body: "{}" }, await maybeToken());
}
export const votePhoto = (id: string, approve: boolean): Promise<{ status: string }> => rpc("vote_photo", { p_id: id, p_approve: approve });
export const adminPhotos = (): Promise<PhotoItem[]> => rpc("admin_photos");
export const adminSetPhoto = (id: string, status: "published" | "rejected") => rpc("admin_set_photo", { p_id: id, p_status: status });

// ---------- история мест ----------
export interface HistoryItem {
  id: string; card: string; text: string; path: string | null; date: string;
  verified: boolean; hidden: boolean; login: string | null; mine: boolean;
  my_vote: boolean | null; approvals: number; rejections: number;
}
export interface HistoryList { approvals_needed: number; rejections_needed: number; items: HistoryItem[] }
const open = async (name: string, body: object = {}) =>
  call(`/rest/v1/rpc/${name}`, { method: "POST", body: JSON.stringify(body) }, await maybeToken());
export const historyList = (card: string): Promise<HistoryList> => open("history_list", { p_card: card });
export const historyQueue = (): Promise<HistoryList> => open("history_queue");
export const historyFeed = async (): Promise<HistoryItem[]> => (connected ? open("history_feed") : []);
/** Свежие опубликованные фото мест. */
export const photoFeed = async (): Promise<{ card: string; path: string; date: string }[]> => (connected ? open("photo_feed") : []);
/** Какие карточки с фото жителей и со свежей историей: для фильтров. */
export const cardMarks = async (): Promise<{ photos: string[]; news: string[] }> =>
  connected ? open("card_marks") : { photos: [], news: [] };
export async function addHistory(card: string, text: string, file?: File): Promise<{ hidden: boolean }> {
  const id = await rpc("add_history", { p_card: card, p_text: text, p_path: file ? await uploadPhoto(file) : null });
  // Запись уже сохранена: сбой проверки нейросетью не мешает.
  return rpc("ai_check_history", { p_id: id }).catch(() => ({ hidden: false }));
}
export const deleteHistory = (id: string) => rpc("delete_history", { p_id: id });
export const voteHistory = (id: string, approve: boolean): Promise<{ status: string }> => rpc("vote_history", { p_id: id, p_approve: approve });
export const adminHistory = (): Promise<HistoryItem[]> => rpc("admin_history");
export const adminSetHistory = (id: string, ok: boolean) => rpc("admin_set_history", { p_id: id, p_ok: ok });

export const appConfig = (): Promise<{ min_build: number }> => open("app_config");

/** Номер сборки последнего выпуска приложения из метки v1.0.N. */
export async function latestBuild(): Promise<number | null> {
  try {
    const response = await fetch("https://api.github.com/repos/stz-dev/khujand-digital/releases/latest");
    const match = response.ok && /^v?\d+\.\d+\.(\d+)$/.exec((await response.json()).tag_name);
    return match ? Number(match[1]) : null;
  } catch { return null; }
}

/** Свои заявки на места и свои события, свежие первыми. */
export async function myItems(table: "places" | "events"): Promise<any[]> {
  const access = await token();
  return call(`/rest/v1/${table}?select=*&author=eq.${myId()}&order=created_at.desc&limit=50`, {}, access);
}

/** Сколько заявок, фото и историй ждут проверки (своих и уже отмеченных не считаем). */
export async function waitingCount(): Promise<number> {
  const waits = (list: { mine?: boolean; my_vote?: boolean | null }[]) => list.filter((i) => !i.mine && i.my_vote == null).length;
  const [places, photos, history] = await Promise.all([
    reviewQueue().then((q) => waits(q.items)).catch(() => 0),
    // Гостю сами снимки не отдаются, только их число.
    photoQueue().then((q) => (currentUser() ? waits(q.items) : q.waiting ?? 0)).catch(() => 0),
    historyQueue().then((q) => waits(q.items)).catch(() => 0),
  ]);
  return places + photos + history;
}

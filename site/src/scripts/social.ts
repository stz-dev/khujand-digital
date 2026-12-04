// Социальные сети места. Ссылки собираются только из проверенных значений.
import type { Place } from "./search.ts";

/** Имя страницы из того, что вставил человек: имя, @имя или ссылка на неё. */
export function socialName(value: string): string {
  const text = value.trim();
  const found = /^(?:https?:\/\/)?(?:www\.|m\.)?(?:instagram\.com|tiktok\.com|t\.me|telegram\.me)\/@?([A-Za-z0-9._]+)\/?(?:\?.*)?$/i.exec(text);
  return found?.[1] ?? text;
}

export function socialLinks(p: Place): [label: string, href: string][] {
  const name = (value: string | undefined, pattern: RegExp) => {
    const text = value?.replace(/^@/, "");
    return text && pattern.test(text) ? text : undefined;
  };
  const instagram = name(p.instagram, /^[A-Za-z0-9._]{1,30}$/);
  const telegram = name(p.telegram, /^[A-Za-z0-9_]{4,32}$/);
  const tiktok = name(p.tiktok, /^[A-Za-z0-9._]{2,24}$/);
  const whatsapp = p.whatsapp?.replace(/\D/g, "");
  const list: ([string, string] | false)[] = [
    !!instagram && ["Instagram", `https://www.instagram.com/${instagram}/`],
    !!telegram && ["Telegram", `https://t.me/${telegram}`],
    !!tiktok && ["TikTok", `https://www.tiktok.com/@${tiktok}`],
    !!whatsapp && whatsapp.length >= 5 && ["WhatsApp", `https://wa.me/${whatsapp}`],
    !!p.website && /^https?:\/\/[^\s<>"]+$/.test(p.website) && ["Сайт", p.website],
  ];
  return list.filter((x): x is [string, string] => !!x);
}

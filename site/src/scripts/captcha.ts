// Капча Cloudflare Turnstile. Без ключа сайта (config/public.json) выключена.
// Токен проверяет Supabase: здесь он только получается.

const siteKey: string = import.meta.env.PUBLIC_TURNSTILE_SITE_KEY ?? "";
export const captchaOn = !!siteKey;

export interface Captcha {
  /** Пропуск для одного запроса; undefined, пока проверка не пройдена. */
  token(): string | undefined;
  /** Пропуск одноразовый: после каждого запроса нужен новый. */
  reset(): void;
}

let loading: Promise<any> | undefined;
function library(): Promise<any> {
  loading ??= new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = "https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit";
    script.onload = () => resolve((window as any).turnstile);
    script.onerror = () => { loading = undefined; script.remove(); reject(new Error("captcha")); };
    document.head.append(script);
  });
  return loading;
}

export function captcha(box: HTMLElement, onToken?: (token: string) => void, onFail?: () => void): Captcha {
  let value: string | undefined;
  let id: string | undefined;
  let api: any;
  if (captchaOn) {
    library().then((turnstile) => {
      api = turnstile;
      id = turnstile.render(box, {
        sitekey: siteKey,
        theme: document.documentElement.dataset.theme === "dark" ? "dark" : "light",
        callback: (token: string) => { value = token; onToken?.(token); },
        "expired-callback": () => (value = undefined),
        "error-callback": () => { value = undefined; onFail?.(); },
      });
    }).catch(() => {
      box.textContent = "Не загрузилась проверка «я не робот». Обновите страницу.";
      onFail?.();
    });
  }
  return {
    token: () => value,
    reset() { value = undefined; if (id !== undefined) api.reset(id); },
  };
}

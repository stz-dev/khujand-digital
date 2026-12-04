// Отзывы со звёздами и фото жителей на странице места.
import { addPlacePhoto, connected, currentUser, deletePlacePhoto, deleteReview, errorText, isAdmin, photoUrl, placeExtra, saveReview, type PlacePhoto, type UserReview } from "./api.ts";
import { openReport, reportButton } from "./report.ts";
import { formatDate, h, link, stars, toast } from "./ui.ts";

export const maxPhotosAtOnce = 4;
export const average = (list: { stars: number }[]) => list.reduce((s, r) => s + r.stars, 0) / (list.length || 1);

/** Снимок во весь экран; закрывается нажатием или клавишей Esc. */
export function view(src: string, report?: string) {
  const dialog = h("dialog", { class: "viewer", "aria-label": "Фото" }, h("img", { src, alt: "Фото" }),
    !!report && h("button", { class: "button button--small viewer__report", type: "button", onclick: () => openReport("photo", report!) }, "⚑ Пожаловаться"));
  dialog.addEventListener("click", () => dialog.close());
  dialog.addEventListener("close", () => dialog.remove());
  document.body.append(dialog);
  dialog.showModal();
}

const loginLink = () => link(`account/?next=${encodeURIComponent(location.pathname + location.search)}`);

export async function community(box: HTMLElement, card: string) {
  if (!connected) return;
  const admin = await isAdmin();

  async function load() {
    let data: { reviews: UserReview[]; photos: PlacePhoto[] };
    try { data = await placeExtra(card); }
    catch { box.replaceChildren(h("p", { class: "muted" }, "Отзывы и фото пока недоступны.")); return; }
    box.replaceChildren(...photos(data.photos), ...reviews(data.reviews));
  }

  /** Действие с сервером: ошибка показывается, список обновляется. */
  async function act(work: () => Promise<unknown>, done: string) {
    try { await work(); toast(done); await load(); }
    catch (e) { toast(errorText(e)); }
  }

  function photos(list: PlacePhoto[]): HTMLElement[] {
    const shots = list.map((f) => {
      const src = photoUrl(f.path)!;
      return h("figure", { class: "shot" },
        h("img", { src, alt: "Фото места", loading: "lazy", onclick: () => view(src, f.mine ? undefined : f.id) }),
        f.status === "pending" && h("span", {}, "Ждёт проверки"),
        (f.mine || admin) && h("button", { type: "button", "aria-label": "Удалить фото", onclick: () => {
          if (confirm("Удалить это фото?")) act(() => deletePlacePhoto(f.id), "Фото удалено.");
        } }, "✕"));
    });
    const input = h("input", { type: "file", accept: "image/jpeg,image/png,image/webp", multiple: true, hidden: true });
    const add = h("button", { class: "button button--small button--ghost", type: "button", onclick: () => {
      if (!currentUser()) { location.href = loginLink(); return; }
      input.click();
    } }, "📷 Добавить фото");
    input.addEventListener("change", async () => {
      const files = [...(input.files ?? [])].slice(0, maxPhotosAtOnce);
      if (!files.length) return;
      add.disabled = true;
      add.textContent = "Загружаем…";
      let state = "";
      try { for (const file of files) state = await addPlacePhoto(card, file); toast(state === "published" ? "Фото добавлено." : "Фото отправлено на проверку жителям."); }
      catch (e) { toast(errorText(e)); }
      await load();
    });
    return [
      h("h3", {}, "Фото жителей"),
      shots.length ? h("div", { class: "gallery" }, ...shots) : h("span", { class: "muted" }, "Пока нет фото."),
      h("div", { class: "row" }, add, input, h("span", { class: "muted small" }, "До 4 за раз. Только свои снимки: их проверят жители.")),
    ];
  }

  function reviews(list: UserReview[]): HTMLElement[] {
    const mine = list.find((r) => r.mine);
    const choice = h("fieldset", { class: "stars-input" },
      h("legend", { class: "visually" }, "Ваша оценка"),
      // Звёзды идут в обратном порядке: так подсветка работает без скриптов.
      ...[5, 4, 3, 2, 1].flatMap((n) => [
        h("input", { type: "radio", name: "stars", id: `star-${n}`, value: n, checked: mine?.stars === n }),
        h("label", { for: `star-${n}`, title: `${n} из 5` }, "★"),
      ]));
    const text = h("textarea", { class: "field", rows: 3, maxlength: 500, placeholder: "Что понравилось, а что нет (по желанию)", "aria-label": "Текст отзыва" });
    text.value = mine?.text ?? "";
    const send = h("button", { class: "button button--small", type: "submit" }, mine ? "Обновить отзыв" : "Оставить отзыв");
    const form = h("form", { class: "panel stack review" }, h("strong", {}, "Ваша оценка"), choice, text, h("div", {}, send));
    form.addEventListener("submit", (e) => {
      e.preventDefault();
      const value = Number(form.querySelector<HTMLInputElement>("input[name=stars]:checked")?.value);
      if (!value) { toast("Выберите число звёзд."); return; }
      send.disabled = true;
      act(() => saveReview(card, value, text.value.trim()), "Спасибо за отзыв!").finally(() => (send.disabled = false));
    });
    return [
      h("h3", {}, "Отзывы"),
      list.length
        ? h("p", { class: "score" }, `${stars(average(list))} ${average(list).toFixed(1)} · отзывов: ${list.length}`)
        : h("span", { class: "muted" }, "Пока нет отзывов. Будьте первым."),
      currentUser() ? form : h("p", { class: "panel" }, "Чтобы оценить место, ", h("a", { href: loginLink() }, "войдите или создайте аккаунт"), "."),
      ...list.map((r) => h("div", { class: "panel stack review" },
        h("div", { class: "row" }, h("strong", { "data-no-i18n": true }, r.login), h("span", { class: "score", "aria-label": `${r.stars} из 5` }, stars(r.stars)), h("span", { class: "muted" }, formatDate(r.date))),
        r.text && h("span", { "data-no-i18n": true }, r.text),
        h("div", { class: "row" },
          (r.mine || admin) && h("button", { class: "button button--small button--ghost", type: "button", onclick: () => {
            if (confirm("Удалить этот отзыв?")) act(() => deleteReview(r.id), "Отзыв удалён.");
          } }, "Удалить"),
          !r.mine && reportButton("review", r.id)))),
    ];
  }

  await load();
}

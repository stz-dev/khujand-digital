import type { Place } from "./search.ts";

/** Подпись карточки жителя, у которой тип не выбран. */
export const residentLabel = "Добавлено жителем";

type Change = Place & { replaces?: string; clearPhoto?: boolean };

/**
 * Одобренная правка заменяет прежнюю карточку и сохраняет её ссылку,
 * иллюстрацию и слова поиска. Новые заявки встают в начало.
 * Скрытые карточки (удалённые) не показываются.
 */
export function merge(base: Place[], users: Change[], hidden: string[] = []): Place[] {
  const result = [...base];
  const added: Place[] = [];
  for (const { replaces, clearPhoto, ...user } of users) {
    const inBase = replaces ? result.findIndex((p) => p.id === replaces) : -1;
    const inAdded = replaces ? added.findIndex((p) => p.id === replaces) : -1;
    const list = inBase >= 0 ? result : added;
    const at = inBase >= 0 ? inBase : inAdded;
    if (at < 0) {
      // Правка карточки, которой уже нет, самостоятельной не становится.
      if (!replaces) added.push(user);
      continue;
    }
    const old = list[at];
    const changed = Object.fromEntries(Object.entries(user).filter(([, v]) => v !== undefined));
    list[at] = {
      ...old, ...changed, id: old.id, isDemo: false,
      photo: clearPhoto ? undefined : (user.photo ?? old.photo),
      photoPath: clearPhoto ? undefined : (user.photoPath ?? old.photoPath),
      // Выбранный жителем тип важнее прежнего.
      typeLabel: old.category === user.category && user.typeLabel === residentLabel ? old.typeLabel : user.typeLabel,
      addressNote: user.address && user.address !== old.address ? undefined : old.addressNote,
      phoneNote: user.phone && user.phone !== old.phone ? undefined : old.phoneNote,
      checkedAt: undefined,
    };
  }
  const gone = new Set(hidden);
  return [...added, ...result].filter((p) => !gone.has(p.id));
}

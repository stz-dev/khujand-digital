import type { Place } from "./search.ts";

/**
 * Одобренная правка заменяет прежнюю карточку и сохраняет её ссылку,
 * иллюстрацию и слова поиска. Новые заявки встают в начало.
 */
export function merge(base: Place[], users: (Place & { replaces?: string })[]): Place[] {
  const result = [...base];
  const added: Place[] = [];
  for (const { replaces, ...user } of users) {
    const inBase = replaces ? result.findIndex((p) => p.id === replaces) : -1;
    const inAdded = replaces ? added.findIndex((p) => p.id === replaces) : -1;
    const list = inBase >= 0 ? result : added;
    const at = inBase >= 0 ? inBase : inAdded;
    if (at < 0) { added.push(user); continue; }
    const old = list[at];
    const changed = Object.fromEntries(Object.entries(user).filter(([, v]) => v !== undefined));
    list[at] = {
      ...old, ...changed, id: old.id, isDemo: false,
      typeLabel: old.category === user.category ? old.typeLabel : user.typeLabel,
      addressNote: user.address && user.address !== old.address ? undefined : old.addressNote,
      phoneNote: user.phone && user.phone !== old.phone ? undefined : old.phoneNote,
      checkedAt: undefined,
    };
  }
  return [...added, ...result];
}

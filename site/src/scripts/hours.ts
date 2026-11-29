// Разбор поля opening_hours из OpenStreetMap (простые формы записи).
const days = ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"];

function minutes(hour: string, minute: string, half?: string): number {
  let h = Number(hour);
  if (half) h = (h % 12) + (half === "PM" ? 12 : 0);
  return h * 60 + Number(minute);
}

/** true или false; undefined — запись непонятна. day: 0 = понедельник. */
export function openAt(spec: string, day: number, minute: number): boolean | undefined {
  if (spec.trim() === "24/7") return true;
  let result = false;
  let understood = false;
  for (const rule of spec.split(";").map((r) => r.trim()).filter(Boolean)) {
    const match = rule.match(/^((?:(?:Mo|Tu|We|Th|Fr|Sa|Su|PH)(?:\s*-\s*(?:Mo|Tu|We|Th|Fr|Sa|Su))?\s*,?\s*)*)(.*)$/)!;
    const [, dayPart, timePart] = match;
    const items = dayPart.split(",").map((d) => d.trim()).filter(Boolean);
    const weekdays = items.filter((d) => d !== "PH");
    if (items.length && !weekdays.length) continue; // правило только о праздниках
    const applies = !weekdays.length || weekdays.some((item) => {
      const [from, to = from] = item.split("-").map((d) => days.indexOf(d.trim()));
      return from <= to ? day >= from && day <= to : day >= from || day <= to;
    });
    const times = timePart.trim();
    let open = false;
    if (!/^(off|closed)$/i.test(times)) {
      for (const range of times.split(",")) {
        const t = range.trim().match(/^(\d{1,2}):(\d\d)\s*(AM|PM)?\s*-\s*(\d{1,2}):(\d\d)\s*(AM|PM)?$/);
        if (!t) return undefined;
        const start = minutes(t[1], t[2], t[3]);
        const end = minutes(t[4], t[5], t[6]);
        open ||= end <= start ? minute >= start || minute < end : minute >= start && minute < end;
      }
    }
    understood = true;
    if (applies) result = open;
  }
  return understood ? result : undefined;
}

const DAY_MS: number = 24 * 60 * 60 * 1000;
const WEEK_NAMES: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

function pad(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

export function dayKey(time: number): string {
  const d = new Date(time);
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

/** 以 now 所在日期为准，往前数 offset 天的正午（用正午避免夏令时跨日） */
export function daysAgo(now: number, offset: number): number {
  const d = new Date(now);
  return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 12).getTime() - offset * DAY_MS;
}

export function weekName(time: number): string {
  return WEEK_NAMES[new Date(time).getDay()];
}

export function monthDay(time: number): string {
  const d = new Date(time);
  return `${d.getMonth() + 1} 月 ${d.getDate()} 日`;
}

export function clock(time: number): string {
  const d = new Date(time);
  return `${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function minuteOfDay(time: number): number {
  const d = new Date(time);
  return d.getHours() * 60 + d.getMinutes();
}

export function minuteText(minute: number): string {
  return `${pad(Math.floor(minute / 60))}:${pad(minute % 60)}`;
}

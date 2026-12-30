import { Plan } from '../model/Models';
import { dayKey, daysAgo } from './TimeUtil';

/** 两个计划相隔不足这个分钟数时提示冲突 */
export const PLAN_GAP_MINUTES: number = 15;

/** 判断某一分钟是否落在安静时段内，支持跨零点（如 21:00 到次日 07:00） */
export function inQuietHours(minute: number, start: number, end: number): boolean {
  if (start === end) {
    return false;
  }
  if (start < end) {
    return minute >= start && minute < end;
  }
  return minute >= start || minute < end;
}

export function sortPlans(plans: Plan[]): Plan[] {
  return plans.slice().sort((a: Plan, b: Plan) => a.minute - b.minute);
}

/** 返回冲突说明；没有冲突时返回空字符串 */
export function planConflict(plan: Plan, all: Plan[], quietOn: boolean, quietStart: number, quietEnd: number): string {
  if (!plan.enabled) {
    return '';
  }
  const near = all.find((p: Plan) => {
    const gap = Math.abs(p.minute - plan.minute);
    return p.id !== plan.id && p.enabled && Math.min(gap, 1440 - gap) < PLAN_GAP_MINUTES;
  });
  if (near) {
    return `与“${near.title}”相隔不足 ${PLAN_GAP_MINUTES} 分钟`;
  }
  if (quietOn && inQuietHours(plan.minute, quietStart, quietEnd)) {
    return '在安静时段内';
  }
  return '';
}

/** 连续打卡天数。今天还没打卡时，从昨天往前数 */
export function streak(days: string[], now: number): number {
  let offset = days.includes(dayKey(now)) ? 0 : 1;
  let count = 0;
  while (days.includes(dayKey(daysAgo(now, offset)))) {
    count++;
    offset++;
  }
  return count;
}

export function validPhone(phone: string): boolean {
  return /^\+?\d{3,15}$/.test(phone);
}

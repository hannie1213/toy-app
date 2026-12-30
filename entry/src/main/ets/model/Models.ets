// 数据模型。全部用只读接口：要修改时创建新对象替换，便于界面刷新和持久化。

export interface Habit {
  readonly id: string;
  readonly name: string;
  /** 最近一次完成的日期（YYYY-MM-DD），等于今天即为今日已完成 */
  readonly doneDate: string;
}

export interface ToyEvent {
  readonly id: string;
  readonly time: number;
  readonly title: string;
  readonly detail: string;
}

export interface Plan {
  readonly id: string;
  readonly title: string;
  readonly note: string;
  /** 从 0 点起的分钟数 */
  readonly minute: number;
  readonly enabled: boolean;
}

export interface Contact {
  readonly id: string;
  readonly name: string;
  readonly phone: string;
}

export interface GuardRules {
  readonly safeZoneOn: boolean;
  readonly safeZoneName: string;
  readonly safeZoneRadius: number;
  readonly contentLevel: string;
  readonly dailyLimit: number;
  readonly quietOn: boolean;
  readonly quietStart: number;
  readonly quietEnd: number;
}

export interface Snapshot {
  readonly themeId: string;
  readonly demo: boolean;
  readonly toyName: string;
  readonly volume: number;
  readonly light: number;
  readonly habits: Habit[];
  readonly checkinDays: string[];
  readonly events: ToyEvent[];
  readonly plans: Plan[];
  readonly contacts: Contact[];
  readonly rules: GuardRules;
}

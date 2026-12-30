import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppTheme, findTheme } from '../common/Theme';
import { sortPlans, streak } from '../common/Rules';
import { dayKey } from '../common/TimeUtil';
import { Contact, GuardRules, Habit, Plan, Snapshot, ToyEvent } from '../model/Models';
import { DemoLink, OfflineLink, SendResult, ToyCommand, ToyLink } from './ToyLink';

const TAG: string = 'AppStore';
const FILE_NAME: string = 'toy_app';
const DATA_KEY: string = 'snapshot';
const MAX_EVENTS: number = 200;
const MAX_DAYS: number = 366;

const DEFAULT_HABITS: Habit[] = [
  { id: 'water', name: '喝水', doneDate: '' },
  { id: 'tidy', name: '收玩具', doneDate: '' },
  { id: 'night', name: '说晚安', doneDate: '' }
];

const DEFAULT_PLANS: Plan[] = [
  { id: 'wake', title: '起床问候', note: '叫醒并说早安', minute: 450, enabled: true },
  { id: 'school', title: '放学陪伴', note: '聊聊今天的事', minute: 990, enabled: true },
  { id: 'read', title: '亲子共读', note: '《月亮的味道》', minute: 1170, enabled: true }
];

const DEFAULT_RULES: GuardRules = {
  safeZoneOn: true,
  safeZoneName: '家',
  safeZoneRadius: 300,
  contentLevel: '3–6 岁',
  dailyLimit: 45,
  quietOn: true,
  quietStart: 1260,
  quietEnd: 420
};

@ObservedV2
export class AppStore {
  private static instance: AppStore | undefined = undefined;
  private context: common.UIAbilityContext | undefined = undefined;
  private prefs: preferences.Preferences | undefined = undefined;
  private seq: number = 0;

  @Trace theme: AppTheme = findTheme('sun');
  @Trace demo: boolean = true;
  @Trace toyName: string = '暖暖';
  @Trace volume: number = 60;
  @Trace light: number = 40;
  @Trace habits: Habit[] = DEFAULT_HABITS;
  @Trace checkinDays: string[] = [];
  @Trace events: ToyEvent[] = [];
  @Trace plans: Plan[] = DEFAULT_PLANS;
  @Trace contacts: Contact[] = [];
  @Trace rules: GuardRules = DEFAULT_RULES;
  /** 当前时间，回到前台时刷新，跨天后“今日”数据随之更新 */
  @Trace now: number = Date.now();

  static get(): AppStore {
    if (!AppStore.instance) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
  }

  init(context: common.UIAbilityContext): void {
    this.context = context;
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: FILE_NAME });
      const raw = this.prefs.getSync(DATA_KEY, '') as string;
      if (raw.length > 0) {
        this.restore(JSON.parse(raw) as Snapshot);
      }
    } catch (err) {
      hilog.error(0, TAG, 'load failed: %{public}s', JSON.stringify(err));
    }
    this.applyColorMode();
  }

  private restore(s: Snapshot): void {
    this.theme = findTheme(s.themeId);
    this.demo = s.demo ?? true;
    this.toyName = s.toyName ?? '暖暖';
    this.volume = s.volume ?? 60;
    this.light = s.light ?? 40;
    this.habits = s.habits ?? DEFAULT_HABITS;
    this.checkinDays = s.checkinDays ?? [];
    this.events = s.events ?? [];
    this.plans = s.plans ?? DEFAULT_PLANS;
    this.contacts = s.contacts ?? [];
    this.rules = s.rules ?? DEFAULT_RULES;
  }

  private save(): void {
    if (!this.prefs) {
      return;
    }
    const s: Snapshot = {
      themeId: this.theme.id,
      demo: this.demo,
      toyName: this.toyName,
      volume: this.volume,
      light: this.light,
      habits: this.habits,
      checkinDays: this.checkinDays,
      events: this.events,
      plans: this.plans,
      contacts: this.contacts,
      rules: this.rules
    };
    try {
      this.prefs.putSync(DATA_KEY, JSON.stringify(s));
      this.prefs.flush().catch((err: Error) => {
        hilog.error(0, TAG, 'flush failed: %{public}s', err.message);
      });
    } catch (err) {
      hilog.error(0, TAG, 'save failed: %{public}s', JSON.stringify(err));
    }
  }

  private applyColorMode(): void {
    try {
      this.context?.getApplicationContext().setColorMode(this.theme.dark ?
        ConfigurationConstant.ColorMode.COLOR_MODE_DARK : ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch (err) {
      hilog.error(0, TAG, 'setColorMode failed: %{public}s', JSON.stringify(err));
    }
  }

  newId(): string {
    this.seq++;
    return `${Date.now()}_${this.seq}`;
  }

  refreshNow(): void {
    this.now = Date.now();
  }

  setTheme(id: string): void {
    this.theme = findTheme(id);
    this.applyColorMode();
    this.save();
  }

  setDemo(on: boolean): void {
    this.demo = on;
    this.save();
  }

  setToyName(name: string): void {
    this.toyName = name;
    this.save();
  }

  // ---------- 遥控 ----------

  private link(): ToyLink {
    return this.demo ? new DemoLink() : new OfflineLink();
  }

  /** 发送指令。只有成功时才更新本地状态和动态 */
  async send(command: ToyCommand, value: string, title: string): Promise<SendResult> {
    const result = await this.link().send(command, value);
    if (result.ok) {
      if (command === ToyCommand.VOLUME) {
        this.volume = Number(value);
      } else if (command === ToyCommand.LIGHT) {
        this.light = Number(value);
      }
      this.addEvent(title, this.demo ? '演示' : '已送达');
    }
    return result;
  }

  private addEvent(title: string, detail: string): void {
    this.refreshNow();
    const event: ToyEvent = { id: this.newId(), time: this.now, title: title, detail: detail };
    this.events = [event].concat(this.events).slice(0, MAX_EVENTS);
    this.save();
  }

  eventCount(day: string): number {
    return this.events.filter((e: ToyEvent) => dayKey(e.time) === day).length;
  }

  todayEvents(): ToyEvent[] {
    const today = dayKey(this.now);
    return this.events.filter((e: ToyEvent) => dayKey(e.time) === today);
  }

  // ---------- 好习惯 ----------

  habitDone(h: Habit): boolean {
    return h.doneDate === dayKey(this.now);
  }

  doneCount(): number {
    return this.habits.filter((h: Habit) => this.habitDone(h)).length;
  }

  streakDays(): number {
    return streak(this.checkinDays, this.now);
  }

  toggleHabit(id: string): void {
    this.refreshNow();
    const today = dayKey(this.now);
    this.habits = this.habits.map((h: Habit): Habit => {
      if (h.id !== id) {
        return h;
      }
      return { id: h.id, name: h.name, doneDate: h.doneDate === today ? '' : today };
    });
    this.syncCheckin();
  }

  addHabit(name: string): void {
    const habit: Habit = { id: this.newId(), name: name, doneDate: '' };
    this.habits = this.habits.concat([habit]);
    this.save();
  }

  removeHabit(id: string): void {
    this.habits = this.habits.filter((h: Habit) => h.id !== id);
    this.save();
  }

  /** 今天完成至少一项即算打卡 */
  private syncCheckin(): void {
    const today = dayKey(this.now);
    const others = this.checkinDays.filter((d: string) => d !== today);
    this.checkinDays = (this.doneCount() > 0 ? others.concat([today]) : others).slice(-MAX_DAYS);
    this.save();
  }

  // ---------- 陪伴计划 ----------

  savePlan(plan: Plan): void {
    const others = this.plans.filter((p: Plan) => p.id !== plan.id);
    this.plans = sortPlans(others.concat([plan]));
    this.save();
  }

  removePlan(id: string): void {
    this.plans = this.plans.filter((p: Plan) => p.id !== id);
    this.save();
  }

  // ---------- 守护规则 ----------

  setRules(rules: GuardRules): void {
    this.rules = rules;
    this.save();
  }

  addContact(name: string, phone: string): void {
    const contact: Contact = { id: this.newId(), name: name, phone: phone };
    this.contacts = this.contacts.concat([contact]);
    this.save();
  }

  removeContact(id: string): void {
    this.contacts = this.contacts.filter((c: Contact) => c.id !== id);
    this.save();
  }
}

import { dayKey, daysAgo, monthDay, weekName } from '../common/TimeUtil';
import { Habit } from '../model/Models';
import { AppStore } from '../service/AppStore';
import { Card, MainButton, Metric, PageTitle } from './Common';

interface DayBar {
  readonly label: string;
  readonly count: number;
}

const BAR_MAX_HEIGHT: number = 100;
const MAX_HABITS: number = 10;

@ComponentV2
export struct GrowthView {
  @Local store: AppStore = AppStore.get();
  @Local newHabit: string = '';

  private week(): DayBar[] {
    const bars: DayBar[] = [];
    for (let i = 6; i >= 0; i--) {
      const day = daysAgo(this.store.now, i);
      bars.push({ label: i === 0 ? '今日' : weekName(day), count: this.store.eventCount(dayKey(day)) });
    }
    return bars;
  }

  private weekTotal(): number {
    return this.week().reduce((sum: number, b: DayBar) => sum + b.count, 0);
  }

  private barHeight(count: number): number {
    const max = Math.max(1, ...this.week().map((b: DayBar) => b.count));
    return Math.max(4, count / max * BAR_MAX_HEIGHT);
  }

  private addHabit(): void {
    const name = this.newHabit.trim();
    if (name.length === 0) {
      return;
    }
    if (this.store.habits.length >= MAX_HABITS) {
      this.getUIContext().getPromptAction().showToast({ message: `最多 ${MAX_HABITS} 个习惯` });
      return;
    }
    this.store.addHabit(name);
    this.newHabit = '';
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        PageTitle({
          text: '成长周报',
          sub: `${monthDay(daysAgo(this.store.now, 6))} — ${monthDay(this.store.now)}`
        })

        Row({ space: 10 }) {
          Metric({ value: `${this.store.streakDays()} 天`, label: '连续打卡' })
          Metric({ value: `${this.weekTotal()} 次`, label: '近 7 天互动' })
        }
        .width('100%')

        Card({ heading: '今日好习惯', tag: `${this.store.doneCount()}/${this.store.habits.length} 已完成` }) {
          ForEach(this.store.habits, (h: Habit) => {
            Row({ space: 8 }) {
              Checkbox()
                .select(this.store.habitDone(h))
                .selectedColor(this.store.theme.ok)
                .hitTestBehavior(HitTestMode.None)
              Text(h.name)
                .fontSize(16)
                .fontColor(this.store.theme.text)
                .layoutWeight(1)
              Text('删除')
                .fontSize(13)
                .fontColor(this.store.theme.sub)
                .padding(8)
                .onClick(() => this.store.removeHabit(h.id))
            }
            .width('100%')
            .height(44)
            .onClick(() => this.store.toggleHabit(h.id))
          }, (h: Habit) => `${h.id}_${this.store.habitDone(h)}`)

          Row({ space: 10 }) {
            TextInput({ placeholder: '添加一个好习惯', text: this.newHabit })
              .layoutWeight(1)
              .maxLength(12)
              .fontColor(this.store.theme.text)
              .backgroundColor(this.store.theme.soft)
              .onChange((v: string) => {
                this.newHabit = v;
              })
              .onSubmit(() => this.addHabit())
            Column() {
              MainButton({ text: '添加', soft: true, tap: () => this.addHabit() })
            }
            .width(80)
          }
          .width('100%')
        }

        Card({ heading: '近 7 天互动次数', tag: this.store.demo ? '含演示操作' : '' }) {
          Row() {
            ForEach(this.week(), (b: DayBar) => {
              Column({ space: 6 }) {
                Text(`${b.count}`)
                  .fontSize(12)
                  .fontColor(this.store.theme.sub)
                Column()
                  .width(20)
                  .height(this.barHeight(b.count))
                  .borderRadius({ topLeft: 4, topRight: 4 })
                  .backgroundColor(b.count > 0 ? this.store.theme.primary : this.store.theme.line)
                Text(b.label)
                  .fontSize(12)
                  .fontColor(this.store.theme.sub)
              }
              .layoutWeight(1)
            }, (b: DayBar) => `${b.label}_${b.count}_${this.store.theme.id}`)
          }
          .width('100%')
          .height(BAR_MAX_HEIGHT + 50)
          .alignItems(VerticalAlign.Bottom)
        }

        Text('互动次数来自这台手机上的操作记录。陪伴时长和情绪需要玩偶或云端提供数据，目前没有显示。')
          .fontSize(13)
          .lineHeight(20)
          .fontColor(this.store.theme.sub)
      }
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }
}

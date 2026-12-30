import { planConflict } from '../common/Rules';
import { minuteOfDay, minuteText } from '../common/TimeUtil';
import { Plan } from '../model/Models';
import { AppStore } from '../service/AppStore';
import { Card, MainButton, PageTitle } from './Common';

interface Idea {
  readonly title: string;
  readonly note: string;
  readonly icon: string;
  readonly minute: number;
}

const IDEAS: Idea[] = [
  { title: '晚安故事', note: '睡前听一个故事', icon: '🌙', minute: 1230 },
  { title: '趣味猜谜', note: '一起猜谜语', icon: '🧩', minute: 1020 },
  { title: '英语启蒙', note: '适龄 3–6 岁', icon: '🔤', minute: 1050 },
  { title: '每日福签', note: '抽一张今天的福签', icon: '🧧', minute: 480 }
];

@ComponentV2
export struct PlanView {
  @Local store: AppStore = AppStore.get();
  @Local editing: boolean = false;
  @Local planId: string = '';
  @Local title: string = '';
  @Local note: string = '';
  @Local minute: number = 0;
  @Local planOn: boolean = true;
  /** 打开编辑面板时的时间，只用来初始化时间选择器 */
  private pickerStart: Date = new Date();

  private conflict(p: Plan): string {
    const r = this.store.rules;
    return planConflict(p, this.store.plans, r.quietOn, r.quietStart, r.quietEnd);
  }

  private draft(): Plan {
    return { id: this.planId, title: this.title.trim(), note: this.note.trim(), minute: this.minute, enabled: this.planOn };
  }

  private open(id: string, title: string, note: string, minute: number, enabled: boolean): void {
    this.planId = id;
    this.title = title;
    this.note = note;
    this.minute = minute;
    this.planOn = enabled;
    this.pickerStart = new Date(2026, 0, 1, Math.floor(minute / 60), minute % 60);
    this.editing = true;
  }

  private saveDraft(): void {
    if (this.title.trim().length === 0) {
      this.getUIContext().getPromptAction().showToast({ message: '请填写计划名称' });
      return;
    }
    this.store.savePlan(this.draft());
    this.editing = false;
  }

  private status(p: Plan): string {
    if (!p.enabled) {
      return '已关闭';
    }
    return p.minute <= minuteOfDay(this.store.now) ? '时间已过' : '待开始';
  }

  @Builder
  editor() {
    Scroll() {
      Column({ space: 14 }) {
        TextInput({ placeholder: '计划名称', text: this.title })
          .maxLength(20)
          .fontColor(this.store.theme.text)
          .backgroundColor(this.store.theme.soft)
          .onChange((v: string) => {
            this.title = v;
          })
        TextInput({ placeholder: '备注（可不填）', text: this.note })
          .maxLength(40)
          .fontColor(this.store.theme.text)
          .backgroundColor(this.store.theme.soft)
          .onChange((v: string) => {
            this.note = v;
          })
        TimePicker({ selected: this.pickerStart })
          .useMilitaryTime(true)
          .height(180)
          .onChange((v: TimePickerResult) => {
            this.minute = v.hour * 60 + v.minute;
          })
        if (this.conflict(this.draft()).length > 0) {
          Text(`提醒：${this.conflict(this.draft())}`)
            .fontSize(14)
            .fontColor(this.store.theme.danger)
        }
        MainButton({ text: '保存', tap: () => this.saveDraft() })
        if (this.store.plans.some((p: Plan) => p.id === this.planId)) {
          MainButton({ text: '删除这个计划', soft: true, tap: () => {
            this.store.removePlan(this.planId);
            this.editing = false;
          } })
        }
      }
      .padding(20)
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        PageTitle({ text: '小羊乐园', sub: '点一个内容，加入今天的陪伴' })

        Grid() {
          ForEach(IDEAS, (i: Idea) => {
            GridItem() {
              Column({ space: 6 }) {
                Text(i.icon)
                  .fontSize(28)
                Text(i.title)
                  .fontSize(16)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.store.theme.text)
                Text(i.note)
                  .fontSize(12)
                  .fontColor(this.store.theme.sub)
              }
              .width('100%')
              .height('100%')
              .justifyContent(FlexAlign.Center)
              .borderRadius(18)
              .backgroundColor(this.store.theme.card)
              .onClick(() => this.open(this.store.newId(), i.title, i.note, i.minute, true))
            }
          }, (i: Idea) => i.title)
        }
        .columnsTemplate('1fr 1fr')
        .rowsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .width('100%')
        .height(240)

        Card({ heading: '今日陪伴时间轴', tag: '仅保存在手机' }) {
          if (this.store.plans.length === 0) {
            Text('还没有计划。')
              .fontSize(14)
              .fontColor(this.store.theme.sub)
          }
          ForEach(this.store.plans, (p: Plan) => {
            Row({ space: 12 }) {
              Text(minuteText(p.minute))
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.store.theme.text)
              Column({ space: 2 }) {
                Text(p.title)
                  .fontSize(16)
                  .fontColor(this.store.theme.text)
                Text(p.note.length > 0 ? `${p.note} · ${this.status(p)}` : this.status(p))
                  .fontSize(13)
                  .fontColor(this.store.theme.sub)
                if (this.conflict(p).length > 0) {
                  Text(this.conflict(p))
                    .fontSize(13)
                    .fontColor(this.store.theme.danger)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .onClick(() => this.open(p.id, p.title, p.note, p.minute, p.enabled))

              Toggle({ type: ToggleType.Switch, isOn: p.enabled })
                .selectedColor(this.store.theme.primary)
                .onChange((on: boolean) => {
                  if (on !== p.enabled) {
                    this.store.savePlan({ id: p.id, title: p.title, note: p.note, minute: p.minute, enabled: on });
                  }
                })
            }
            .width('100%')
            .constraintSize({ minHeight: 52 })
          }, (p: Plan) => JSON.stringify(p))
        }

        MainButton({ text: '新建陪伴计划', tap: () => this.open(this.store.newId(), '', '', 1080, true) })
      }
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .bindSheet(this.editing, this.editor(), {
      title: { title: '陪伴计划' },
      height: SheetSize.LARGE,
      backgroundColor: this.store.theme.card,
      onDisappear: () => {
        this.editing = false;
      }
    })
  }
}

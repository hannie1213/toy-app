import { clock } from '../common/TimeUtil';
import { ToyEvent } from '../model/Models';
import { AppStore } from '../service/AppStore';
import { SendResult, ToyCommand } from '../service/ToyLink';
import { Card, MainButton, Metric, PageTitle } from './Common';

const HOME_EVENTS: number = 3;

@ComponentV2
export struct HomeView {
  @Local store: AppStore = AppStore.get();
  @Local showAll: boolean = false;
  @Event openRemote: () => void = () => {};
  @Event openProvision: () => void = () => {};

  private events(): ToyEvent[] {
    const list = this.store.todayEvents();
    return this.showAll ? list : list.slice(0, HOME_EVENTS);
  }

  private tellStory(): void {
    this.store.send(ToyCommand.STORY, 'moon', '讲故事《月亮的味道》').then((r: SendResult) => {
      this.getUIContext().getPromptAction().showToast({ message: r.message });
    });
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        PageTitle({ text: '福气小羊', sub: '今天也要开心呀' })

        Card() {
          Column({ space: 10 }) {
            Image($r('app.media.sheep'))
              .width(150)
              .height(150)
              .objectFit(ImageFit.Contain)
            Text(this.store.toyName)
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.store.theme.text)
            Text(this.store.demo ? '演示模式 · 未连接真实玩偶' : '遥控通道尚未接入')
              .fontSize(13)
              .fontColor(this.store.theme.sub)
            Row({ space: 10 }) {
              Column() {
                MainButton({ text: '讲故事', soft: true, tap: () => this.tellStory() })
              }
              .layoutWeight(1)

              Column() {
                MainButton({ text: '远程遥控', tap: () => this.openRemote() })
              }
              .layoutWeight(1)
            }
          }
          .width('100%')
        }

        Row({ space: 10 }) {
          Metric({ value: `${this.store.todayEvents().length} 次`, label: '今日互动' })
          Metric({ value: `${this.store.doneCount()}/${this.store.habits.length}`, label: '好习惯' })
          Metric({ value: `${this.store.streakDays()} 天`, label: '连续打卡' })
        }
        .width('100%')

        Card({ heading: '给玩偶连接 Wi-Fi' }) {
          Text('玩偶亮黄灯时，用蓝牙把家里的 2.4GHz Wi-Fi 告诉它。')
            .fontSize(14)
            .fontColor(this.store.theme.sub)
          MainButton({ text: '开始配网', soft: true, tap: () => this.openProvision() })
        }

        Card({ heading: '今天正在发生', tag: this.store.demo ? '演示' : '' }) {
          if (this.store.todayEvents().length === 0) {
            Text('还没有记录。去“陪伴”页和小羊互动一下吧。')
              .fontSize(14)
              .fontColor(this.store.theme.sub)
          }
          ForEach(this.events(), (e: ToyEvent) => {
            Row({ space: 12 }) {
              Text(clock(e.time))
                .fontSize(14)
                .fontColor(this.store.theme.sub)
              Text(e.title)
                .fontSize(15)
                .fontColor(this.store.theme.text)
                .layoutWeight(1)
              Text(e.detail)
                .fontSize(12)
                .fontColor(this.store.theme.sub)
            }
            .width('100%')
          }, (e: ToyEvent) => e.id)
          if (this.store.todayEvents().length > HOME_EVENTS) {
            Text(this.showAll ? '收起' : '查看全部')
              .fontSize(14)
              .fontColor(this.store.theme.primary)
              .padding({ top: 6, bottom: 6 })
              .onClick(() => {
                this.showAll = !this.showAll;
              })
          }
        }
      }
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }
}

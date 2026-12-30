import { AppStore } from '../service/AppStore';
import { SendResult, ToyCommand } from '../service/ToyLink';
import { Card, MainButton, PageTitle, PercentSlider } from './Common';

interface ToyAction {
  readonly id: string;
  readonly name: string;
  readonly icon: string;
}

const ACTIONS: ToyAction[] = [
  { id: 'hug', name: '抱抱', icon: '🤗' },
  { id: 'nod', name: '点头', icon: '😊' },
  { id: 'tail', name: '摇尾', icon: '🐑' },
  { id: 'dance', name: '跳舞', icon: '💃' }
];

@ComponentV2
export struct RemoteView {
  @Local store: AppStore = AppStore.get();
  @Local volume: number = AppStore.get().volume;
  @Local light: number = AppStore.get().light;

  private async send(command: ToyCommand, value: string, title: string): Promise<void> {
    const result: SendResult = await this.store.send(command, value, title);
    // 失败时滑杆回到实际值
    this.volume = this.store.volume;
    this.light = this.store.light;
    this.getUIContext().getPromptAction().showToast({ message: result.message });
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        PageTitle({ text: '远程遥控', sub: this.store.demo ? '演示模式：操作只在 App 内生效' : '遥控通道尚未接入玩偶' })

        Card({ heading: '音量和灯光' }) {
          PercentSlider({
            label: '玩偶音量',
            value: this.volume,
            move: (v: number) => {
              this.volume = v;
            },
            done: (v: number) => {
              if (v !== this.store.volume) {
                this.send(ToyCommand.VOLUME, `${v}`, `音量调到 ${v}%`);
              }
            }
          })
          PercentSlider({
            label: '灯光亮度',
            value: this.light,
            move: (v: number) => {
              this.light = v;
            },
            done: (v: number) => {
              if (v !== this.store.light) {
                this.send(ToyCommand.LIGHT, `${v}`, `灯光调到 ${v}%`);
              }
            }
          })
        }

        Card({ heading: '动作' }) {
          Row({ space: 10 }) {
            ForEach(ACTIONS, (a: ToyAction) => {
              Column({ space: 6 }) {
                Text(a.icon)
                  .fontSize(30)
                Text(a.name)
                  .fontSize(14)
                  .fontColor(this.store.theme.text)
              }
              .layoutWeight(1)
              .padding({ top: 14, bottom: 14 })
              .borderRadius(16)
              .backgroundColor(this.store.theme.soft)
              .onClick(() => {
                this.send(ToyCommand.ACTION, a.id, a.name);
              })
            }, (a: ToyAction) => a.id)
          }
          .width('100%')
        }

        MainButton({ text: '立即停止', tap: () => {
          this.send(ToyCommand.STOP, '', '立即停止');
        } })

        Card({ heading: '为什么还不能遥控真实玩偶？' }) {
          Text('当前固件只在配网时开启蓝牙，不接受蓝牙遥控；音量由云端大模型调用设备能力来调整。要让这一页真正生效，需要给固件或云端增加控制接口。')
            .fontSize(14)
            .lineHeight(22)
            .fontColor(this.store.theme.sub)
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

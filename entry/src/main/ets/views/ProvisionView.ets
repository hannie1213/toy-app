import { common } from '@kit.AbilityKit';
import { BleProvisioner, FoundDevice } from '../service/BleProvisioner';
import { checkCredentials } from '../service/ProvisionProtocol';
import { AppStore } from '../service/AppStore';
import { Card, MainButton } from './Common';

const SCAN_MS: number = 20000;
const CONSOLE_URL: string = 'https://xiaozhi.me';

@ComponentV2
export struct ProvisionView {
  @Local store: AppStore = AppStore.get();
  @Local devices: FoundDevice[] = [];
  @Local selected: FoundDevice | undefined = undefined;
  @Local scanning: boolean = false;
  @Local busy: boolean = false;
  @Local done: boolean = false;
  @Local stage: string = '';
  @Local error: string = '';
  @Local ssid: string = '';
  @Local password: string = '';
  private provisioner: BleProvisioner = new BleProvisioner();
  private scanTimer: number = -1;
  private closed: boolean = false;

  aboutToDisappear(): void {
    this.closed = true;
    clearTimeout(this.scanTimer);
    this.provisioner.cancel();
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private async scan(): Promise<void> {
    if (this.scanning) {
      return;
    }
    this.scanning = true;
    this.error = '';
    this.devices = [];
    this.selected = undefined;
    try {
      if (!await this.provisioner.requestPermission(this.context())) {
        throw new Error('没有蓝牙权限，无法搜索玩偶');
      }
      if (!this.provisioner.bluetoothOn()) {
        throw new Error('请先打开手机蓝牙');
      }
      if (this.closed) {
        return;
      }
      this.provisioner.startScan((found: FoundDevice[]) => this.merge(found));
      clearTimeout(this.scanTimer);
      this.scanTimer = setTimeout(() => {
        this.stopScan();
        if (this.devices.length === 0) {
          this.error = '没有找到玩偶。请确认它亮着黄灯，并且离手机很近';
        }
      }, SCAN_MS);
    } catch (err) {
      this.scanning = false;
      this.error = (err as Error).message;
    }
  }

  private stopScan(): void {
    clearTimeout(this.scanTimer);
    this.provisioner.stopScan();
    this.scanning = false;
  }

  private merge(found: FoundDevice[]): void {
    const known = this.devices.filter((d: FoundDevice) =>
      !found.some((f: FoundDevice) => f.deviceId === d.deviceId));
    this.devices = known.concat(found).sort((a: FoundDevice, b: FoundDevice) => a.name.localeCompare(b.name));
  }

  private async submit(): Promise<void> {
    const device = this.selected;
    if (!device || this.busy) {
      return;
    }
    this.error = checkCredentials(this.ssid, this.password);
    if (this.error.length > 0) {
      return;
    }
    this.busy = true;
    try {
      await this.provisioner.provision(device.deviceId, this.ssid, this.password, (text: string) => {
        this.stage = text;
      });
      this.password = '';
      this.done = true;
    } catch (err) {
      this.error = (err as Error).message;
    } finally {
      this.busy = false;
      this.stage = '';
    }
  }

  private openConsole(): void {
    this.context().openLink(CONSOLE_URL).catch(() => {
      this.getUIContext().getPromptAction().showToast({ message: `请在浏览器打开 ${CONSOLE_URL}` });
    });
  }

  @Builder
  tip(text: string) {
    Text(text)
      .fontSize(14)
      .lineHeight(22)
      .fontColor(this.store.theme.sub)
  }

  @Builder
  steps() {
    Card({ heading: '1. 让玩偶进入配网' }) {
      this.tip('打开玩偶电源。亮黄灯就是在等待配网；没有亮黄灯时，长按多功能键约 3 秒。等待时间约 2 分钟。')
    }

    Card({ heading: '2. 选择玩偶' }) {
      ForEach(this.devices, (d: FoundDevice) => {
        Row() {
          Text(d.name)
            .fontSize(16)
            .fontColor(this.store.theme.text)
            .layoutWeight(1)
          Text(this.selected?.deviceId === d.deviceId ? '已选择' : '选择')
            .fontSize(14)
            .fontColor(this.store.theme.primary)
        }
        .width('100%')
        .height(48)
        .onClick(() => {
          if (!this.busy) {
            this.selected = d;
            this.stopScan();
          }
        })
      }, (d: FoundDevice) => d.deviceId)
      MainButton({
        text: this.scanning ? '正在搜索…' : (this.devices.length > 0 ? '重新搜索' : '搜索玩偶'),
        soft: this.selected !== undefined,
        active: !this.scanning && !this.busy,
        tap: () => {
          this.scan();
        }
      })
    }

    if (this.selected) {
      Card({ heading: '3. 填写 Wi-Fi' }) {
        TextInput({ placeholder: 'Wi-Fi 名称（仅支持 2.4GHz）', text: this.ssid })
          .enabled(!this.busy)
          .fontColor(this.store.theme.text)
          .backgroundColor(this.store.theme.soft)
          .onChange((v: string) => {
            this.ssid = v;
          })
        TextInput({ placeholder: 'Wi-Fi 密码', text: this.password })
          .type(InputType.Password)
          .enableAutoFill(false)
          .enabled(!this.busy)
          .fontColor(this.store.theme.text)
          .backgroundColor(this.store.theme.soft)
          .onChange((v: string) => {
            this.password = v;
          })
        this.tip('密码只用来发给玩偶，App 不会保存。')
        MainButton({
          text: this.busy ? this.stage : '发送给玩偶',
          active: !this.busy,
          tap: () => {
            this.submit();
          }
        })
      }
    }

    if (this.error.length > 0) {
      Text(this.error)
        .width('100%')
        .fontSize(15)
        .lineHeight(22)
        .fontColor(this.store.theme.danger)
    }
  }

  @Builder
  success() {
    Card({ heading: '玩偶已连上 Wi-Fi' }) {
      this.tip('配网完成后玩偶会关闭蓝牙，这是正常的。第一次使用还要绑定智能体：')
      this.tip('1. 记下玩偶播报的 6 位激活码。没听清时，按一下多功能键可以重播。\n2. 打开小智控制台并登录，选择智能体，点“添加设备”，输入激活码。\n3. 重启玩偶，听到“我在这”就绑定好了。')
      MainButton({ text: '打开小智控制台', tap: () => this.openConsole() })
    }
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.done) {
          this.success()
        } else {
          this.steps()
        }
      }
      .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      .constraintSize({ maxWidth: 560 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
  }
}

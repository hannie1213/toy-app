import { common } from '@kit.AbilityKit';
import { call } from '@kit.TelephonyKit';
import { validPhone } from '../common/Rules';
import { AppTheme, THEMES } from '../common/Theme';
import { minuteText } from '../common/TimeUtil';
import { Contact, GuardRules } from '../model/Models';
import { AppStore } from '../service/AppStore';
import { Card, MainButton, PageTitle, RuleRow, SwitchRow } from './Common';

const LEVELS: string[] = ['3–6 岁', '7–9 岁', '10–12 岁'];

enum GuardPanel {
  NONE = '',
  ZONE = '安全区',
  SOS = 'SOS 联系人',
  LEVEL = '内容分级',
  LIMIT = '每日时长',
  QUIET = '安静时段',
  NAME = '玩偶名字'
}

@ComponentV2
export struct GuardView {
  @Local store: AppStore = AppStore.get();
  @Local panel: GuardPanel = GuardPanel.NONE;
  // 编辑中的草稿，点“保存”才写入
  @Local zoneOn: boolean = false;
  @Local zoneName: string = '';
  @Local zoneRadius: number = 0;
  @Local level: string = '';
  @Local limit: number = 0;
  @Local quietOn: boolean = false;
  @Local quietStart: number = 0;
  @Local quietEnd: number = 0;
  @Local toyName: string = '';
  @Local contactName: string = '';
  @Local contactPhone: string = '';
  private startDate: Date = new Date();
  private endDate: Date = new Date();
  @Event openProvision: () => void = () => {};

  private open(panel: GuardPanel): void {
    const r = this.store.rules;
    this.zoneOn = r.safeZoneOn;
    this.zoneName = r.safeZoneName;
    this.zoneRadius = r.safeZoneRadius;
    this.level = r.contentLevel;
    this.limit = r.dailyLimit;
    this.quietOn = r.quietOn;
    this.quietStart = r.quietStart;
    this.quietEnd = r.quietEnd;
    this.startDate = this.toDate(r.quietStart);
    this.endDate = this.toDate(r.quietEnd);
    this.toyName = this.store.toyName;
    this.contactName = '';
    this.contactPhone = '';
    this.panel = panel;
  }

  private toDate(minute: number): Date {
    return new Date(2026, 0, 1, Math.floor(minute / 60), minute % 60);
  }

  private toast(message: string): void {
    this.getUIContext().getPromptAction().showToast({ message: message });
  }

  private save(): void {
    if (this.panel === GuardPanel.NAME) {
      const name = this.toyName.trim();
      if (name.length === 0) {
        this.toast('请填写名字');
        return;
      }
      this.store.setToyName(name);
    } else {
      if (this.quietOn && this.quietStart === this.quietEnd) {
        this.toast('开始和结束时间不能相同');
        return;
      }
      const rules: GuardRules = {
        safeZoneOn: this.zoneOn,
        safeZoneName: this.zoneName.trim().length > 0 ? this.zoneName.trim() : '家',
        safeZoneRadius: this.zoneRadius,
        contentLevel: this.level,
        dailyLimit: this.limit,
        quietOn: this.quietOn,
        quietStart: this.quietStart,
        quietEnd: this.quietEnd
      };
      this.store.setRules(rules);
    }
    this.panel = GuardPanel.NONE;
  }

  private addContact(): void {
    const name = this.contactName.trim();
    const phone = this.contactPhone.replace(/[\s-]/g, '');
    if (name.length === 0 || !validPhone(phone)) {
      this.toast('请填写称呼和正确的电话号码');
      return;
    }
    this.store.addContact(name, phone);
    this.contactName = '';
    this.contactPhone = '';
  }

  /** 打开系统拨号界面，由家长自己按下拨打 */
  private dial(c: Contact): void {
    const failed = '这台设备无法打开拨号界面';
    // 电脑等设备可能没有通话能力
    if (!canIUse('SystemCapability.Applications.Contacts')) {
      this.toast(failed);
      return;
    }
    call.makeCall(this.getUIContext().getHostContext() as common.UIAbilityContext, c.phone).catch(() => {
      this.toast(failed);
    });
  }

  @Builder
  zonePanel() {
    SwitchRow({ label: '开启安全区', on: this.zoneOn, change: (v: boolean) => {
      this.zoneOn = v;
    } })
    TextInput({ placeholder: '地点名称', text: this.zoneName })
      .maxLength(12)
      .fontColor(this.store.theme.text)
      .backgroundColor(this.store.theme.soft)
      .onChange((v: string) => {
        this.zoneName = v;
      })
    Text(`半径 ${this.zoneRadius} 米`)
      .fontSize(15)
      .fontColor(this.store.theme.text)
    Slider({ value: this.zoneRadius, min: 100, max: 1000, step: 50 })
      .selectedColor(this.store.theme.primary)
      .onChange((v: number) => {
        this.zoneRadius = Math.round(v);
      })
  }

  @Builder
  sosPanel() {
    ForEach(this.store.contacts, (c: Contact) => {
      Row({ space: 14 }) {
        Column({ space: 2 }) {
          Text(c.name)
            .fontSize(16)
            .fontColor(this.store.theme.text)
          Text(c.phone)
            .fontSize(13)
            .fontColor(this.store.theme.sub)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('拨号')
          .fontColor(this.store.theme.primary)
          .padding(8)
          .onClick(() => this.dial(c))
        Text('删除')
          .fontColor(this.store.theme.sub)
          .padding(8)
          .onClick(() => this.store.removeContact(c.id))
      }
      .width('100%')
    }, (c: Contact) => c.id)
    TextInput({ placeholder: '称呼，例如妈妈', text: this.contactName })
      .maxLength(10)
      .fontColor(this.store.theme.text)
      .backgroundColor(this.store.theme.soft)
      .onChange((v: string) => {
        this.contactName = v;
      })
    TextInput({ placeholder: '电话号码', text: this.contactPhone })
      .type(InputType.PhoneNumber)
      .maxLength(20)
      .fontColor(this.store.theme.text)
      .backgroundColor(this.store.theme.soft)
      .onChange((v: string) => {
        this.contactPhone = v;
      })
    MainButton({ text: '添加联系人', tap: () => this.addContact() })
  }

  @Builder
  levelPanel() {
    ForEach(LEVELS, (l: string) => {
      MainButton({ text: l, soft: this.level !== l, tap: () => {
        this.level = l;
      } })
    }, (l: string) => l)
  }

  @Builder
  limitPanel() {
    Text(`每天最多 ${this.limit} 分钟`)
      .fontSize(16)
      .fontColor(this.store.theme.text)
    Slider({ value: this.limit, min: 15, max: 180, step: 5 })
      .selectedColor(this.store.theme.primary)
      .onChange((v: number) => {
        this.limit = Math.round(v);
      })
  }

  @Builder
  quietPanel() {
    SwitchRow({ label: '开启安静时段', on: this.quietOn, change: (v: boolean) => {
      this.quietOn = v;
    } })
    Text(`从 ${minuteText(this.quietStart)} 开始`)
      .fontColor(this.store.theme.text)
    TimePicker({ selected: this.startDate })
      .useMilitaryTime(true)
      .height(140)
      .onChange((v: TimePickerResult) => {
        this.quietStart = v.hour * 60 + v.minute;
      })
    Text(`到 ${minuteText(this.quietEnd)} 结束`)
      .fontColor(this.store.theme.text)
    TimePicker({ selected: this.endDate })
      .useMilitaryTime(true)
      .height(140)
      .onChange((v: TimePickerResult) => {
        this.quietEnd = v.hour * 60 + v.minute;
      })
  }

  @Builder
  sheet() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.panel === GuardPanel.ZONE) {
          this.zonePanel()
        } else if (this.panel === GuardPanel.SOS) {
          this.sosPanel()
        } else if (this.panel === GuardPanel.LEVEL) {
          this.levelPanel()
        } else if (this.panel === GuardPanel.LIMIT) {
          this.limitPanel()
        } else if (this.panel === GuardPanel.QUIET) {
          this.quietPanel()
        } else if (this.panel === GuardPanel.NAME) {
          TextInput({ placeholder: '名字', text: this.toyName })
            .maxLength(8)
            .fontColor(this.store.theme.text)
            .backgroundColor(this.store.theme.soft)
            .onChange((v: string) => {
              this.toyName = v;
            })
        }
        if (this.panel !== GuardPanel.SOS) {
          MainButton({ text: '保存', tap: () => this.save() })
        }
      }
      .padding(20)
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        PageTitle({ text: '守护中心', sub: '规则清晰，孩子安心' })

        Card({ heading: '我的玩偶' }) {
          RuleRow({ title: '名字', value: this.store.toyName, tap: () => this.open(GuardPanel.NAME) })
          RuleRow({ title: '连接 Wi-Fi', value: '用蓝牙给玩偶配网', action: '去配网', tap: () => this.openProvision() })
          SwitchRow({ label: '演示模式', on: this.store.demo, change: (v: boolean) => {
            if (v !== this.store.demo) {
              this.store.setDemo(v);
            }
          } })
        }

        Card({ heading: '守护规则', tag: '未同步到玩偶' }) {
          RuleRow({
            title: GuardPanel.ZONE,
            value: this.store.rules.safeZoneOn ?
              `${this.store.rules.safeZoneName}，半径 ${this.store.rules.safeZoneRadius} 米` : '已关闭',
            tap: () => this.open(GuardPanel.ZONE)
          })
          RuleRow({
            title: GuardPanel.SOS,
            value: this.store.contacts.length > 0 ?
              this.store.contacts.map((c: Contact) => c.name).join('、') : '还没有添加',
            tap: () => this.open(GuardPanel.SOS)
          })
          RuleRow({
            title: GuardPanel.LEVEL,
            value: this.store.rules.contentLevel,
            tap: () => this.open(GuardPanel.LEVEL)
          })
          RuleRow({
            title: GuardPanel.LIMIT,
            value: `${this.store.rules.dailyLimit} 分钟`,
            tap: () => this.open(GuardPanel.LIMIT)
          })
          RuleRow({
            title: GuardPanel.QUIET,
            value: this.store.rules.quietOn ?
              `${minuteText(this.store.rules.quietStart)} — ${minuteText(this.store.rules.quietEnd)}` : '已关闭',
            tap: () => this.open(GuardPanel.QUIET)
          })
          Text('规则目前只保存在这台手机上，玩偶还不会执行。App 也不会获取位置。')
            .fontSize(13)
            .lineHeight(20)
            .fontColor(this.store.theme.sub)
        }

        Card({ heading: '主题' }) {
          Row({ space: 10 }) {
            ForEach(THEMES, (t: AppTheme) => {
              Column({ space: 8 }) {
                Row() {
                  Column().width('50%').height('100%').backgroundColor(t.bg)
                  Column().width('50%').height('100%').backgroundColor(t.primary)
                }
                .width('100%')
                .height(40)
                .borderRadius(12)
                .clip(true)
                Text(t.name)
                  .fontSize(13)
                  .fontColor(this.store.theme.text)
              }
              .layoutWeight(1)
              .padding(8)
              .borderRadius(16)
              .borderWidth(2)
              .borderColor(this.store.theme.id === t.id ? this.store.theme.primary : this.store.theme.line)
              .onClick(() => this.store.setTheme(t.id))
            }, (t: AppTheme) => t.id)
          }
          .width('100%')
        }
      }
      .padding({ left: 16, right: 16, bottom: 24 })
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .bindSheet(this.panel !== GuardPanel.NONE, this.sheet(), {
      title: { title: this.panel },
      height: SheetSize.LARGE,
      backgroundColor: this.store.theme.card,
      onDisappear: () => {
        this.panel = GuardPanel.NONE;
      }
    })
  }
}

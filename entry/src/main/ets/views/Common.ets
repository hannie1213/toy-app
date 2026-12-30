import { AppStore } from '../service/AppStore';

/** 卡片容器，可带标题和右侧标签 */
@ComponentV2
export struct Card {
  @Local store: AppStore = AppStore.get();
  @Param heading: string = '';
  @Param tag: string = '';
  @BuilderParam content: () => void = this.empty;

  @Builder
  empty() {
  }

  build() {
    Column({ space: 12 }) {
      if (this.heading.length > 0) {
        Row() {
          Text(this.heading)
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.store.theme.text)
            .layoutWeight(1)
          if (this.tag.length > 0) {
            Tag({ text: this.tag })
          }
        }
        .width('100%')
      }
      this.content()
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor(this.store.theme.card)
    .alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct Tag {
  @Local store: AppStore = AppStore.get();
  @Param text: string = '';

  build() {
    Text(this.text)
      .fontSize(12)
      .fontColor(this.store.theme.sub)
      .backgroundColor(this.store.theme.soft)
      .borderRadius(10)
      .padding({ left: 8, right: 8, top: 3, bottom: 3 })
  }
}

@ComponentV2
export struct PageTitle {
  @Local store: AppStore = AppStore.get();
  @Param text: string = '';
  @Param sub: string = '';

  build() {
    Column({ space: 4 }) {
      Text(this.text)
        .fontSize(26)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.store.theme.text)
      if (this.sub.length > 0) {
        Text(this.sub)
          .fontSize(14)
          .fontColor(this.store.theme.sub)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: 12, bottom: 4 })
  }
}

@ComponentV2
export struct MainButton {
  @Local store: AppStore = AppStore.get();
  @Param text: string = '';
  @Param soft: boolean = false;
  @Param active: boolean = true;
  @Event tap: () => void = () => {};

  build() {
    Button(this.text)
      .width('100%')
      .height(46)
      .fontSize(16)
      .enabled(this.active)
      .fontColor(this.soft ? this.store.theme.text : this.store.theme.onPrimary)
      .backgroundColor(this.soft ? this.store.theme.soft : this.store.theme.primary)
      .onClick(() => this.tap())
  }
}

/** 一行设置：左侧标题和说明，右侧“修改” */
@ComponentV2
export struct RuleRow {
  @Local store: AppStore = AppStore.get();
  @Param title: string = '';
  @Param value: string = '';
  @Param action: string = '修改';
  @Event tap: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(16)
          .fontColor(this.store.theme.text)
        Text(this.value)
          .fontSize(13)
          .fontColor(this.store.theme.sub)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.action)
        .fontSize(14)
        .fontColor(this.store.theme.primary)
    }
    .width('100%')
    .constraintSize({ minHeight: 48 })
    .onClick(() => this.tap())
  }
}

/** 统计数字 */
@ComponentV2
export struct Metric {
  @Local store: AppStore = AppStore.get();
  @Param value: string = '';
  @Param label: string = '';

  build() {
    Column({ space: 4 }) {
      Text(this.value)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.store.theme.text)
      Text(this.label)
        .fontSize(12)
        .fontColor(this.store.theme.sub)
    }
    .layoutWeight(1)
    .padding({ top: 14, bottom: 14 })
    .borderRadius(16)
    .backgroundColor(this.store.theme.card)
  }
}

@ComponentV2
export struct SwitchRow {
  @Local store: AppStore = AppStore.get();
  @Param label: string = '';
  @Param on: boolean = false;
  @Event change: (on: boolean) => void = () => {};

  build() {
    Row() {
      Text(this.label)
        .fontSize(16)
        .fontColor(this.store.theme.text)
        .layoutWeight(1)
      Toggle({ type: ToggleType.Switch, isOn: this.on })
        .selectedColor(this.store.theme.primary)
        .onChange((v: boolean) => this.change(v))
    }
    .width('100%')
    .height(44)
  }
}

/** 0–100 的滑杆：拖动时回调 move，松手或点按时回调 done */
@ComponentV2
export struct PercentSlider {
  @Local store: AppStore = AppStore.get();
  @Param label: string = '';
  @Param value: number = 0;
  @Event move: (v: number) => void = () => {};
  @Event done: (v: number) => void = () => {};

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.label)
          .fontSize(15)
          .fontColor(this.store.theme.text)
          .layoutWeight(1)
        Text(`${this.value}%`)
          .fontSize(15)
          .fontColor(this.store.theme.sub)
      }
      .width('100%')

      Slider({ value: this.value, min: 0, max: 100, step: 5 })
        .width('100%')
        .selectedColor(this.store.theme.primary)
        .trackColor(this.store.theme.soft)
        .onChange((v: number, mode: SliderChangeMode) => {
          const next = Math.round(v);
          this.move(next);
          if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
            this.done(next);
          }
        })
    }
  }
}

import { AppStore } from '../service/AppStore';
import { GrowthView } from '../views/GrowthView';
import { GuardView } from '../views/GuardView';
import { HomeView } from '../views/HomeView';
import { PlanView } from '../views/PlanView';
import { ProvisionView } from '../views/ProvisionView';
import { RemoteView } from '../views/RemoteView';

const PROVISION: string = 'provision';
const REMOTE_TAB: number = 1;

@Entry
@ComponentV2
struct Index {
  @Local store: AppStore = AppStore.get();
  @Local tab: number = 0;
  private nav: NavPathStack = new NavPathStack();

  onPageShow(): void {
    this.store.refreshNow();
  }

  @Builder
  tabBar(text: string, icon: string, index: number) {
    Column({ space: 2 }) {
      Text(icon)
        .fontSize(20)
        .opacity(this.tab === index ? 1 : 0.5)
      Text(text)
        .fontSize(12)
        .fontWeight(this.tab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.tab === index ? this.store.theme.primary : this.store.theme.sub)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  pageMap(name: string) {
    if (name === PROVISION) {
      NavDestination() {
        ProvisionView()
      }
      .title('连接 Wi-Fi')
      .backgroundColor(this.store.theme.bg)
    }
  }

  build() {
    Navigation(this.nav) {
      Tabs({ barPosition: BarPosition.End, index: this.tab }) {
        TabContent() {
          HomeView({
            openRemote: () => {
              this.tab = REMOTE_TAB;
            },
            openProvision: () => this.nav.pushPathByName(PROVISION, undefined)
          })
        }
        .tabBar(this.tabBar('首页', '🏠', 0))

        TabContent() {
          RemoteView()
        }
        .tabBar(this.tabBar('陪伴', '🎮', 1))

        TabContent() {
          PlanView()
        }
        .tabBar(this.tabBar('乐园', '🎡', 2))

        TabContent() {
          GrowthView()
        }
        .tabBar(this.tabBar('成长', '🌱', 3))

        TabContent() {
          GuardView({ openProvision: () => this.nav.pushPathByName(PROVISION, undefined) })
        }
        .tabBar(this.tabBar('我的', '🛡️', 4))
      }
      .scrollable(false)
      .barHeight(60)
      .constraintSize({ maxWidth: 560 })
      .onChange((index: number) => {
        this.tab = index;
        this.store.refreshNow();
      })
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.pageMap)
    .width('100%')
    .height('100%')
    .backgroundColor(this.store.theme.bg)
  }
}

import { SchedulePage } from './SchedulePage';
import { ProfilePage } from './ProfilePage';
import { AppConstants } from '../constants/AppConstants';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @Provide('profileRefreshKey') profileRefreshKey: number = 0;
  @Provide('scheduleRefreshKey') scheduleRefreshKey: number = 0;
  private tabsController: TabsController = new TabsController();

  aboutToAppear(): void {
    // 监听页面返回事件，刷新状态
    this.profileRefreshKey++;
    this.scheduleRefreshKey++;
  }

  onPageShow(): void {
    // 每次页面显示时刷新
    this.profileRefreshKey++;
    this.scheduleRefreshKey++;
  }

  @Builder
  TabBuilder(title: string, index: number) {
    Column() {
      Text(title)
        .fontSize(14)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentIndex === index ? '#1E90FF' : '#757575')
      Divider()
        .width(24)
        .height(3)
        .backgroundColor(this.currentIndex === index ? '#1E90FF' : '#00000000')
        .borderRadius(1.5)
        .margin({ top: 3 })
    }
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .width('100%')
    .height('100%')
    .onClick(() => {
      this.currentIndex = index;
      this.tabsController.changeIndex(index);
    })
  }

  build() {
    Tabs({
      barPosition: BarPosition.End,
      controller: this.tabsController
    }) {
      TabContent() {
        SchedulePage()
      }
      .tabBar(this.TabBuilder(AppConstants.TAB_SCHEDULE, 0))

      TabContent() {
        ProfilePage()
      }
      .tabBar(this.TabBuilder(AppConstants.TAB_PROFILE, 1))
    }
    .barHeight(56)
    .barWidth('100%')
    .barBackgroundColor('#FFFFFF')
    .animationDuration(200)
    .onChange((index: number) => {
      this.currentIndex = index;
      // 切换到个人页面时刷新
      if (index === 1) {
        this.profileRefreshKey++;
      }
    })
    .width('100%')
    .height('100%')
  }
}

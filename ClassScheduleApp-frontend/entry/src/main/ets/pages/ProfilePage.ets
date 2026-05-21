import { promptAction, router } from '@kit.ArkUI';
import { common, Want } from '@kit.AbilityKit';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService, UserInfo } from '../service/ApiService';

@Component
export struct ProfilePage {
  @Consume('profileRefreshKey') @Watch('onRefreshKeyChange') profileRefreshKey: number;
  @State nickname: string = '您还未登录';
  @State schoolInfo: string = '重庆财经学院';
  @State avatarUrl: string = '';
  @State isLoggedIn: boolean = false;
  @State isSyncing: boolean = false;

  aboutToAppear(): void {
    this.loadUserInfo();
  }

  onRefreshKeyChange(): void {
    this.loadUserInfo();
  }

  async loadUserInfo(): Promise<void> {
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (token && (token as string).length > 0) {
      this.isLoggedIn = true;
      const info = await PreferencesUtil.get(AppConstants.KEY_USER_INFO, '');
      if (info && (info as string).length > 0) {
        try {
          const user: UserInfo = JSON.parse(info as string) as UserInfo;
          this.nickname = user.nickname || '用户';
          this.schoolInfo = user.schoolName || '重庆财经学院';
          this.avatarUrl = user.avatar || '';
        } catch (e) {
          // ignore
        }
      }
      try {
        const result = await ApiService.getUserInfo();
        if (result.code === 200 && result.data) {
          this.nickname = result.data.nickname || this.nickname;
          this.schoolInfo = result.data.schoolName || this.schoolInfo;
          this.avatarUrl = result.data.avatar || this.avatarUrl;
          await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(result.data));
        }
      } catch (e) {
        // ignore
      }
    } else {
      this.isLoggedIn = false;
      this.nickname = '您还未登录';
      this.schoolInfo = '重庆财经学院';
      this.avatarUrl = '';
    }
  }

  async handleLogout(): Promise<void> {
    await PreferencesUtil.remove(AppConstants.KEY_TOKEN);
    await PreferencesUtil.remove(AppConstants.KEY_USER_INFO);
    this.isLoggedIn = false;
    this.nickname = '您还未登录';
    this.schoolInfo = '重庆财经学院';
    this.avatarUrl = '';
    promptAction.showToast({ message: '已退出登录' });
  }

  async handleSync(): Promise<void> {
    if (!this.isLoggedIn) {
      promptAction.showToast({ message: '请先登录' });
      return;
    }
    if (this.isSyncing) return;

    this.isSyncing = true;
    promptAction.showToast({ message: '正在同步...' });
    try {
      const result = await ApiService.pullSyncData();
      if (result.code === 200 && result.data) {
        if (result.data.courses && result.data.courses.length > 0) {
          await PreferencesUtil.put('sync_courses', JSON.stringify(result.data.courses));
        }
        if (result.data.timeSlots && result.data.timeSlots.length > 0) {
          await PreferencesUtil.put(AppConstants.KEY_TIME_SLOTS, JSON.stringify(result.data.timeSlots));
        }
        promptAction.showToast({ message: '同步成功' });
      } else {
        promptAction.showToast({ message: result.message || '同步失败' });
      }
    } catch (e) {
      promptAction.showToast({ message: '同步失败，请检查网络' });
    }
    this.isSyncing = false;
  }

  openEmailFeedback(): void {
    promptAction.showDialog({
      title: '意见反馈',
      message: '请选择反馈方式：\n\n邮箱：lorienzzm@163.com\n\n感谢您的宝贵意见！',
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '打开邮箱', color: '#007DFF' }
      ]
    }).then((result) => {
      if (result.index === 1) {
        this.openEmailApp();
      }
    });
  }

  openEmailApp(): void {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const want: Want = {
        action: 'ohos.want.action.viewData',
        uri: 'mailto:lorienzzm@163.com?subject=课刻意见反馈'
      };
      context.startAbility(want);
    } catch (e) {
      promptAction.showDialog({
        title: '意见反馈',
        message: '请发送邮件至：\n\nlorienzzm@163.com\n\n感谢您的宝贵意见！',
        buttons: [{ text: '确定', color: '#007DFF' }]
      });
    }
  }

  build() {
    Column() {
      // 用户信息卡片
      Row() {
        Stack() {
          if (this.avatarUrl && this.avatarUrl.length > 0) {
            Image(this.avatarUrl)
              .width(60)
              .height(60)
              .borderRadius(30)
              .objectFit(ImageFit.Cover)
          } else {
            Column() {
              Text('U')
                .fontSize(24)
                .fontColor('#999999')
            }
            .width(60)
            .height(60)
            .borderRadius(30)
            .backgroundColor('#F0F0F0')
            .justifyContent(FlexAlign.Center)
          }
        }
        .width(60)
        .height(60)
        .borderRadius(30)

        Column() {
          Text(this.nickname)
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#212121')

          Text(this.schoolInfo)
            .fontSize(13)
            .fontColor('#757575')
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })

        Blank()

        Text('>')
          .fontSize(18)
          .fontColor('#999999')
      }
      .width('100%')
      .padding(16)
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(12)
      .margin({ left: 16, right: 16, top: 16 })
      .onClick(() => {
        if (!this.isLoggedIn) {
          router.pushUrl({ url: 'pages/LoginPage' });
        }
      })

      // 功能菜单组 1
      Column() {
        this.MenuRow('我的课表', () => {
          router.pushUrl({ url: 'pages/SemesterPage' });
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('共享课表', () => {
          router.pushUrl({ url: 'pages/SharePage' });
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('时间段设置', () => {
          router.pushUrl({ url: 'pages/TimeSettingsPage' });
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('数据同步', () => {
          this.handleSync();
        })
      }
      .width('100%')
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(12)
      .margin({ left: 16, right: 16, top: 16 })

      // 功能菜单组 2
      Column() {
        this.MenuRow('操作手册', () => {
          router.pushUrl({ url: 'pages/HelpPage' });
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('意见反馈', () => {
          this.openEmailFeedback();
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('设置', () => {
          router.pushUrl({ url: 'pages/SettingsPage' });
        })
        Divider().color('#F0F0F0').margin({ left: 48 })

        this.MenuRow('关于应用', () => {
          promptAction.showDialog({
            title: '关于',
            message: '课刻 v1.0.0',
            buttons: [{ text: '确定', color: '#007DFF' }]
          });
        })
      }
      .width('100%')
      .backgroundColor($r('app.color.card_background'))
      .borderRadius(12)
      .margin({ left: 16, right: 16, top: 16 })

      // 退出登录按钮
      if (this.isLoggedIn) {
        Button('退出登录')
          .width('92%')
          .height(44)
          .backgroundColor($r('app.color.card_background'))
          .fontColor('#FF5252')
          .borderRadius(12)
          .margin({ top: 24 })
          .onClick(() => { this.handleLogout(); })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }

  @Builder
  MenuRow(title: string, onClick: () => void) {
    Row() {
      Text(title)
        .fontSize(15)
        .fontColor('#212121')
        .layoutWeight(1)

      Text('>')
        .fontSize(16)
        .fontColor('#CCCCCC')
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 16 })
    .onClick(onClick)
  }
}

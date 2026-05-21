import { promptAction, router } from '@kit.ArkUI';
import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { CourseNotifyUtil } from '../utils/CourseNotifyUtil';
import { SettingsManager } from '../utils/SettingsManager';

@Entry
@Component
struct SettingsPage {
  // 提醒设置
  @State notifyMinutesBefore: number = 15;
  @State enableNotify: boolean = true;
  
  // 显示设置
  @State showTimeDivider: boolean = true;
  @State autoFitWeeks: boolean = true;
  @State switchUiStyle: string = 'icon';
  
  // UI状态
  @State showNotifyPicker: boolean = false;
  @State isTesting: boolean = false;

  private notifyOptions: number[] = [5, 10, 15, 20, 30];
  private settingsManager: SettingsManager = SettingsManager.getInstance();

  async aboutToAppear(): Promise<void> {
    await this.loadSettings();
  }

  aboutToDisappear(): void {
    // 清理资源
  }

  async loadSettings(): Promise<void> {
    const settings = await this.settingsManager.loadSettings();
    
    this.enableNotify = settings.enableNotify;
    this.notifyMinutesBefore = settings.notifyMinutesBefore;
    this.showTimeDivider = settings.showTimeDivider;
    this.autoFitWeeks = settings.autoFitWeeks;
    this.switchUiStyle = settings.switchUiStyle;
  }

  async saveNotifySetting(): Promise<void> {
    await this.settingsManager.updateSetting('notify_minutes_before', this.notifyMinutesBefore);
    promptAction.showToast({ message: `已设置为上课前${this.notifyMinutesBefore}分钟提醒` });
  }

  async testNotify(): Promise<void> {
    if (this.isTesting) return;
    this.isTesting = true;

    try {
      const result = await CourseNotifyUtil.sendCourseReminder(
        '高等数学',
        '张教授',
        '教学楼A101',
        '08:00',
        '请带好教材'
      );

      if (result.success) {
        promptAction.showToast({ message: `✅ 通知发送成功！` });
      } else {
        promptAction.showToast({ message: '❌ ' + result.message });
      }
    } catch (e) {
      promptAction.showToast({ message: '测试失败: ' + (e as Error).message });
    }

    this.isTesting = false;
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('<')
          .fontSize(20)
          .fontColor('#1E90FF')
          .onClick(() => { router.back(); })
          .width(40)
        
        Text('设置')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        Text('')
          .width(40)
      }
      .width('100%')
      .height(56)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.card_background'))

      Divider().color('#EEEEEE')

      Scroll() {
        Column() {
          // 显示设置
          Column() {
            Text('显示设置')
              .fontSize(14)
              .fontColor($r('app.color.text_hint'))
              .width('100%')
              .margin({ bottom: 8 })

            Column() {
              // 时间区分条
              Row() {
                Column() {
                  Text('显示时间区分条')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                  Text('区分上午、下午、晚上的课程')
                    .fontSize(12)
                    .fontColor($r('app.color.text_hint'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: $$this.showTimeDivider })
                  .onChange(async (isOn: boolean) => {
                    await this.settingsManager.updateSetting('showTime_divider', isOn);
                  })
              }
              .width('100%')
              .height(56)

              Divider().color($r('app.color.divider_color'))

              // 自动适配周数
              Row() {
                Column() {
                  Text('自动适配周数')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                  Text('根据课表自动适配周一到周几')
                    .fontSize(12)
                    .fontColor($r('app.color.text_hint'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: $$this.autoFitWeeks })
                  .onChange(async (isOn: boolean) => {
                    await this.settingsManager.updateSetting('auto_fit_weeks', isOn);
                  })
              }
              .width('100%')
              .height(56)

              Divider().color($r('app.color.divider_color'))

              // 切换UI样式
              Row() {
                Column() {
                  Text('切换按钮样式')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                  Text('课表切换按钮显示图标或文字')
                    .fontSize(12)
                    .fontColor($r('app.color.text_hint'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: this.switchUiStyle === 'icon' })
                  .onChange(async (isOn: boolean) => {
                    this.switchUiStyle = isOn ? 'icon' : 'text';
                    await this.settingsManager.updateSetting('switch_ui_style', this.switchUiStyle as 'icon' | 'text');
                  })
              }
              .width('100%')
              .height(56)

              Divider().color($r('app.color.divider_color'))
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // 上课提醒设置
          Column() {
            Text('上课提醒')
              .fontSize(14)
              .fontColor($r('app.color.text_hint'))
              .width('100%')
              .margin({ bottom: 8 })

            Column() {
              Row() {
                Column() {
                  Text('启用提醒')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                  Text('上课前发送通知提醒')
                    .fontSize(12)
                    .fontColor($r('app.color.text_hint'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Toggle({ type: ToggleType.Switch, isOn: $$this.enableNotify })
                  .onChange(async (isOn: boolean) => {
                    await this.settingsManager.updateSetting('enable_notify', isOn);
                  })
              }
              .width('100%')
              .height(56)

              Divider().color($r('app.color.divider_color')).margin({ top: 4, bottom: 8 })

              Row() {
                Text('提醒时间')
                  .fontSize(14)
                  .fontColor($r('app.color.text_secondary'))
                  .layoutWeight(1)

                Text(`上课前 ${this.notifyMinutesBefore} 分钟`)
                  .fontSize(14)
                  .fontColor('#1E90FF')

                Text('>')
                  .fontSize(14)
                  .fontColor('#CCCCCC')
                  .margin({ left: 8 })
              }
              .width('100%')
              .height(48)
              .onClick(() => { this.showNotifyPicker = true; })

              Divider().color($r('app.color.divider_color')).margin({ top: 4, bottom: 8 })

              // 测试按钮
              Button(this.isTesting ? '测试中...' : '🔔 测试提醒')
                .width('100%')
                .height(44)
                .backgroundColor('#E8F4FD')
                .fontColor('#1E90FF')
                .borderRadius(8)
                .enabled(!this.isTesting)
                .onClick(() => { this.testNotify(); })
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })
        }
        .width('100%')
        .padding({ bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
    .bindSheet($$this.showNotifyPicker, this.notifyPickerSheet(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: $r('app.color.card_background'),
      dragBar: true,
      onDisappear: () => {
        this.showNotifyPicker = false;
      }
    })
  }

  @Builder
  @Builder
  notifyPickerSheet() {
    Column() {
      Text('选择提醒时间')
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      ForEach(this.notifyOptions, (minutes: number) => {
        Row() {
          Text(`上课前 ${minutes} 分钟`)
            .fontSize(14)
            .fontColor(this.notifyMinutesBefore === minutes ? '#1E90FF' : '#212121')
            .layoutWeight(1)

          if (this.notifyMinutesBefore === minutes) {
            Text('✓')
              .fontSize(16)
              .fontColor('#1E90FF')
          }
        }
        .width('100%')
        .height(48)
        .padding({ left: 16, right: 16 })
        .onClick(() => {
          this.notifyMinutesBefore = minutes;
          this.saveNotifySetting();
          this.showNotifyPicker = false;
        })
      })
    }
    .width('100%')
    .padding(16)
  }
}

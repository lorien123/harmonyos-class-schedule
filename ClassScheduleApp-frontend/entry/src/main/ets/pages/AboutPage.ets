import { router } from '@kit.ArkUI';

@Entry
@Component
struct AboutPage {
  @State showFeedback: boolean = false;
  @State feedbackContent: string = '';

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('<')
          .fontSize(20)
          .fontColor('#1E90FF')
          .onClick(() => { router.back(); })
          .width(40)

        Text('关于应用')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#212121')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Text('')
          .width(40)
      }
      .width('100%')
      .height(56)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#FFFFFF')

      Divider().color('#EEEEEE')

      Scroll() {
        Column() {
          // 应用Logo和名称
          Column() {
            Text('课刻')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')

            Text('v1.0.0')
              .fontSize(14)
              .fontColor('#999999')
              .margin({ top: 8 })
          }
          .width('100%')
          .padding(32)

          // 功能特性
          Column() {
            Text('功能特性')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')
              .margin({ bottom: 16 })

            this.FeatureItem('智能课表', '多学期管理，周视图展示')
            this.FeatureItem('上课提醒', '通知提醒，不错过任何课程')
            this.FeatureItem('个性设置', '主题、字体、布局自定义')
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ left: 16, right: 16 })

          // 技术架构
          Column() {
            Text('技术架构')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')
              .margin({ bottom: 16 })

            this.TechItem('HarmonyOS', '华为鸿蒙原生应用')
            this.TechItem('ArkTS', '声明式UI开发语言')
            this.TechItem('ArkUI', '高性能渲染框架')
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // 开发信息
          Column() {
            Text('开发信息')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')
              .margin({ bottom: 16 })

            Row() {
              Text('开发团队')
                .fontSize(14)
                .fontColor('#666666')
                .layoutWeight(1)
              Text('成都信息工程大学')
                .fontSize(14)
                .fontColor('#212121')
            }
            .width('100%')
            .height(40)

            Row() {
              Text('联系邮箱')
                .fontSize(14)
                .fontColor('#666666')
                .layoutWeight(1)
              Text('lorienzzm@163.com')
                .fontSize(14)
                .fontColor('#1E90FF')
            }
            .width('100%')
            .height(40)
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // 反馈按钮
          Button('意见反馈')
            .width('90%')
            .height(48)
            .backgroundColor('#1E90FF')
            .fontColor('#FFFFFF')
            .borderRadius(24)
            .margin({ top: 24 })
            .onClick(() => {
              this.showFeedback = true;
            })

          // 版权信息
          Column() {
            Text('© 2024 成都信息工程大学')
              .fontSize(12)
              .fontColor('#999999')
          }
          .width('100%')
          .margin({ top: 20, bottom: 20 })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .bindSheet($$this.showFeedback, this.feedbackSheet(), {
      height: SheetSize.LARGE,
      backgroundColor: Color.White,
      dragBar: true
    })
  }

  @Builder
  TechItem(title: string, desc: string) {
    Row() {
      Column() {
        Text(title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#212121')
        Text(desc)
          .fontSize(12)
          .fontColor('#999999')
          .margin({ top: 4 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .height(50)
  }

  @Builder
  FeatureItem(title: string, desc: string) {
    Row() {
      Text(title)
        .fontSize(14)
        .fontColor('#212121')
        .layoutWeight(1)

      Text(desc)
        .fontSize(12)
        .fontColor('#999999')
    }
    .width('100%')
    .height(40)
  }

  @Builder
  feedbackSheet() {
    Column() {
      Text('意见反馈')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Text('请发送邮件至：lorienzzm@163.com')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 16 })

      TextArea({ placeholder: '请输入您的意见或建议...' })
        .width('100%')
        .height(150)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .onChange((value: string) => {
          this.feedbackContent = value;
        })

      Row() {
        Button('取消')
          .width('45%')
          .height(44)
          .backgroundColor('#F5F5F5')
          .fontColor('#666666')
          .borderRadius(8)
          .onClick(() => {
            this.showFeedback = false;
          })

        Button('提交')
          .width('45%')
          .height(44)
          .backgroundColor('#1E90FF')
          .fontColor('#FFFFFF')
          .borderRadius(8)
          .onClick(() => {
            this.showFeedback = false;
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ top: 16 })
    }
    .width('100%')
    .padding(16)
  }
}

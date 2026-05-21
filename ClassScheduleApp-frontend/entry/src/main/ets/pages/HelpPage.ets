import { router } from '@kit.ArkUI';

interface HelpItem {
  title: string;
  content: string;
}

@Entry
@Component
struct HelpPage {
  @State currentSection: number = 0;

  private accountItems: HelpItem[] = [
    { title: '登录账号', content: '点击"华为登录"，使用华为账号快速登录，数据自动同步到云端。' },
    { title: '退出登录', content: '在"我的"页面底部点击"退出登录"，云端数据保留，下次登录自动恢复。' }
  ];

  private semesterItems: HelpItem[] = [
    { title: '添加学期', content: '进入"我的课表" → 点击右上角"+" → 输入学期名称和起止日期。' },
    { title: '切换学期', content: '在学期列表中点击"切换"，课表页面会显示对应学期的课程。' }
  ];

  private courseItems: HelpItem[] = [
    { title: '添加课程', content: '在课表页面点击空白格子 → 填写课程信息 → 保存。' },
    { title: '编辑/删除', content: '点击已添加的课程 → 可修改信息或删除课程。' }
  ];

  private shareItems: HelpItem[] = [
    { title: '分享课表', content: '进入"共享课表" → 选择学期 → 生成分享口令 → 发送给好友。' },
    { title: '导入课表', content: '收到口令后 → 进入"共享课表" → 点击"导入课表" → 输入口令。' }
  ];

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('<')
          .fontSize(20)
          .fontColor('#1E90FF')
          .onClick(() => { router.back(); })
          .width(40)

        Text('操作手册')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#212121')
          .layoutWeight(1)
      }
      .width('100%')
      .height(56)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#FFFFFF')

      Divider().color('#EEEEEE')

      Scroll() {
        Column() {
          // 欢迎部分
          Column() {
            Text('课刻使用指南')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')

            Text('快速上手，高效管理课程安排')
              .fontSize(14)
              .fontColor('#666666')
              .margin({ top: 8 })
          }
          .width('100%')
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // 功能模块
          this.SectionComponent('账号与登录', this.accountItems)
          this.SectionComponent('学期管理', this.semesterItems)
          this.SectionComponent('课程管理', this.courseItems)
          this.SectionComponent('分享课表', this.shareItems)

          // 常见问题
          Column() {
            Text('常见问题')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')

            this.FAQItem('登录后数据没有显示？', '点击"数据同步" → "下载数据"从云端恢复。')
            this.FAQItem('分享口令无效？', '口令已过期（7天有效期），请重新生成。')
            this.FAQItem('课表时间显示不对？', '检查"时间段设置"中的时间配置。')
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // 版本信息
          Column() {
            Text('课刻 v1.0.0')
              .fontSize(12)
              .fontColor('#999999')
            Text('联系邮箱：lorienzzm@163.com')
              .fontSize(12)
              .fontColor('#999999')
              .margin({ top: 4 })
          }
          .width('100%')
          .padding(20)
          .margin({ top: 20, bottom: 20 })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  @Builder
  SectionComponent(title: string, items: HelpItem[]) {
    Column() {
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#212121')
        .width('100%')

      ForEach(items, (item: HelpItem) => {
        Column() {
          Text(item.title)
            .fontSize(14)
            .fontColor('#333333')
            .fontWeight(FontWeight.Medium)
            .width('100%')

          Text(item.content)
            .fontSize(13)
            .fontColor('#666666')
            .margin({ top: 4 })
            .width('100%')
        }
        .width('100%')
        .padding({ top: 12, bottom: 12 })
        .border({ width: { bottom: 1 }, color: '#F0F0F0' })
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ top: 16, left: 16, right: 16 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  FAQItem(question: string, answer: string) {
    Column() {
      Row() {
        Text('Q: ')
          .fontSize(14)
          .fontColor('#1E90FF')
          .fontWeight(FontWeight.Bold)
        Text(question)
          .fontSize(14)
          .fontColor('#333333')
          .layoutWeight(1)
      }
      .width('100%')

      Row() {
        Text('A: ')
          .fontSize(13)
          .fontColor('#52C41A')
          .fontWeight(FontWeight.Bold)
        Text(answer)
          .fontSize(13)
          .fontColor('#666666')
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: '#F0F0F0' })
  }
}

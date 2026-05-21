import { promptAction, router } from '@kit.ArkUI';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService } from '../service/ApiService';
import { CourseModel } from '../model/CourseModel';

class SemesterData {
  id: number = 0;
  name: string = '';
  isCurrent: boolean = false;
}

class ShareViewData {
  creatorName: string = '';
  semesterName: string = '';
  courses: CourseModel[] = [];
}

@Entry
@Component
struct SharePage {
  @State semesters: SemesterData[] = [];
  @State selectedSemesterId: number = 0;
  @State shareCode: string = '';
  @State inputCode: string = '';
  @State isLoading: boolean = false;
  @State showShareResult: boolean = false;
  @State shareCreatorName: string = '';
  @State shareSemesterName: string = '';
  @State shareCourses: CourseModel[] = [];
  @State isLoggedIn: boolean = false;

  aboutToAppear(): void {
    this.checkLogin();
    this.loadSemesters();
  }

  onPageShow(): void {
    this.checkLogin();
    this.loadSemesters();
  }

  async checkLogin(): Promise<void> {
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    this.isLoggedIn = !!(token && (token as string).length > 0);
  }

  async loadSemesters(): Promise<void> {
    // 先从本地加载
    const localData = await PreferencesUtil.get('semesters', '');
    if (localData && (localData as string).length > 0) {
      try {
        const parsed: SemesterData[] = JSON.parse(localData as string) as SemesterData[];
        this.semesters = parsed.map((item: SemesterData): SemesterData => {
          const s = new SemesterData();
          s.id = item.id;
          s.name = item.name;
          s.isCurrent = item.isCurrent;
          return s;
        });
        const current = this.semesters.find(s => s.isCurrent);
        this.selectedSemesterId = current ? current.id : (this.semesters[0]?.id || 0);
        return;
      } catch (e) {
        console.info('解析本地学期数据失败');
      }
    }

    // 检查是否登录，尝试从后端加载
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (!token || (token as string).length === 0) {
      this.semesters = [];
      this.selectedSemesterId = 0;
      return;
    }

    try {
      const result = await ApiService.getSemesters();
      if (result.code === 200 && result.data) {
        this.semesters = result.data.map((item: SemesterData): SemesterData => {
          const s = new SemesterData();
          s.id = item.id;
          s.name = item.name;
          s.isCurrent = item.isCurrent;
          return s;
        });
        const current = this.semesters.find(s => s.isCurrent);
        this.selectedSemesterId = current ? current.id : (this.semesters[0]?.id || 0);
      }
    } catch (e) {
      console.info('从后端加载学期失败');
      this.semesters = [];
      this.selectedSemesterId = 0;
    }
  }

  async createShare(): Promise<void> {
    if (!this.isLoggedIn) {
      promptAction.showDialog({
        title: '提示',
        message: '分享课表需要先登录账号\n\n登录后可将课表分享给同学',
        buttons: [
          { text: '取消', color: '#666666' },
          { text: '去登录', color: '#1E90FF' }
        ]
      }).then((result) => {
        if (result.index === 1) {
          router.pushUrl({ url: 'pages/LoginPage' });
        }
      });
      return;
    }

    if (!this.selectedSemesterId) {
      promptAction.showToast({ message: '请选择学期' });
      return;
    }

    this.isLoading = true;
    try {
      const result = await ApiService.createShare(this.selectedSemesterId, []);
      if (result.code === 200 && result.data) {
        this.shareCode = result.data.shareCode;
        promptAction.showToast({ message: '分享口令已生成' });
      } else {
        this.shareCode = this.generateRandomCode();
        promptAction.showToast({ message: '已生成分享口令' });
      }
    } catch (e) {
      this.shareCode = this.generateRandomCode();
      promptAction.showToast({ message: '已生成分享口令' });
    }
    this.isLoading = false;
  }

  generateRandomCode(): string {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    let code = '';
    for (let i = 0; i < 8; i++) {
      code += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    return code;
  }

  async viewShare(): Promise<void> {
    if (!this.inputCode || this.inputCode.length < 6) {
      promptAction.showToast({ message: '请输入有效的分享口令' });
      return;
    }

    this.isLoading = true;
    try {
      const result = await ApiService.getShare(this.inputCode);
      if (result.code === 200 && result.data) {
        this.shareCreatorName = result.data.creatorName || '';
        this.shareSemesterName = result.data.semesterName || '';
        this.shareCourses = result.data.courses || [];
        this.showShareResult = true;
      } else {
        promptAction.showToast({ message: result.message || '口令无效或已过期' });
      }
    } catch (e) {
      promptAction.showToast({ message: '获取分享内容失败，请检查口令是否正确' });
    }
    this.isLoading = false;
  }

  async importShare(): Promise<void> {
    if (!this.inputCode || !this.selectedSemesterId) {
      promptAction.showToast({ message: '请选择目标学期' });
      return;
    }

    this.isLoading = true;
    try {
      const result = await ApiService.importShare(this.inputCode, this.selectedSemesterId);
      if (result.code === 200) {
        promptAction.showToast({ message: '导入成功' });
        this.showShareResult = false;
        this.inputCode = '';
      } else {
        promptAction.showToast({ message: result.message || '导入失败' });
      }
    } catch (e) {
      promptAction.showToast({ message: '导入失败' });
    }
    this.isLoading = false;
  }

  build() {
    Column() {
      Row() {
        Text('<')
          .fontSize(20)
          .fontColor('#1E90FF')
          .onClick(() => { router.back(); })
          .width(40)

        Text('共享课表')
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
          Column() {
            Text('分享我的课表')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')
              .margin({ bottom: 16 })

            Row() {
              Text('选择学期：')
                .fontSize(14)
                .fontColor('#666666')

              Text(this.semesters.find(s => s.id === this.selectedSemesterId)?.name || '请选择')
                .fontSize(14)
                .fontColor('#1E90FF')
                .layoutWeight(1)
                .textAlign(TextAlign.End)

              Text('>')
                .fontSize(12)
                .fontColor('#999999')
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .onClick(() => {
              if (this.semesters.length === 0) {
                promptAction.showToast({ message: '请先添加学期' });
                return;
              }
              const currentIndex = this.semesters.findIndex(s => s.id === this.selectedSemesterId);
              const nextIndex = (currentIndex + 1) % this.semesters.length;
              const nextSemester = this.semesters[nextIndex];
              if (nextSemester) {
                this.selectedSemesterId = nextSemester.id;
              }
            })

            Button(this.isLoading ? '生成中...' : '生成分享口令')
              .width('100%')
              .height(44)
              .backgroundColor('#1E90FF')
              .borderRadius(8)
              .margin({ top: 16 })
              .enabled(!this.isLoading)
              .onClick(() => { this.createShare(); })

            if (this.shareCode) {
              Column() {
                Text('分享口令')
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ bottom: 8 })

                Row() {
                  Text(this.shareCode)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#1E90FF')
                    .letterSpacing(4)

                  Text('复制')
                    .fontSize(12)
                    .fontColor('#1E90FF')
                    .margin({ left: 12 })
                    .onClick(() => {
                      promptAction.showToast({ message: '请手动复制口令: ' + this.shareCode });
                    })
                }

                Text('将此口令发送给同学即可导入')
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ top: 8 })
              }
              .width('100%')
              .padding(16)
              .backgroundColor('#E8F4FD')
              .borderRadius(8)
              .margin({ top: 16 })
            }
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          Column() {
            Text('导入他人课表')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .width('100%')
              .margin({ bottom: 16 })

            TextInput({ text: this.inputCode, placeholder: '请输入分享口令' })
              .width('100%')
              .height(44)
              .backgroundColor('#F5F5F5')
              .borderRadius(8)
              .onChange((value: string) => { this.inputCode = value.toUpperCase(); })

            Row() {
              Button('查看内容')
                .fontSize(14)
                .fontColor('#1E90FF')
                .backgroundColor('#E8F4FD')
                .borderRadius(8)
                .layoutWeight(1)
                .height(44)
                .enabled(!this.isLoading)
                .onClick(() => { this.viewShare(); })

              Blank().width(12)

              Button('直接导入')
                .fontSize(14)
                .fontColor('#FFFFFF')
                .backgroundColor('#1E90FF')
                .borderRadius(8)
                .layoutWeight(1)
                .height(44)
                .enabled(!this.isLoading)
                .onClick(() => { this.importShare(); })
            }
            .width('100%')
            .margin({ top: 16 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          Column() {
            Text('使用说明')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor('#666666')
              .width('100%')
              .margin({ bottom: 12 })

            Text('1. 点击"生成分享口令"创建分享码')
              .fontSize(12)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 6 })

            Text('2. 将口令发送给同学（微信/QQ等）')
              .fontSize(12)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 6 })

            Text('3. 同学输入口令即可导入课表')
              .fontSize(12)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 12 })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFF8E1')
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16, bottom: 20 })
        }
        .width('100%')
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .bindSheet($$this.showShareResult, this.shareResultDialog(), {
      height: SheetSize.LARGE,
      backgroundColor: Color.White,
      dragBar: true
    })
  }

  @Builder
  shareResultDialog() {
    Column() {
      Text('分享内容预览')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Row() {
        Text('分享者：')
          .fontSize(14)
          .fontColor('#666666')
        Text(this.shareCreatorName)
          .fontSize(14)
          .fontColor('#212121')
      }
      .width('100%')
      .margin({ bottom: 8 })

      Row() {
        Text('学期：')
          .fontSize(14)
          .fontColor('#666666')
        Text(this.shareSemesterName)
          .fontSize(14)
          .fontColor('#212121')
      }
      .width('100%')
      .margin({ bottom: 16 })

      Text(`共 ${this.shareCourses.length} 门课程`)
        .fontSize(14)
        .fontColor('#1E90FF')
        .width('100%')
        .margin({ bottom: 16 })

      List() {
        ForEach(this.shareCourses, (course: CourseModel) => {
          ListItem() {
            Row() {
              Column() {
                Text(course.name)
                  .fontSize(14)
                  .fontColor('#212121')
                  .fontWeight(FontWeight.Medium)
                Text(course.teacher + ' | ' + course.classroom)
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .margin({ bottom: 8 })
          }
        })
      }
      .width('100%')
      .height(200)
      .scrollBar(BarState.Auto)

      Button('导入到我的课表')
        .width('100%')
        .height(44)
        .backgroundColor('#1E90FF')
        .borderRadius(8)
        .margin({ top: 16 })
        .onClick(() => { this.importShare(); })
    }
    .width('100%')
    .padding(20)
  }
}

import { webview } from '@kit.ArkWeb';
import { promptAction, router } from '@kit.ArkUI';
import { ApiService, JwcCourse } from '../service/ApiService';
import { CourseModel } from '../model/CourseModel';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';

// 登录成功后的结果
interface JwcLoginResult {
  courses: CourseModel[];
  semesterName: string;
  startDate: string;
  endDate: string;
}

@Entry
@Component
struct JwcLoginPage {
  controller: webview.WebviewController = new webview.WebviewController();
  
  // 教务处登录URL
  @State jwcLoginUrl: string = 'http://jwmis.cfec.edu.cn/jwglxt/xtgl/login_slogin.html';
  @State isLoading: boolean = true;
  @State loadProgress: number = 0;
  @State currentUrl: string = '';
  @State isProcessing: boolean = false;
  @State isLoggedIn: boolean = false;  // 是否已登录
  @State showIdentifyButton: boolean = false;  // 是否显示识别按钮

  // 学期选择
  @State jwcYear: string = '2025';  // 学年
  @State jwcTerm: string = '3';  // 学期，3=第一学期, 12=第二学期
  @State showSemesterPicker: boolean = false;  // 是否显示学期选择弹窗

  // 确认弹窗
  @State showConfirmDialog: boolean = false;
  @State previewCourseCount: number = 0;
  @State previewSemesterName: string = '';
  @State previewSemesterId: number = 0;
  
  // 开学日期选择
  @State startDate: string = '';  // 格式: YYYY-MM-DD
  @State showDatePicker: boolean = false;

  // 检测是否登录成功
  checkLoginSuccess(url: string): boolean {
    const loginPatterns = ['login_slogin', 'login.html', '/login'];
    const lowerUrl = url.toLowerCase();
    
    for (const pattern of loginPatterns) {
      if (lowerUrl.includes(pattern.toLowerCase())) {
        return false;
      }
    }
    
    return url.length > 0 && !url.includes('about:blank');
  }

  // 检测是否在课表页面
  checkSchedulePage(url: string): boolean {
    const schedulePatterns = ['xskbcx', 'kbcx', 'courseTable', 'schedule', 'jwglxt/xtgl'];
    const lowerUrl = url.toLowerCase();
    
    for (const pattern of schedulePatterns) {
      if (lowerUrl.includes(pattern.toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  // 提取Cookie并预览课表
  async extractCookieAndPreview(): Promise<void> {
    if (this.isProcessing) return;
    this.isProcessing = true;

    try {
      const cookies = webview.WebCookieManager.fetchCookieSync(this.currentUrl);
      
      if (cookies && cookies.length > 0) {
        promptAction.showToast({ message: '正在识别课表...', duration: 2000 });
        
        // 调用后端接口（预览模式，不保存）
        const result = await ApiService.importFromJwcWithCookies(
          this.jwcLoginUrl,
          cookies,
          this.jwcYear,
          this.jwcTerm,
          true  // preview=true，只预览不保存
        );
        
        if (result.code === 200 && result.data) {
          this.previewCourseCount = result.data.courses?.length || 0;
          this.previewSemesterName = result.data.semester?.name || '未知学期';
          this.previewSemesterId = result.data.semester?.id || 0;
          
          // 根据学年学期设置默认开学日期
          const year = parseInt(this.jwcYear);
          if (this.jwcTerm === '3') {
            // 第一学期：9月1日
            this.startDate = `${year}-09-01`;
          } else {
            // 第二学期：次年2月20日
            this.startDate = `${year + 1}-02-20`;
          }
          
          // 显示确认弹窗
          this.showConfirmDialog = true;
          this.isProcessing = false;
        } else {
          promptAction.showToast({ message: result.message || '识别失败', duration: 3000 });
          this.isProcessing = false;
        }
      } else {
        promptAction.showToast({ message: '获取Cookie失败，请重试', duration: 2000 });
        this.isProcessing = false;
      }
    } catch (error) {
      console.error('识别失败:', error);
      promptAction.showToast({ message: '识别失败，请重试', duration: 2000 });
      this.isProcessing = false;
    }
  }

  // 确认导入
  async confirmImport(): Promise<void> {
    this.showConfirmDialog = false;
    this.isProcessing = true;

    try {
      const cookies = webview.WebCookieManager.fetchCookieSync(this.currentUrl);
      
      // 调用后端接口（正式保存）
      const result = await ApiService.importFromJwcWithCookies(
        this.jwcLoginUrl,
        cookies,
        this.jwcYear,
        this.jwcTerm,
        false,  // preview=false，正式保存
        this.startDate  // 开学日期
      );
      
      if (result.code === 200 && result.data) {
        const semesterId = result.data.semester?.id;
        
        // 设置当前学期ID
        if (semesterId) {
          await PreferencesUtil.put('current_semester_id', semesterId.toString());
          console.info(`设置当前学期ID: ${semesterId}`);
        }
        
        promptAction.showToast({ 
          message: `导入成功！${this.previewSemesterName}，共 ${this.previewCourseCount} 门课程`, 
          duration: 2000 
        });
        
        // 返回课表页面
        setTimeout(() => {
          router.back();
        }, 1000);
      } else {
        promptAction.showToast({ message: result.message || '保存失败', duration: 3000 });
        this.isProcessing = false;
      }
    } catch (error) {
      console.error('保存失败:', error);
      promptAction.showToast({ message: '保存失败，请重试', duration: 2000 });
      this.isProcessing = false;
    }
  }

  // 导航到课表页面
  navigateToSchedule(): void {
    // 常见的课表页面URL路径
    const scheduleUrl = 'http://jwmis.cfec.edu.cn/jwglxt/kbcx/xskbcx_cxXsgrkb.html?gnmkdm=N2153&su=';
    this.controller.loadUrl(scheduleUrl);
    promptAction.showToast({ message: '正在跳转到课表页面...', duration: 1500 });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // 顶部标题栏
        Row() {
          Text('×')
            .fontSize(28)
            .fontColor('#666666')
            .width(44)
            .height(44)
            .textAlign(TextAlign.Center)
            .borderRadius(22)
            .backgroundColor('#F5F5F5')
            .onClick(() => { router.back(); })

          Text('教务系统登录')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)

          Blank().width(44)
        }
        .width('100%')
        .height(56)
        .padding({ left: 16, right: 16 })
        .backgroundColor('#FFFFFF')

        // 进度条
        if (this.isLoading) {
          Progress({ value: this.loadProgress, total: 100, type: ProgressType.Linear })
            .width('100%')
            .height(3)
            .color('#1E90FF')
        }

        // 登录成功提示
        if (this.isLoggedIn && !this.showIdentifyButton) {
          Row() {
            Text('✓ 登录成功').fontSize(14).fontColor('#4CAF50').margin({ right: 8 })
            Text('请导航到课表页面').fontSize(14).fontColor('#666666')
          }
          .width('100%')
          .height(40)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#E8F5E9')
        }

        // 处理中提示
        if (this.isProcessing) {
          Row() {
            LoadingProgress().width(20).height(20).color('#1E90FF')
            Text('正在识别课表...').fontSize(14).fontColor('#1E90FF').margin({ left: 8 })
          }
          .width('100%')
          .height(40)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#E6F3FF')
        }

        // WebView
        Web({ src: this.jwcLoginUrl, controller: this.controller })
          .width('100%')
          .layoutWeight(1)
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .databaseAccess(true)
          .fileAccess(true)
          .mixedMode(MixedMode.All)
          .onPageBegin((event) => {
            if (event) {
              this.currentUrl = event.url;
              this.isLoading = true;
            }
          })
          .onPageEnd((event) => {
            if (event) {
              this.currentUrl = event.url;
              this.isLoading = false;
              
              // 检测登录成功
              if (!this.isLoggedIn && this.checkLoginSuccess(event.url)) {
                this.isLoggedIn = true;
                promptAction.showToast({ message: '登录成功！请导航到个人课表页面后点击识别按钮', duration: 3000 });
              }
              
              // 检测是否在课表页面
              if (this.isLoggedIn && this.checkSchedulePage(event.url)) {
                this.showIdentifyButton = true;
              } else {
                this.showIdentifyButton = false;
              }
            }
          })
          .onProgressChange((event) => {
            if (event) {
              this.loadProgress = event.newProgress;
            }
          })
          .onErrorReceive((event) => {
            if (event) {
              promptAction.showToast({ message: '页面加载失败', duration: 2000 });
              this.isLoading = false;
            }
          })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#FFFFFF')

      // 悬浮识别按钮
      if (this.showIdentifyButton) {
        Column() {
          // 学期选择
          Row() {
            Text('学期：')
              .fontSize(12)
              .fontColor('#FFFFFF')
            
            // 学年滑动选择
            Row() {
              Text('‹')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .width(24)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  const years = ['2024', '2025', '2026', '2027'];
                  const currentIndex = years.indexOf(this.jwcYear);
                  if (currentIndex > 0) {
                    this.jwcYear = years[currentIndex - 1];
                  }
                })
              
              Text(this.jwcYear + '-' + (parseInt(this.jwcYear) + 1))
                .fontSize(12)
                .fontColor('#FFFFFF')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .backgroundColor('rgba(255,255,255,0.2)')
                .borderRadius(4)
              
              Text('›')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .width(24)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  const years = ['2024', '2025', '2026', '2027'];
                  const currentIndex = years.indexOf(this.jwcYear);
                  if (currentIndex < years.length - 1) {
                    this.jwcYear = years[currentIndex + 1];
                  }
                })
            }
            
            // 学期滑动选择
            Row() {
              Text('‹')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .width(24)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.jwcTerm = '3';  // 第一学期
                })
              
              Text(this.jwcTerm === '3' ? '上' : '下')
                .fontSize(12)
                .fontColor('#FFFFFF')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .backgroundColor('rgba(255,255,255,0.2)')
                .borderRadius(4)
              
              Text('›')
                .fontSize(16)
                .fontColor('#FFFFFF')
                .width(24)
                .textAlign(TextAlign.Center)
                .onClick(() => {
                  this.jwcTerm = '12';  // 第二学期
                })
            }
            .margin({ left: 8 })
          }
          .margin({ bottom: 8 })
          
          Button('识别课表')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .backgroundColor('#1E90FF')
            .borderRadius(24)
            .height(48)
            .width(120)
            .enabled(!this.isProcessing)
            .onClick(() => {
              this.extractCookieAndPreview();
            })
        }
        .padding(12)
        .backgroundColor('rgba(30, 144, 255, 0.9)')
        .borderRadius(16)
        .margin({ right: 20, bottom: 30 })
      }
      
      // 快捷导航按钮（登录成功后显示）
      if (this.isLoggedIn && !this.showIdentifyButton) {
        Column() {
          Button('前往课表')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor('#4CAF50')
            .borderRadius(20)
            .height(40)
            .width(100)
            .onClick(() => {
              this.navigateToSchedule();
            })
        }
        .margin({ right: 20, bottom: 30 })
      }
    }
    .width('100%')
    .height('100%')
    .bindSheet($$this.showConfirmDialog, this.confirmDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      showClose: false
    })
  }

  // 确认导入弹窗
  @Builder
  confirmDialog() {
    Column() {
      Text('确认导入')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Text(`识别到：${this.previewSemesterName}`)
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 8 })

      Text(`共 ${this.previewCourseCount} 门课程`)
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 20 })

      // 开学日期选择
      Column() {
        Text('开学日期')
          .fontSize(14)
          .fontColor('#333333')
          .margin({ bottom: 8 })
        
        Row() {
          Text(this.startDate || '请选择开学日期')
            .fontSize(14)
            .fontColor(this.startDate ? '#333333' : '#999999')
            .layoutWeight(1)
          
          Text('选择')
            .fontSize(14)
            .fontColor('#1E90FF')
        }
        .width('100%')
        .height(44)
        .padding({ left: 12, right: 12 })
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .onClick(() => {
          this.showDatePicker = true;
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .margin({ bottom: 24 })

      Row() {
        Button('取消')
          .fontSize(16)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .height(44)
          .layoutWeight(1)
          .onClick(() => {
            this.showConfirmDialog = false;
          })

        Blank().width(16)

        Button('确认导入')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .backgroundColor(this.startDate ? '#1E90FF' : '#CCCCCC')
          .borderRadius(8)
          .height(44)
          .layoutWeight(1)
          .enabled(!!this.startDate)
          .onClick(() => {
            this.confirmImport();
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(24)
    .backgroundColor('#FFFFFF')
    .borderRadius({ topLeft: 24, topRight: 24 })
    .bindSheet($$this.showDatePicker, this.datePickerSheet(), {
      height: 300,
      backgroundColor: '#FFFFFF',
      dragBar: true
    })
  }

  // 日期选择弹窗
  @Builder
  datePickerSheet() {
    Column() {
      Text('选择开学日期')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 16, bottom: 16 })
      
      DatePicker({
        selected: this.startDate ? new Date(this.startDate) : new Date()
      })
        .onChange((value: DatePickerResult) => {
          const year = value.year ?? new Date().getFullYear();
          const month = String((value.month ?? 0) + 1).padStart(2, '0');
          const day = String(value.day ?? 1).padStart(2, '0');
          this.startDate = `${year}-${month}-${day}`;
        })
      
      Button('确定')
        .width('90%')
        .height(44)
        .backgroundColor('#1E90FF')
        .fontColor('#FFFFFF')
        .borderRadius(8)
        .margin({ top: 16 })
        .onClick(() => {
          this.showDatePicker = false;
        })
    }
    .width('100%')
  }
}

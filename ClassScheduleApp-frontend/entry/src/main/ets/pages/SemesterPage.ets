import { promptAction, router } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService, JwcCourse } from '../service/ApiService';
import { SettingsManager } from '../utils/SettingsManager';
import { CourseModel } from '../model/CourseModel';

const LOG_DOMAIN = 0xFF00;
const LOG_TAG = 'SemesterPage';

interface Semester {
  id: number;
  name: string;
  startDate: string;
  endDate: string;
  isCurrent: boolean;
}

@Entry
@Component
struct SemesterPage {
  @State semesters: Semester[] = [];
  @State isLoading: boolean = false;
  @State showAddDialog: boolean = false;
  @State showDeleteDialog: boolean = false;
  @State deleteTargetId: number = 0;
  @State newSemesterName: string = '';
  @State newStartDate: string = '';
  @State newEndDate: string = '';
  @State switchUiStyle: string = 'icon';
  @State isImporting: boolean = false;
  
  // 导入课表相关
  @State showImportSemesterDialog: boolean = false;
  @State importedCourses: CourseModel[] = [];
  @State importSemesterName: string = '';
  @State importStartDate: string = '';
  @State importEndDate: string = '';
  @State parsedSemesterName: string = '';  // 正方解析出的学期名称（只读显示）
  @State showCoursePreview: boolean = false;  // 是否展开课表预览
  
  // 导入方式选择菜单
  @State showImportMenu: boolean = false;
  
  // 教务处导入相关
  @State showJwcImportDialog: boolean = false;
  @State jwcUrl: string = '';
  @State jwcUsername: string = '';
  @State jwcPassword: string = '';
  @State isJwcImporting: boolean = false;
  @State jwcYear: string = '2025';  // 学年
  @State jwcTerm: string = '3';  // 学期：3=第一学期, 12=第二学期
  
  // 拖拽相关状态
  @State draggingIndex: number = -1;
  @State dragOffsetY: number = 0;
  @State itemHeight: number = 80;

  private settingsManager: SettingsManager = SettingsManager.getInstance();

  async aboutToAppear(): Promise<void> {
    hilog.info(LOG_DOMAIN, LOG_TAG, '[SemesterPage] 页面加载');
    await this.loadSettings();
    await this.loadSemesters();
  }

  async loadSettings(): Promise<void> {
    const settings = await this.settingsManager.loadSettings();
    this.switchUiStyle = settings.switchUiStyle;
  }

  async loadSemesters(): Promise<void> {
    // 检查是否登录
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    const isLoggedIn = token && (token as string).length > 0;

    if (isLoggedIn) {
      // 登录状态：优先从后端加载
      this.isLoading = true;
      try {
        const result = await ApiService.getSemesters();
        if (result.code === 200 && result.data) {
          this.semesters = result.data;
          // 同步到本地缓存
          await PreferencesUtil.put('semesters', JSON.stringify(this.semesters));
        }
      } catch (e) {
        console.info('从后端加载学期失败: ' + (e as Error).message);
      }
      this.isLoading = false;
    }

    // 未登录或后端加载失败：从本地加载
    const localData = await PreferencesUtil.get('semesters', '');
    if (localData && (localData as string).length > 0) {
      try {
        this.semesters = JSON.parse(localData as string);
      } catch (e) {
        console.info('解析本地学期数据失败');
        this.semesters = [];
      }
    } else {
      this.semesters = [];
    }
  }

  async setCurrentSemester(semester: Semester): Promise<void> {
    if (semester.isCurrent) return;

    this.semesters = this.semesters.map((s: Semester): Semester => {
      return {
        id: s.id,
        name: s.name,
        startDate: s.startDate,
        endDate: s.endDate,
        isCurrent: s.id === semester.id
      };
    });

    // 保存到本地存储
    await PreferencesUtil.put('semesters', JSON.stringify(this.semesters));
    await PreferencesUtil.put('current_semester_id', semester.id.toString());

    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (token && (token as string).length > 0) {
      try {
        await ApiService.setCurrentSemester(semester.id);
      } catch (e) {
        console.info('同步后端失败');
      }
    }

    promptAction.showToast({ message: `已切换到 ${semester.name}` });
  }

  async addSemester(): Promise<void> {
    if (!this.newSemesterName) {
      promptAction.showToast({ message: '请输入学期名称' });
      return;
    }

    const newId = this.semesters.length > 0 ? Math.max(...this.semesters.map(s => s.id)) + 1 : 1;
    const newSemester: Semester = {
      id: newId,
      name: this.newSemesterName,
      startDate: this.newStartDate || '2024-09-01',
      endDate: this.newEndDate || '2025-01-15',
      isCurrent: false
    };

    this.semesters.push(newSemester);

    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (token && (token as string).length > 0) {
      try {
        await ApiService.createSemester(newSemester.name, newSemester.startDate, newSemester.endDate, false);
      } catch (e) {
        console.info('同步后端失败');
      }
    }

    this.showAddDialog = false;
    this.newSemesterName = '';
    this.newStartDate = '';
    this.newEndDate = '';
    promptAction.showToast({ message: '添加成功' });
  }

  showDeleteConfirm(id: number): void {
    hilog.info(LOG_DOMAIN, LOG_TAG, '[showDeleteConfirm] id=%{public}d', id);
    this.deleteTargetId = id;
    
    // 使用 AlertDialog 替代 Sheet
    AlertDialog.show({
      title: '确认删除',
      message: '删除后数据将无法恢复，确定要删除这个学期吗？',
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '删除',
        fontColor: '#FF5722',
        action: () => {
          hilog.info(LOG_DOMAIN, LOG_TAG, '[删除按钮] 点击');
          this.deleteSemester();
        }
      }
    });
  }

  async deleteSemester(): Promise<void> {
    hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] 开始, deleteTargetId=%{public}d', this.deleteTargetId);
    const index = this.semesters.findIndex(s => s.id === this.deleteTargetId);
    hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] index=%{public}d', index);
    if (index < 0) return;

    const semester = this.semesters[index];
    if (semester.isCurrent) {
      promptAction.showToast({ message: '当前学期不能删除' });
      this.showDeleteDialog = false;
      return;
    }

    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] token=%{public}s', token ? '有' : '无');
    if (token && (token as string).length > 0) {
      try {
        hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] 发送请求: /semester/%{public}d', this.deleteTargetId);
        const result = await ApiService.deleteSemester(this.deleteTargetId);
        hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] 响应: code=%{public}d, message=%{public}s', result.code, result.message ?? 'null');
        if (result.code === 200) {
          // 后端删除成功，更新本地数据
          this.semesters = this.semesters.filter((_, i) => i !== index);
          await PreferencesUtil.put('semesters', JSON.stringify(this.semesters));
          // 通知课表页面刷新
          AppStorage.setOrCreate('scheduleRefreshKey', Date.now());
          promptAction.showToast({ message: '删除成功' });
        } else {
          promptAction.showToast({ message: result.message || '删除失败' });
        }
      } catch (e) {
        hilog.error(LOG_DOMAIN, LOG_TAG, '[删除学期] 异常: %{public}s', (e as Error).message);
        promptAction.showToast({ message: '删除失败' });
      }
    } else {
      // 未登录，只删除本地
      hilog.info(LOG_DOMAIN, LOG_TAG, '[删除学期] 未登录，仅删除本地');
      this.semesters = this.semesters.filter((_, i) => i !== index);
      await PreferencesUtil.put('semesters', JSON.stringify(this.semesters));
      promptAction.showToast({ message: '删除成功' });
    }

    this.showDeleteDialog = false;
  }

  calculateTargetIndex(): number {
    if (this.draggingIndex < 0) return -1;
    const offset = Math.round(this.dragOffsetY / this.itemHeight);
    let targetIndex = this.draggingIndex + offset;
    if (targetIndex < 0) targetIndex = 0;
    if (targetIndex >= this.semesters.length) targetIndex = this.semesters.length - 1;
    return targetIndex;
  }

  finishDrag(): void {
    const targetIndex = this.calculateTargetIndex();
    if (this.draggingIndex < 0 || targetIndex < 0 || this.draggingIndex === targetIndex) {
      this.draggingIndex = -1;
      this.dragOffsetY = 0;
      return;
    }

    const newSemesters = [...this.semesters];
    const draggedItem = newSemesters[this.draggingIndex];
    newSemesters.splice(this.draggingIndex, 1);
    newSemesters.splice(targetIndex, 0, draggedItem);
    this.semesters = newSemesters;
    
    this.draggingIndex = -1;
    this.dragOffsetY = 0;
    promptAction.showToast({ message: '排序已更新' });
  }

  // 确认导入并保存
  async confirmImport(): Promise<void> {
    if (!this.importSemesterName.trim()) {
      promptAction.showToast({ message: '请输入学期名称' });
      return;
    }
    if (!this.importStartDate.trim() || !this.importEndDate.trim()) {
      promptAction.showToast({ message: '请输入开始和结束日期' });
      return;
    }

    // 创建新学期
    const newSemester: Semester = {
      id: Date.now(),
      name: this.importSemesterName.trim(),
      startDate: this.importStartDate.trim(),
      endDate: this.importEndDate.trim(),
      isCurrent: true
    };

    // 将其他学期设为非当前
    this.semesters.forEach(s => s.isCurrent = false);
    this.semesters.push(newSemester);

    // 保存学期列表
    await PreferencesUtil.put('semesters', JSON.stringify(this.semesters));

    // 获取当前身份，根据身份保存课程
    const settings = await this.settingsManager.loadSettings();
    const userRole = settings.userRole || 'student1';
    const coursesKey = `courses_${userRole}`;
    console.info(`导入课表到身份: ${userRole}, key: ${coursesKey}`);
    await PreferencesUtil.put(coursesKey, JSON.stringify(this.importedCourses));
    
    // 尝试同步到后端
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (token && (token as string).length > 0) {
      try {
        // 创建学期
        const semesterRes = await ApiService.createSemester(
          newSemester.name, 
          newSemester.startDate, 
          newSemester.endDate, 
          true
        );
        
        // 获取后端返回的学期ID
        const backendSemesterId = semesterRes.data?.id;
        
        if (backendSemesterId && this.importedCourses.length > 0) {
          // 使用课程数据批量导入（教务处导入场景）
          console.info('使用课程数据批量导入到后端...');
          // 为课程设置学期ID
          const coursesWithSemester = this.importedCourses.map(course => {
            course.semesterId = backendSemesterId;
            return course;
          });
          const importRes = await ApiService.batchImportCourses(backendSemesterId, coursesWithSemester);
          console.info(`批量导入结果: 成功${importRes.data?.successCount}门, 失败${importRes.data?.failCount}门`);
        }
      } catch (e) {
        console.info('同步到后端失败，已保存到本地: ' + (e as Error).message);
      }
    }

    this.showImportSemesterDialog = false;
    promptAction.showToast({ message: `成功导入 ${this.importedCourses.length} 门课程` });
    
    // 返回课表页面
    setTimeout(() => {
      router.back();
    }, 1000);
  }

  // 教务处导入课表
  async importFromJwc(): Promise<void> {
    if (!this.jwcUrl.trim()) {
      promptAction.showToast({ message: '请输入教务处网址' });
      return;
    }
    if (!this.jwcUsername.trim() || !this.jwcPassword.trim()) {
      promptAction.showToast({ message: '请输入学号和密码' });
      return;
    }

    this.isJwcImporting = true;
    try {
      // 调用后端接口获取课表
      const result = await ApiService.importFromJwc(
        this.jwcUrl.trim(),
        this.jwcUsername.trim(),
        this.jwcPassword.trim(),
        this.jwcYear,
        this.jwcTerm
      );

      if (result.code === 200 && result.data) {
        // 转换导入的课程数据为CourseModel格式
        this.importedCourses = result.data.courses.map((course: JwcCourse, index: number) => { 
          return {
            id: index + 1,
            name: course.courseName || course.name,
            teacher: course.teacher || '',
            classroom: course.classroom || '',
            dayOfWeek: course.weekDay || course.dayOfWeek,
            startSlot: course.startSection || course.startSlot,
            endSlot: course.endSection || course.endSlot,
            startWeek: course.startWeek || 1,
            endWeek: course.endWeek || 20,
            weekType: course.weekType || 0,
            color: AppConstants.COURSE_COLORS[index % AppConstants.COURSE_COLORS.length],      
            remark: course.remark || ''
          } as CourseModel;
        });

        // 保存正方解析出的学期名称（只读显示）
        if (result.data.semester) {
          this.parsedSemesterName = result.data.semester.name || '';
          this.importSemesterName = result.data.semester.name || '';
          this.importStartDate = result.data.semester.startDate || '';
          this.importEndDate = result.data.semester.endDate || '';
        } else {
          this.parsedSemesterName = '';
          this.importSemesterName = '';
          this.importStartDate = '';
          this.importEndDate = '';
        }
        this.showCoursePreview = false;

        // 关闭教务处导入弹窗，显示填写学期的弹窗
        this.showJwcImportDialog = false;
        this.showImportSemesterDialog = true;

        promptAction.showToast({ message: `成功获取 ${this.importedCourses.length} 门课程` });
      } else {
        promptAction.showToast({ message: result.message || '导入失败' });
      }
    } catch (e) {
      const error = e as Error;
      promptAction.showToast({ message: '导入失败: ' + error.message });
    }

    this.isJwcImporting = false;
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

        Text('课表管理')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#212121')
          .layoutWeight(1)

        Text('+')
          .fontSize(24)
          .fontColor('#1E90FF')
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.showImportMenu = true;
          })
          .bindMenu(this.showImportMenu, [
            {
              value: '教务处导入',
              action: () => {
                this.showImportMenu = false;
                // 跳转到WebView登录页面
                router.pushUrl({ url: 'pages/JwcLoginPage' });
              }
            }
          ])
      }
      .width('100%')
      .height(56)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#FFFFFF')

      Divider().color('#EEEEEE')

      if (this.isLoading) {
        Column() {
          LoadingProgress().width(40).height(40)
          Text('加载中...').fontSize(14).fontColor('#999999').margin({ top: 12 })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // 学期列表
            ForEach(this.semesters, (semester: Semester, index: number) => {
              Row() {
                // 拖拽手柄
                Column() {
                  Text('≡')
                    .fontSize(20)
                    .fontColor(this.draggingIndex === index ? '#1E90FF' : '#CCCCCC')
                }
                .width(32)
                .height('100%')
                .justifyContent(FlexAlign.Center)

                Column() {
                  Row() {
                    Text(semester.name)
                      .fontSize(16)
                      .fontWeight(FontWeight.Medium)
                      .fontColor('#212121')

                    if (semester.isCurrent) {
                      Text('当前')
                        .fontSize(11)
                        .fontColor('#FFFFFF')
                        .backgroundColor('#4CAF50')
                        .borderRadius(4)
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .margin({ left: 8 })
                    }
                  }
                  Text(`${semester.startDate} ~ ${semester.endDate}`)
                    .fontSize(12).fontColor('#999999').margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                // 切换按钮 - 根据设置显示不同样式
                if (!semester.isCurrent) {
                  if (this.switchUiStyle === 'icon') {
                    // 图标样式
                    Row() {
                      Text('↻')
                        .fontSize(18)
                        .fontColor('#1E90FF')
                    }
                    .width(36)
                    .height(36)
                    .backgroundColor('#E8F4FD')
                    .borderRadius(18)
                    .justifyContent(FlexAlign.Center)
                    .hitTestBehavior(HitTestMode.Block)
                    .onClick(() => { this.setCurrentSemester(semester); })
                  } else {
                    // 文字样式
                    Button('切换')
                      .fontSize(12)
                      .fontColor('#1E90FF')
                      .backgroundColor('#E8F4FD')
                      .borderRadius(6)
                      .height(32)
                      .width(50)
                      .onClick(() => { this.setCurrentSemester(semester); })
                  }
                }

                // 删除按钮
                if (!semester.isCurrent) {
                  Row() {
                    Text('×')
                      .fontSize(18)
                      .fontColor('#FF5722')
                  }
                  .width(36)
                  .height(36)
                  .backgroundColor('#FFEBE9')
                  .borderRadius(18)
                  .justifyContent(FlexAlign.Center)
                  .margin({ left: 8 })
                  .hitTestBehavior(HitTestMode.Block)
                  .onClick(() => { this.showDeleteConfirm(semester.id); })
                }
              }
              .width('100%')
              .height(72)
              .padding({ left: 8, right: 12 })
              .backgroundColor(this.draggingIndex === index ? '#E3F2FD' : '#FFFFFF')
              .borderRadius(12)
              .margin({ left: 16, right: 16, top: index === 0 ? 8 : 4 })
              .translate({ y: this.draggingIndex === index ? this.dragOffsetY : 0 })
              .zIndex(this.draggingIndex === index ? 10 : 1)
              .shadow(this.draggingIndex === index ? 
                { radius: 16, color: 'rgba(0,0,0,0.2)', offsetX: 0, offsetY: 8 } : 
                { radius: 0, color: 'transparent', offsetX: 0, offsetY: 0 })
              .gesture(
                GestureGroup(GestureMode.Exclusive,
                  LongPressGesture({ repeat: false, duration: 300 })
                    .onAction(() => {
                      this.draggingIndex = index;
                    }),
                  PanGesture()
                    .onActionUpdate((event: GestureEvent) => {
                      if (this.draggingIndex === index) {
                        this.dragOffsetY = event.offsetY;
                      }
                    })
                    .onActionEnd(() => {
                      if (this.draggingIndex === index) {
                        this.finishDrag();
                      }
                    })
                )
              )
            })

            // 提示
            Column() {
              Text('操作提示')
                .fontSize(14)
                .fontColor('#666666')
                .fontWeight(FontWeight.Medium)
              Text('• 长按并拖动左侧手柄可排序')
                .fontSize(12)
                .fontColor('#999999')
                .margin({ top: 8 })
              Text('• 点击切换按钮更换当前学期')
                .fontSize(12)
                .fontColor('#999999')
                .margin({ top: 4 })
              Text('• 点击 × 按钮删除学期')
                .fontSize(12)
                .fontColor('#999999')
                .margin({ top: 4 })
            }
            .width('100%')
            .padding(20)
            .margin({ top: 16, bottom: 20 })
          }
          .width('100%')
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .bindSheet($$this.showAddDialog, this.addSemesterDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false,
      onDisappear: () => {
        this.showAddDialog = false;
      }
    })
    .bindSheet($$this.showDeleteDialog, this.deleteConfirmDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false,
      onDisappear: () => {
        this.showDeleteDialog = false;
      }
    })
    .bindSheet($$this.showImportSemesterDialog, this.importSemesterDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false,
      showClose: false,
      onDisappear: () => {
        this.showImportSemesterDialog = false;
      }
    })
    .bindSheet($$this.showJwcImportDialog, this.jwcImportDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false,
      showClose: false,
      onDisappear: () => {
        this.showJwcImportDialog = false;
      }
    })
  }

  @Builder
  addSemesterDialog() {
    Column() {
      Text('添加新学期')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 })

      Column() {
        Text('学期名称')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        TextInput({ text: this.newSemesterName, placeholder: '如：2025春季' })
          .width('100%')
          .height(44)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .onChange((value: string) => { this.newSemesterName = value; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      Row() {
        Button('取消')
          .fontSize(14)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.showAddDialog = false; })

        Blank().width(16)

        Button('添加')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#1E90FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.addSemester(); })
      }
      .width('100%')
    }
    .width('85%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }

  @Builder
  deleteConfirmDialog() {
    Column() {
      Text('确认删除')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      Text('删除后数据将无法恢复，确定要删除这个学期吗？')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 20 })

      Row() {
        Button('取消')
          .fontSize(14)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.showDeleteDialog = false; })

        Blank().width(16)

        Button('删除')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#FF5722')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            hilog.info(LOG_DOMAIN, LOG_TAG, '[删除按钮] 点击');
            this.deleteSemester();
          })
      }
      .width('100%')
    }
    .width('85%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }

  @Builder
  importSemesterDialog() {
    Column() {
      // 标题栏（带关闭按钮）
      Row() {
        Text('导入课表确认')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)

        Text('×')
          .fontSize(24)
          .fontColor('#999999')
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(16)
          .backgroundColor('#F5F5F5')
          .onClick(() => { this.showImportSemesterDialog = false; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 解析信息
      Column() {
        Row() {
          Text('已解析课程：')
            .fontSize(14)
            .fontColor('#666666')
          Text(`${this.importedCourses.length} 门`)
            .fontSize(14)
            .fontColor('#1E90FF')
            .fontWeight(FontWeight.Bold)
        }
        .width('100%')
        .margin({ bottom: 8 })

        if (this.parsedSemesterName) {
          Row() {
            Text('教务处学期：')
              .fontSize(14)
              .fontColor('#666666')
            Text(this.parsedSemesterName)
              .fontSize(14)
              .fontColor('#FF6B6B')
              .fontWeight(FontWeight.Bold)
          }
          .width('100%')
          .margin({ bottom: 8 })

          Text('⚠️ 请确认是否与您选择的学期一致')
            .fontSize(12)
            .fontColor('#FF6B6B')
            .width('100%')
            .margin({ bottom: 8 })
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#FFF8E1')
      .borderRadius(8)
      .margin({ bottom: 16 })

      // 课表预览（可展开）
      Column() {
        Row() {
          Text('课表预览')
            .fontSize(14)
            .fontColor('#666666')
          Blank()
          Text(this.showCoursePreview ? '收起 ▲' : '展开 ▼')
            .fontSize(12)
            .fontColor('#1E90FF')
        }
        .width('100%')
        .onClick(() => { this.showCoursePreview = !this.showCoursePreview; })

        if (this.showCoursePreview) {
          Column() {
            ForEach(this.importedCourses.slice(0, 5), (course: CourseModel) => {
              Row() {
                Text(course.name)
                  .fontSize(13)
                  .fontColor('#333333')
                  .layoutWeight(1)
                Text(`${course.teacher || '未知'}`)
                  .fontSize(12)
                  .fontColor('#999999')
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })
            })
            if (this.importedCourses.length > 5) {
              Text(`... 还有 ${this.importedCourses.length - 5} 门课程`)
                .fontSize(12)
                .fontColor('#999999')
                .width('100%')
                .margin({ top: 4 })
            }
          }
          .width('100%')
          .margin({ top: 8 })
        }
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
      .margin({ bottom: 16 })

      // 学期信息输入
      Text('导入到学期：')
        .fontSize(14)
        .fontColor('#333333')
        .width('100%')
        .margin({ bottom: 8 })

      Column() {
        Text('学期名称')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        TextInput({ text: this.importSemesterName, placeholder: '如：2025春季' })
          .width('100%')
          .height(44)
          .backgroundColor('#FFFFFF')
          .borderRadius(8)
          .onChange((value: string) => { this.importSemesterName = value; })
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text('开始日期')
            .fontSize(12)
            .fontColor('#666666')
            .width('100%')
            .margin({ bottom: 4 })
          TextInput({ text: this.importStartDate, placeholder: '2025-02-24' })
            .width('100%')
            .height(40)
            .backgroundColor('#FFFFFF')
            .borderRadius(8)
            .onChange((value: string) => { this.importStartDate = value; })
        }
        .layoutWeight(1)

        Blank().width(12)

        Column() {
          Text('结束日期')
            .fontSize(12)
            .fontColor('#666666')
            .width('100%')
            .margin({ bottom: 4 })
          TextInput({ text: this.importEndDate, placeholder: '2025-07-04' })
            .width('100%')
            .height(40)
            .backgroundColor('#FFFFFF')
            .borderRadius(8)
            .onChange((value: string) => { this.importEndDate = value; })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 20 })

      // 操作按钮
      Row() {
        Button('取消')
          .fontSize(14)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.showImportSemesterDialog = false; })

        Blank().width(16)

        Button('确认导入')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#1E90FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.confirmImport(); })
      }
      .width('100%')
    }
    .width('90%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }

  @Builder
  jwcImportDialog() {
    Column() {
      // 标题栏（带关闭按钮）
      Row() {
        Text('教务处导入')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)

        Text('×')
          .fontSize(24)
          .fontColor('#999999')
          .width(32)
          .height(32)
          .textAlign(TextAlign.Center)
          .borderRadius(16)
          .backgroundColor('#F5F5F5')
          .onClick(() => { this.showJwcImportDialog = false; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      Text('请输入教务处信息，系统将自动获取您的课表')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ bottom: 20 })

      // 教务处网址
      Column() {
        Text('教务处网址')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        TextInput({ text: this.jwcUrl, placeholder: '如：https://jwc.example.edu.cn' })
          .width('100%')
          .height(44)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .onChange((value: string) => { this.jwcUrl = value; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 学号
      Column() {
        Text('学号')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        TextInput({ text: this.jwcUsername, placeholder: '请输入学号' })
          .width('100%')
          .height(44)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .onChange((value: string) => { this.jwcUsername = value; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 密码
      Column() {
        Text('密码')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        TextInput({ text: this.jwcPassword, placeholder: '请输入密码' })
          .width('100%')
          .height(44)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .type(InputType.Password)
          .onChange((value: string) => { this.jwcPassword = value; })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 学期选择
      Column() {
        Text('选择学期')
          .fontSize(14)
          .fontColor('#666666')
          .width('100%')
          .margin({ bottom: 8 })
        Row() {
          // 学年选择
          Row() {
            Text(this.jwcYear + '-' + (parseInt(this.jwcYear) + 1) + '学年')
              .fontSize(14)
              .fontColor('#333333')
            Text(' ▼')
              .fontSize(10)
              .fontColor('#999999')
          }
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .onClick(() => {
            // 简单的学年切换：2024-2027
            const years = ['2024', '2025', '2026', '2027'];
            const currentIndex = years.indexOf(this.jwcYear);
            this.jwcYear = years[(currentIndex + 1) % years.length];
          })

          Blank().width(12)

          // 学期选择
          Row() {
            Text(this.jwcTerm === '3' ? '第一学期' : '第二学期')
              .fontSize(14)
              .fontColor('#333333')
            Text(' ▼')
              .fontSize(10)
              .fontColor('#999999')
          }
          .padding({ left: 12, right: 12, top: 10, bottom: 10 })
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .onClick(() => {
            this.jwcTerm = this.jwcTerm === '3' ? '12' : '3';
          })
        }
        .width('100%')
      }
      .width('100%')
      .margin({ bottom: 20 })

      // 按钮
      Row() {
        Button('取消')
          .fontSize(14)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.showJwcImportDialog = false; })

        Blank().width(16)

        Button(this.isJwcImporting ? '导入中...' : '开始导入')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(this.isJwcImporting ? '#CCCCCC' : '#1E90FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .enabled(!this.isJwcImporting)
          .onClick(() => { this.importFromJwc(); })
      }
      .width('100%')
    }
    .width('85%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }
}

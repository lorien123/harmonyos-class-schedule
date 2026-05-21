import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { AppConstants } from '../constants/AppConstants';
import { CourseModel } from '../model/CourseModel';
import { TimeSlotModel } from '../model/TimeSlotModel';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService, Semester } from '../service/ApiService';
import { SettingsManager } from '../utils/SettingsManager';

const ROW_HEIGHT = 56;   // 每个时间格高度
const TIME_WIDTH = 52;   // 时间列宽度
const DAY_HEADER_H = 36; // 星期标题行高度

interface CellStyle {
  height: string;
  bg: string;
}

@Component
export struct SchedulePage {
  @State currentWeek: number = 1;
  @State selectedDay: number = -1;
  @State timeSlots: TimeSlotModel[] = AppConstants.getDefaultTimeSlots();
  @State courses: CourseModel[] = [];
  @State courseGrid: CourseModel[][][] = []; // [slot][day] -> course
  // 课程编辑弹窗相关
  @State showCourseDialog: boolean = false;
  @State selectedCourse: CourseModel | null = null;
  @State editRemark: string = '';
  @State editTeacher: string = '';
  @State editClassroom: string = '';
  @State isSaving: boolean = false;
  // 用户身份
  @State userRole: string = 'student1';
  // 自动适配周数设置 - 使用StorageLink监听设置变化
  @StorageLink('auto_fit_weeks') autoFitWeeks: boolean = true;
  // 时间区分条设置 - 使用StorageLink监听设置变化
  @StorageLink('showTime_divider') showTimeDivider: boolean = true;
  // 字体大小设置 - 使用StorageLink监听设置变化
  @StorageLink('font_size') @Watch('onFontSizeChange') fontSize: string = 'normal';
  // 字体缩放比例
  @State fontScale: number = 1.0;
  // 课程卡片定位相关
  @State cellWidth: number = 0;  // 每个格子的宽度
  @State gridWidth: number = 0;  // 课程网格总宽度
  @State gridStartX: number = 0; // 课程网格起始X位置（时间列之后）
  // 监听刷新key，当从其他页面返回时重新加载
  @Consume('scheduleRefreshKey') @Watch('onScheduleRefresh') scheduleRefreshKey: number;
  
  private settingsManager: SettingsManager = SettingsManager.getInstance();

  // 字体大小变化时更新缩放比例
  onFontSizeChange(): void {
    this.fontScale = this.settingsManager.getFontScaleBySize(this.fontSize);
  }

  // 刷新key变化时重新加载课表
  async onScheduleRefresh(): Promise<void> {
    await this.loadCourses();
  }

  async aboutToAppear(): Promise<void> {
    await this.initSettings();
    await this.loadTimeSlots();
    await this.loadCourses();
  }

  aboutToDisappear(): void {
    // 清理资源
  }

  // 页面显示时刷新数据（登录后返回时触发）
  async onPageShow(): Promise<void> {
    console.info('[SchedulePage] onPageShow 被调用');
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    const isLoggedIn = token && (token as string).length > 0;
    console.info(`[SchedulePage] 登录状态: ${isLoggedIn}, 当前课程数: ${this.courses.length}`);
    
    if (!isLoggedIn) return;

    // 检查是否有学期ID
    let currentSemesterIdStr = await PreferencesUtil.get('current_semester_id', '');
    let currentSemesterId = currentSemesterIdStr ? parseInt(currentSemesterIdStr as string, 10) : 0;
    console.info(`[SchedulePage] 当前学期ID: ${currentSemesterId}`);

    // 如果没有学期ID，尝试获取学期列表
    if (currentSemesterId === 0) {
      console.info('[SchedulePage] 没有学期ID，尝试获取学期列表');
      try {
        const result = await ApiService.getSemesters();
        console.info(`[SchedulePage] 获取学期列表结果: code=${result.code}, count=${result.data?.length || 0}`);
        if (result.code === 200 && result.data && result.data.length > 0) {
          // 找到当前学期或第一个学期
          const currentSemester = result.data.find((s: Semester) => s.isCurrent) || result.data[0];
          currentSemesterId = currentSemester.id;
          await PreferencesUtil.put('current_semester_id', currentSemesterId.toString());
          await PreferencesUtil.put('semesters', JSON.stringify(result.data));
          console.info(`[SchedulePage] 自动设置学期: ${currentSemester.name} (ID: ${currentSemesterId})`);
        }
      } catch (e) {
        console.error('[SchedulePage] 获取学期列表失败: ' + (e as Error).message);
      }
    }

    // 如果课程为空，重新加载
    if (this.courses.length === 0) {
      console.info('[SchedulePage] 课程为空，尝试刷新课程表');
      await this.loadCourses();
      console.info(`[SchedulePage] 刷新后课程数: ${this.courses.length}`);
    }
  }

  async initSettings(): Promise<void> {
    const settings = await this.settingsManager.loadSettings();
    // 初始化AppStorage中的设置值
    AppStorage.setOrCreate('auto_fit_weeks', settings.autoFitWeeks);
    AppStorage.setOrCreate('showTime_divider', settings.showTimeDivider);
    AppStorage.setOrCreate('font_size', settings.fontSize);
    // 加载用户身份
    this.userRole = settings.userRole;
  }

  // 获取身份显示文本
  getRoleText(): string {
    if (this.userRole === 'student1') {
      return '👨‍🎓 学生1';
    } else if (this.userRole === 'student2') {
      return '👨‍🎓 学生2';
    } else {
      return '👨‍🏫 教师';
    }
  }

  async loadTimeSlots(): Promise<void> {
    const saved = await PreferencesUtil.get(AppConstants.KEY_TIME_SLOTS, '');
    if (saved && typeof saved === 'string' && (saved as string).length > 0) {
      try {
        this.timeSlots = JSON.parse(saved as string) as TimeSlotModel[];
        console.info(`[时间段] 加载保存的时间段: ${this.timeSlots.length} 节`);
      } catch (e) {
        this.timeSlots = AppConstants.getDefaultTimeSlots();
        console.info(`[时间段] 解析失败，使用默认值: ${this.timeSlots.length} 节`);
      }
    } else {
      // 没有保存的时间段设置，使用默认值
      this.timeSlots = AppConstants.getDefaultTimeSlots();
      console.info(`[时间段] 无保存设置，使用默认值: ${this.timeSlots.length} 节`);
    }
  }

  async loadCourses(): Promise<void> {
    // 获取当前学期ID
    const currentSemesterIdStr = await PreferencesUtil.get('current_semester_id', '');
    const currentSemesterId = currentSemesterIdStr ? parseInt(currentSemesterIdStr as string, 10) : 0;

    console.info(`加载课表，学期ID: ${currentSemesterId}`);
    
    // 检查是否登录
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    const isLoggedIn = token && (token as string).length > 0;

    if (isLoggedIn && currentSemesterId > 0) {
      // 登录状态：优先从后端加载
      try {
        const result = await ApiService.getWeeklyCourses(this.currentWeek, currentSemesterId);
        if (result.code === 200 && result.data) {
          // 过滤当前学期的课程
          this.courses = result.data.filter((c: CourseModel) => {
            if (this.currentWeek < c.startWeek || this.currentWeek > c.endWeek) return false;
            if (c.weekType === 1 && this.currentWeek % 2 === 0) return false; // 单周
            if (c.weekType === 2 && this.currentWeek % 2 === 1) return false; // 双周
            return true;
          });
          console.info(`从后端加载了 ${this.courses.length} 门课程`);
          // 调试：打印每门课程的节次信息
          this.courses.forEach((c: CourseModel) => {
            const span = c.endSlot - c.startSlot + 1;
            console.info(`[课程] ${c.name}: dayOfWeek=${c.dayOfWeek}, startSlot=${c.startSlot}, endSlot=${c.endSlot}, 跨${span}节`);
          });
          // 同步到本地缓存
          await PreferencesUtil.put('courses_student', JSON.stringify(result.data));
          return;
        }
      } catch (e) {
        console.info('从后端加载课程失败: ' + (e as Error).message);
      }
    }

    // 未登录或后端加载失败：从本地加载
    const coursesKey = `courses_${this.userRole}`;
    const savedCourses = await PreferencesUtil.get(coursesKey, '');
    if (savedCourses && typeof savedCourses === 'string' && (savedCourses as string).length > 0) {
      try {
        const allCourses = JSON.parse(savedCourses as string) as CourseModel[];
        // 根据学期和当前周过滤课程
        this.courses = allCourses.filter((c: CourseModel) => {
          if (c.semesterId && c.semesterId !== currentSemesterId) return false;
          if (this.currentWeek < c.startWeek || this.currentWeek > c.endWeek) return false;
          if (c.weekType === 1 && this.currentWeek % 2 === 0) return false;
          if (c.weekType === 2 && this.currentWeek % 2 === 1) return false;
          return true;
        });
        console.info(`从本地加载了 ${this.courses.length} 门课程`);
        return;
      } catch (e) {
        console.error('解析本地课程数据失败: ' + (e as Error).message);
      }
    }
    
    // 没有任何数据，显示空课表
    this.courses = [];
    console.info('没有课程数据，显示空课表');
  }

  async syncFromServer(): Promise<void> {
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (!token || (token as string).length === 0) {
      return;
    }
    try {
      const result = await ApiService.getWeeklyCourses(this.currentWeek);
      if (result.code === 200 && result.data && result.data.length > 0) {
        this.courses = result.data;
      }
    } catch (e) {
      console.info('同步失败: ' + (e as Error).message);
    }
  }

  getSlotCount(): number {
    return this.timeSlots.length;
  }

  // 获取课表中最大的周几（1-7）
  getMaxDayOfWeek(): number {
    if (this.courses.length === 0) {
      return 7; // 没有课程时默认显示全部7天
    }
    let maxDay = 1;
    for (let i = 0; i < this.courses.length; i++) {
      if (this.courses[i].dayOfWeek > maxDay) {
        maxDay = this.courses[i].dayOfWeek;
      }
    }
    return maxDay;
  }

  // 获取应该显示的日期数组
  getVisibleDays(): string[] {
    if (!this.autoFitWeeks) {
      return AppConstants.WEEK_DAYS; // 关闭自动适配时显示全部7天
    }
    const maxDay = this.getMaxDayOfWeek();
    return AppConstants.WEEK_DAYS.slice(0, maxDay);
  }

  // 获取每天显示的宽度百分比
  getDayWidth(): string {
    const dayCount = this.getVisibleDays().length;
    return `${100 / dayCount}%`;
  }

  // 判断时间段属于哪个时段（上午、下午、晚上）
  getTimePeriod(slotIndex: number): string {
    // 根据时间段的开始时间判断时段
    const timeSlot = this.timeSlots[slotIndex];
    if (!timeSlot) return '上午';
    
    // 解析开始时间的小时数
    const hour = parseInt(timeSlot.startTime.split(':')[0], 10);
    
    // 13点前为上午，13-18点为下午，18点以后为晚上
    if (hour < 13) return '上午';
    if (hour < 18) return '下午';
    return '晚上';
  }

  // 判断是否需要显示时段区分条
  shouldShowTimeDivider(slotIndex: number): boolean {
    if (!this.showTimeDivider) return false;
    
    const currentPeriod = this.getTimePeriod(slotIndex);
    const prevPeriod = slotIndex > 0 ? this.getTimePeriod(slotIndex - 1) : '';
    
    // 只在时段变化时显示
    return currentPeriod !== prevPeriod;
  }

  // 给定时间格和星期几，返回该位置是否有课程(优先返回起始格课程)
  getCourseAt(slotIndex: number, dayIndex: number): CourseModel | null {
    const dayOfWeek = dayIndex + 1;
    const currentSlot = this.timeSlots[slotIndex]?.slot ?? (slotIndex + 1);
    for (let i = 0; i < this.courses.length; i++) {
      const c = this.courses[i];
      if (c.dayOfWeek === dayOfWeek && c.startSlot === currentSlot) {
        return c;
      }
    }
    return null;
  }

  // 判断某个单元格是否被跨越的课程占据(非起始格)
  isOccupiedBySpan(slotIndex: number, dayIndex: number): boolean {
    const dayOfWeek = dayIndex + 1;
    const currentSlot = this.timeSlots[slotIndex]?.slot ?? (slotIndex + 1);
    for (let i = 0; i < this.courses.length; i++) {
      const c = this.courses[i];
      if (c.dayOfWeek === dayOfWeek &&
        currentSlot > c.startSlot &&
        currentSlot <= c.endSlot) {
        return true;
      }
    }
    return false;
  }

  getCourseSpan(course: CourseModel): number {
    return course.endSlot - course.startSlot + 1;
  }

  // 获取课程显示颜色（确保颜色多样化）
  getCourseColor(course: CourseModel): string {
    // 如果颜色不是默认蓝色，直接返回
    if (course.color !== '#1E90FF' && course.color !== '#4A90D9') {
      return course.color;
    }
    // 根据课程名称哈希分配颜色
    let hash = 0;
    for (let i = 0; i < course.name.length; i++) {
      hash = ((hash << 5) - hash) + course.name.charCodeAt(i);
      hash = hash & hash;
    }
    const index = Math.abs(hash) % AppConstants.COURSE_COLORS.length;
    return AppConstants.COURSE_COLORS[index];
  }

  // 计算某行的实际高度（考虑跨节课程）
  getCellStyle(course: CourseModel): CellStyle {
    const span = this.getCourseSpan(course);
    const heightPx = span * ROW_HEIGHT - 4;
    const style: CellStyle = {
      height: `${heightPx}px` as string,
      bg: course.color,
    };
    return style;
  }

  // 打开课程编辑弹窗
  openCourseDialog(course: CourseModel): void {
    this.selectedCourse = course;
    this.editRemark = course.remark || '';
    this.editTeacher = course.teacher || '';
    this.editClassroom = course.classroom || '';
    this.showCourseDialog = true;
  }

  // 保存课程修改
  async saveCourse(): Promise<void> {
    if (!this.selectedCourse || this.isSaving) {
      return;
    }
    this.isSaving = true;

    // 更新本地数据
    const updatedCourse: CourseModel = {
      id: this.selectedCourse.id,
      name: this.selectedCourse.name,
      teacher: this.editTeacher,
      classroom: this.editClassroom,
      dayOfWeek: this.selectedCourse.dayOfWeek,
      startSlot: this.selectedCourse.startSlot,
      endSlot: this.selectedCourse.endSlot,
      startWeek: this.selectedCourse.startWeek,
      endWeek: this.selectedCourse.endWeek,
      weekType: this.selectedCourse.weekType,
      color: this.selectedCourse.color,
      remark: this.editRemark
    };

    // 更新courses数组
    const index = this.courses.findIndex(c => c.id === this.selectedCourse!.id);
    if (index >= 0) {
      this.courses[index] = updatedCourse;
    }

    // 尝试同步到后端
    const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
    if (token && (token as string).length > 0 && this.selectedCourse.id > 0) {
      try {
        await ApiService.updateCourse(this.selectedCourse.id, updatedCourse);
      } catch (e) {
        console.info('保存到后端失败，已保存到本地');
      }
    }

    this.isSaving = false;
    this.showCourseDialog = false;
    promptAction.showToast({ message: '保存成功' });
  }

  // 删除课程
  async deleteCourse(): Promise<void> {
    if (!this.selectedCourse || this.isSaving) {
      return;
    }
    
    promptAction.showDialog({
      title: '确认删除',
      message: `确定要删除「${this.selectedCourse.name}」吗？`,
      buttons: [
        { text: '取消', color: '#666666' },
        { text: '删除', color: '#F44336' }
      ]
    }).then(async (result) => {
      if (result.index === 1) {
        this.isSaving = true;
        
        const courseIdToDelete = this.selectedCourse!.id;
        
        // 从本地数组删除
        this.courses = this.courses.filter(c => c.id !== courseIdToDelete);
        
        // 保存到本地存储
        const coursesKey = `courses_${this.userRole}`;
        const savedCourses = await PreferencesUtil.get(coursesKey, '');
        if (savedCourses && typeof savedCourses === 'string' && (savedCourses as string).length > 0) {
          try {
            const allCourses = JSON.parse(savedCourses as string) as CourseModel[];
            const updatedCourses = allCourses.filter(c => c.id !== courseIdToDelete);
            await PreferencesUtil.put(coursesKey, JSON.stringify(updatedCourses));
            console.info(`已从本地存储删除课程，剩余 ${updatedCourses.length} 门`);
          } catch (e) {
            console.error('更新本地存储失败: ' + (e as Error).message);
          }
        }
        
        // 尝试从后端删除
        const token = await PreferencesUtil.get(AppConstants.KEY_TOKEN, '');
        if (token && (token as string).length > 0 && courseIdToDelete > 0) {
          try {
            await ApiService.deleteCourse(courseIdToDelete);
            console.info('从后端删除成功');
          } catch (e) {
            console.info('从后端删除失败: ' + (e as Error).message);
          }
        }
        
        this.isSaving = false;
        this.showCourseDialog = false;
        promptAction.showToast({ message: '已删除' });
      }
    });
  }

  build() {
    Column() {
      // ─── 顶部标题栏 ───
      Row() {
        // 身份信息
        Text(this.getRoleText())
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
          .backgroundColor($r('app.color.page_background'))
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(12)

        Text('课程表')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 12 })

        Blank()

        Button({ type: ButtonType.Normal }) {
          Text('⏰')
            .fontSize(18)
        }
        .width(36)
        .height(36)
        .backgroundColor($r('app.color.divider_color'))
        .borderRadius(18)
        .onClick(() => {
          router.pushUrl({ url: 'pages/TimeSettingsPage' });
        })
      }
      .width('100%')
      .height(48)
      .padding({ left: 14, right: 14 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.card_background'))

      // ─── 周次切换栏 ───
      Row() {
        Text('<')
          .fontSize(18)
          .fontColor(this.currentWeek > 1 ? '#1E90FF' : '#CCCCCC')
          .onClick(() => { if (this.currentWeek > 1) { this.currentWeek--; this.loadCourses(); } })

        Text(`第 ${this.currentWeek} 周`)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .margin({ left: 14, right: 14 })

        Text('>')
          .fontSize(18)
          .fontColor(this.currentWeek < 20 ? '#1E90FF' : '#CCCCCC')
          .onClick(() => { if (this.currentWeek < 20) { this.currentWeek++; this.loadCourses(); } })

        Blank()

        if (this.selectedDay >= 0) {
          Text('全部')
            .fontSize(12)
            .fontColor($r('app.color.primary_color'))
            .padding({ left: 12, right: 12, top: 4, bottom: 4 })
            .backgroundColor('#E8F4FD')
            .borderRadius(10)
            .onClick(() => { this.selectedDay = -1; })
        }

        Text(this.courses.length > 0 ? `${this.courses.length}门课` : '无课程')
          .fontSize(12)
          .fontColor($r('app.color.text_hint'))
          .margin({ left: 8 })
      }
      .width('100%')
      .height(42)
      .padding({ left: 14, right: 14 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.card_background'))

      Divider().color('#EEEEEE').height(1)

      // ─── 星期标题行 ───
      Row() {
        // 空白角
        Column()
          .width(TIME_WIDTH)
          .height(DAY_HEADER_H)

        // 星期列容器
        Row() {
          ForEach(this.getVisibleDays(), (day: string, index: number) => {
            Text(day)
              .fontSize(12)
              .fontColor(this.selectedDay === index ? '#FFFFFF' : '#666666')
              .fontWeight(this.selectedDay === index ? FontWeight.Bold : FontWeight.Normal)
              .backgroundColor(this.selectedDay === index ? '#1E90FF' : '#FAFAFA')
              .borderRadius(4)
              .height(DAY_HEADER_H)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .onClick(() => {
                this.selectedDay = this.selectedDay === index ? -1 : index;
              })
          })
        }
        .layoutWeight(1)
        .height(DAY_HEADER_H)
      }
      .width('100%')
      .height(DAY_HEADER_H)
      .backgroundColor($r('app.color.card_background'))
      .alignItems(VerticalAlign.Center)

      Divider().color('#EEEEEE').height(1)

      // ─── 课程网格主体 (可滚动) ───
      if (this.courses.length === 0) {
        // 空课表状态 - 显示背景图和提示
        Column() {
          Image($r('app.media.empty_schedule_bg'))
            .width('100%')
            .height('100%')
            .objectFit(ImageFit.Contain)
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        Scroll() {
          Stack({ alignContent: Alignment.TopStart }) {
            // 底层：课表网格
            Column() {
              ForEach(this.timeSlots, (slot: TimeSlotModel, slotIndex: number) => {
                Column() {
                  // 时间区分条
                  if (this.shouldShowTimeDivider(slotIndex)) {
                    Row() {
                      Text(this.getTimePeriod(slotIndex))
                        .fontSize(12)
                        .fontColor($r('app.color.text_secondary'))
                        .fontWeight(FontWeight.Medium)
                    }
                    .width('100%')
                    .height(28)
                    .backgroundColor($r('app.color.page_background'))
                    .justifyContent(FlexAlign.Start)
                    .padding({ left: 14 })
                  }

                  Row() {
                    // 时间标签
                    Column() {
                      Text(slot.startTime)
                        .fontSize(11)
                        .fontColor($r('app.color.text_hint'))
                    }
                    .width(TIME_WIDTH)
                    .height(ROW_HEIGHT)
                    .justifyContent(FlexAlign.Start)
                    .padding({ top: 2 })
                    .border({ width: { bottom: 0.5 }, color: $r('app.color.divider_color') })    

                    // 课程列容器
                    Row() {
                      // 7 天课程格
                      ForEach(this.getVisibleDays(), (day: string, dayIndex: number) => {        
                        // 检查是否被选中日过滤
                        if (this.selectedDay >= 0 && this.selectedDay !== dayIndex) {
                          // 仍然渲染但为空
                          Column() {
                          }
                          .height(ROW_HEIGHT)

                          .border({ width: { right: 0.5, bottom: 0.5 }, color: $r('app.color.divider_color') })
                          .backgroundColor($r('app.color.page_background'))
                          .layoutWeight(1)
                        } else {
                          this.buildCell(slotIndex, dayIndex)
                        }
                      })
                    }
                    .layoutWeight(1)
                    .onAreaChange((oldValue: Area, newValue: Area) => {
                      // 获取课程列容器的宽度，计算每个格子的宽度
                      const width = Number(newValue.width);
                      if (width > 0) {
                        this.gridWidth = width;
                        this.cellWidth = width / this.getVisibleDays().length;
                      }
                    })
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Top)
                  .backgroundColor($r('app.color.card_background'))
                }
                .width('100%')
              })
            }
            .width('100%')

            // 上层：课程卡片层
            Column() {
              this.courseCardsLayer()
            }
            .width('100%')
            .hitTestBehavior(HitTestMode.Transparent)
          }
          .width('100%')
          .onAreaChange((oldValue: Area, newValue: Area) => {
            // 获取 Stack 的位置，用于计算课程卡片的起始 X 位置
            this.gridStartX = TIME_WIDTH;
          })
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .layoutWeight(1)
        .edgeEffect(EdgeEffect.None)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.card_background'))
    .bindSheet($$this.showCourseDialog, this.courseEditDialog(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false,
      showClose: false
    })
  }

  @Builder
  buildCell(slotIndex: number, dayIndex: number) {
    // 底层：空白格子（固定高度）
    Column() {
    }
    .width('100%')
    .height(ROW_HEIGHT)
    .border({ width: { right: 0.5, bottom: 0.5 }, color: $r('app.color.divider_color') })
    .backgroundColor(this.isOccupiedBySpan(slotIndex, dayIndex) ? Color.Transparent : $r('app.color.card_background'))
    .layoutWeight(1)
  }

  // 课程卡片层（使用绝对定位）
  @Builder
  courseCardsLayer() {
    // 遍历所有课程，使用绝对定位放置课程卡片
    ForEach(this.getAllCoursesForCurrentView(), (course: CourseModel) => {
      if (this.cellWidth > 0) {
        Column() {
          Text(course.name)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          if (this.getCourseSpan(course) > 1 || course.classroom.length > 0) {
            Text(course.classroom)
              .fontSize(10)
              .fontColor('#FFFFFF')
              .opacity(0.85)
              .maxLines(1)
              .margin({ top: 2 })
          }
        }
        .width(this.cellWidth - 6)
        .height(this.getCourseSpan(course) * ROW_HEIGHT - 4)
        .padding({ left: 4, right: 4, top: 4 })
        .backgroundColor(this.getCourseColor(course))
        .borderRadius(4)
        .alignItems(HorizontalAlign.Start)
        .position({
          x: this.gridStartX + (course.dayOfWeek - 1) * this.cellWidth + 2,
          y: this.getCourseCardY(course)
        })
        .onClick(() => {
          this.openCourseDialog(course);
        })
      }
    })
  }

  // 获取当前视图中的所有课程（用于渲染课程卡片层）
  getAllCoursesForCurrentView(): CourseModel[] {
    const result: CourseModel[] = [];
    const visibleDays = this.getVisibleDays();
    
    for (let dayIndex = 0; dayIndex < visibleDays.length; dayIndex++) {
      for (let slotIndex = 0; slotIndex < this.timeSlots.length; slotIndex++) {
        const course = this.getCourseAt(slotIndex, dayIndex);
        if (course !== null) {
          // 检查是否已经添加过（避免重复添加跨节课程）
          const alreadyAdded = result.some(c => 
            c.name === course.name && 
            c.dayOfWeek === course.dayOfWeek && 
            c.startSlot === course.startSlot
          );
          if (!alreadyAdded) {
            result.push(course);
          }
        }
      }
    }
    return result;
  }

  // 计算课程卡片的 Y 位置
  getCourseCardY(course: CourseModel): number {
    // startSlot 是从 1 开始的课程节次，转换为从 0 开始的 slotIndex
    const startSlotIndex = course.startSlot - 1;
    let y = 0;
    
    // 累加前面所有行的高度
    for (let i = 0; i < startSlotIndex; i++) {
      // 加上时间区分条高度（如果有）
      if (this.shouldShowTimeDivider(i)) {
        y += 28;
      }
      // 加上当前行的高度
      y += ROW_HEIGHT;
    }
    
    // 加上当前行的时间区分条高度（如果有）
    if (this.shouldShowTimeDivider(startSlotIndex)) {
      y += 28;
    }
    
    return y + 2; // 加上一点边距
  }

  // 课程编辑弹窗
  @Builder
  courseEditDialog() {
    Column() {
      // 标题栏
      Row() {
        Text(this.selectedCourse?.name || '课程详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
        
        Text('×')
          .fontSize(24)
          .fontColor($r('app.color.text_secondary'))
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .onClick(() => { this.showCourseDialog = false; })
      }
      .width('100%')
      .margin({ bottom: 20 })

      // 课程信息
      Column() {
        // 教师
        Row() {
          Text('教师')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .width(60)
          TextInput({ text: this.editTeacher, placeholder: '请输入教师姓名' })
            .layoutWeight(1)
            .height(40)
            .backgroundColor($r('app.color.page_background'))
            .borderRadius(8)
            .onChange((value: string) => { this.editTeacher = value; })
        }
        .width('100%')
        .margin({ bottom: 16 })

        // 教室
        Row() {
          Text('教室')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .width(60)
          TextInput({ text: this.editClassroom, placeholder: '请输入教室' })
            .layoutWeight(1)
            .height(40)
            .backgroundColor($r('app.color.page_background'))
            .borderRadius(8)
            .onChange((value: string) => { this.editClassroom = value; })
        }
        .width('100%')
        .margin({ bottom: 16 })

        // 备注
        Row() {
          Text('备注')
            .fontSize(14)
            .fontColor($r('app.color.text_secondary'))
            .width(60)
        }
        .width('100%')
        .margin({ bottom: 8 })

        TextArea({ text: this.editRemark, placeholder: '请输入备注信息' })
          .width('100%')
          .height(80)
          .backgroundColor($r('app.color.page_background'))
          .borderRadius(8)
          .onChange((value: string) => { this.editRemark = value; })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      // 时间信息
      Column() {
        Text(`时间：${AppConstants.WEEK_DAYS[(this.selectedCourse?.dayOfWeek ?? 1) - 1]} 第${this.selectedCourse?.startSlot}-${this.selectedCourse?.endSlot}节`)
          .fontSize(12)
          .fontColor($r('app.color.text_hint'))
        Text(`周次：第${this.selectedCourse?.startWeek}-${this.selectedCourse?.endWeek}周 ${this.selectedCourse?.weekType === 1 ? '(单周)' : this.selectedCourse?.weekType === 2 ? '(双周)' : '(每周)'}`)
          .fontSize(12)
          .fontColor($r('app.color.text_hint'))
          .margin({ top: 4 })
      }
      .width('100%')
      .margin({ top: 16, bottom: 20 })
      .alignItems(HorizontalAlign.Start)

      // 按钮
      Row() {
        Button('删除')
          .fontSize(14)
          .fontColor('#F44336')
          .backgroundColor($r('app.color.card_background'))
          .border({ width: 1, color: '#F44336' })
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.deleteCourse(); })

        Blank().width(16)

        Button(this.isSaving ? '保存中...' : '保存')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#1E90FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .enabled(!this.isSaving)
          .onClick(() => { this.saveCourse(); })
      }
      .width('100%')
    }
    .width('85%')
    .padding(20)
    .backgroundColor($r('app.color.card_background'))
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }
}

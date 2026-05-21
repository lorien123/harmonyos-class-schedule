import { promptAction, router } from '@kit.ArkUI';
import { AppConstants } from '../constants/AppConstants';
import { TimeSlotModel } from '../model/TimeSlotModel';
import { PreferencesUtil } from '../utils/PreferencesUtil';

@Entry
@Component
struct TimeSettingsPage {
  @State timeSlots: TimeSlotModel[] = [];
  @State enableLink: boolean = true; // 是否启用联动
  @State defaultDuration: number = 50; // 默认课程时长（分钟）

  aboutToAppear(): void {
    this.loadSlots();
  }

  async loadSlots(): Promise<void> {
    const saved = await PreferencesUtil.get(AppConstants.KEY_TIME_SLOTS, '');
    if (saved && typeof saved === 'string' && (saved as string).length > 0) {
      try {
        this.timeSlots = JSON.parse(saved as string) as TimeSlotModel[];
        return;
      } catch (e) {
        // fall through
      }
    }
    this.timeSlots = JSON.parse(JSON.stringify(AppConstants.getDefaultTimeSlots())) as TimeSlotModel[];
  }

  async saveSlots(): Promise<void> {
    await PreferencesUtil.put(AppConstants.KEY_TIME_SLOTS, JSON.stringify(this.timeSlots));
    promptAction.showToast({ message: '时间段已保存' });
    router.back();
  }

  parseTime(str: string): number {
    const parts = str.split(':');
    if (parts.length === 2) {
      return parseInt(parts[0]) * 60 + parseInt(parts[1]);
    }
    return 0;
  }

  formatTime(minutes: number): string {
    const h = Math.floor(minutes / 60) % 24;
    const m = minutes % 60;
    return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
  }

  updateStartTime(index: number, value: string): void {
    const slot = this.timeSlots[index];
    const oldStartMinutes = this.parseTime(slot.startTime);
    const newStartMinutes = this.parseTime(value);
    const diff = newStartMinutes - oldStartMinutes;

    slot.startTime = value;

    if (this.enableLink) {
      // 联动更新：当前节课的结束时间也跟着移动
      const oldEndMinutes = this.parseTime(slot.endTime);
      slot.endTime = this.formatTime(oldEndMinutes + diff);

      // 联动更新后续所有课程
      for (let i = index + 1; i < this.timeSlots.length; i++) {
        const nextSlot = this.timeSlots[i];
        const nextStart = this.parseTime(nextSlot.startTime);
        const nextEnd = this.parseTime(nextSlot.endTime);
        nextSlot.startTime = this.formatTime(nextStart + diff);
        nextSlot.endTime = this.formatTime(nextEnd + diff);
      }
    }

    // 触发UI更新
    const newSlot: TimeSlotModel = {
      slot: slot.slot,
      startTime: slot.startTime,
      endTime: slot.endTime
    };
    this.timeSlots[index] = newSlot;
  }

  updateEndTime(index: number, value: string): void {
    const slot = this.timeSlots[index];
    slot.endTime = value;

    if (this.enableLink && index < this.timeSlots.length - 1) {
      // 联动更新：下一节课的开始时间 = 当前节课的结束时间
      const endMinutes = this.parseTime(value);
      const nextSlot = this.timeSlots[index + 1];
      const duration = this.parseTime(nextSlot.endTime) - this.parseTime(nextSlot.startTime);
      nextSlot.startTime = value;
      nextSlot.endTime = this.formatTime(endMinutes + duration);

      // 继续联动后续课程
      for (let i = index + 2; i < this.timeSlots.length; i++) {
        const prevSlot = this.timeSlots[i - 1];
        const currSlot = this.timeSlots[i];
        const currDuration = this.parseTime(currSlot.endTime) - this.parseTime(currSlot.startTime);
        currSlot.startTime = prevSlot.endTime;
        currSlot.endTime = this.formatTime(this.parseTime(prevSlot.endTime) + currDuration);
      }
    }

    const newSlot: TimeSlotModel = {
      slot: slot.slot,
      startTime: slot.startTime,
      endTime: slot.endTime
    };
    this.timeSlots[index] = newSlot;
  }

  // 添加时间段
  addTimeSlot(): void {
    const lastSlot = this.timeSlots[this.timeSlots.length - 1];
    const lastEndMinutes = this.parseTime(lastSlot.endTime);
    const duration = this.parseTime(lastSlot.endTime) - this.parseTime(lastSlot.startTime);
    
    const newSlot: TimeSlotModel = {
      slot: this.timeSlots.length + 1,
      startTime: lastSlot.endTime,
      endTime: this.formatTime(lastEndMinutes + duration)
    };
    
    this.timeSlots.push(newSlot);
    promptAction.showToast({ message: `已添加第${newSlot.slot}节` });
  }

  // 删除时间段
  removeTimeSlot(index: number): void {
    if (this.timeSlots.length <= 1) {
      promptAction.showToast({ message: '至少保留一个时间段' });
      return;
    }
    
    this.timeSlots.splice(index, 1);
    
    // 重新编号
    for (let i = 0; i < this.timeSlots.length; i++) {
      this.timeSlots[i].slot = i + 1;
    }
    
    promptAction.showToast({ message: '已删除' });
  }

  build() {
    Column() {
      // 标题栏
      Row() {
        Text('←')
          .fontSize(20)
          .fontColor('#1E90FF')
          .onClick(() => { router.back(); })

        Text('课程时间段设置')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#212121')
          .margin({ left: 8 })

        Blank()

        // 添加按钮
        Text('+')
          .fontSize(24)
          .fontColor('#1E90FF')
          .margin({ right: 16 })
          .onClick(() => { this.addTimeSlot(); })

        Text('保存')
          .fontSize(15)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Medium)
          .backgroundColor('#1E90FF')
          .borderRadius(16)
          .padding({ left: 16, right: 16, top: 6, bottom: 6 })
          .onClick(() => { this.saveSlots(); })
      }
      .width('100%')
      .height(52)
      .padding({ left: 14, right: 14 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#FFFFFF')

      Divider().color('#EEEEEE')

      // 联动开关
      Row() {
        Text('时间联动')
          .fontSize(14)
          .fontColor('#666666')
          .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.enableLink })
          .onChange((isOn: boolean) => {
            this.enableLink = isOn;
          })
      }
      .width('100%')
      .height(48)
      .padding({ left: 16, right: 16 })
      .backgroundColor('#FFFFFF')

      // 提示
      Text(this.enableLink ? 
        '联动已开启：调整一节课时间，后续课程自动跟随调整' : 
        '联动已关闭：各节课时间独立调整')
        .fontSize(12)
        .fontColor('#999999')
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor('#FFF9E6')

      // 时间段列表
      List() {
        ForEach(this.timeSlots, (slot: TimeSlotModel, index: number) => {
          ListItem() {
            Row() {
              Text(`第${slot.slot}节`)
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor('#212121')
                .width(50)

              // 开始时间
              TextInput({ text: slot.startTime })
                .fontSize(14)
                .fontColor('#212121')
                .width(70)
                .height(36)
                .type(InputType.Normal)
                .backgroundColor('#F5F5F5')
                .borderRadius(8)
                .textAlign(TextAlign.Center)
                .onChange((value: string) => {
                  if (value.length === 5 && value.indexOf(':') === 2) {
                    this.updateStartTime(index, value);
                  }
                })
                .maxLength(5)

              Text('~')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ left: 8, right: 8 })

              // 结束时间
              TextInput({ text: slot.endTime })
                .fontSize(14)
                .fontColor('#212121')
                .width(70)
                .height(36)
                .type(InputType.Normal)
                .backgroundColor('#F5F5F5')
                .borderRadius(8)
                .textAlign(TextAlign.Center)
                .onChange((value: string) => {
                  if (value.length === 5 && value.indexOf(':') === 2) {
                    this.updateEndTime(index, value);
                  }
                })
                .maxLength(5)

              // 快捷调整
              Text('+5')
                .fontSize(11)
                .fontColor('#1E90FF')
                .padding({ left: 6, right: 6, top: 3, bottom: 3 })
                .backgroundColor('#E8F4FD')
                .borderRadius(4)
                .margin({ left: 6 })
                .onClick(() => {
                  let s = this.parseTime(slot.startTime);
                  let e = this.parseTime(slot.endTime);
                  s += 5;
                  e += 5;
                  this.updateStartTime(index, this.formatTime(s));
                  this.timeSlots[index].endTime = this.formatTime(e);
                })

              // 删除按钮
              Text('×')
                .fontSize(18)
                .fontColor('#FF4444')
                .margin({ left: 8 })
                .onClick(() => { this.removeTimeSlot(index); })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })
            .alignItems(VerticalAlign.Center)
            .backgroundColor('#FFFFFF')
          }
        })
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor('#F5F5F5')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}

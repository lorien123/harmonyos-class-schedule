import { promptAction, router } from '@kit.ArkUI';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService, UserInfo } from '../service/ApiService';

@Entry
@Component
struct UserDetailPage {
  @Consume('profileRefreshKey') profileRefreshKey: number;
  @State nickname: string = '用户';
  @State schoolInfo: string = '重庆财经学院';
  @State avatarUrl: string = '';
  @State studentId: string = '';
  @State department: string = '';
  @State major: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State isLoading: boolean = true;
  @State isSaving: boolean = false;

  // 编辑状态
  @State showSchoolPicker: boolean = false;
  @State showEditDialog: boolean = false;
  @State editField: string = '';
  @State editTitle: string = '';
  @State editValue: string = '';

  // 学校搜索
  @State schoolSearchText: string = '';
  @State filteredSchools: string[] = [];

  // 中国大学列表
  private allSchools: string[] = [
    '重庆财经学院', '重庆大学', '西南大学', '重庆邮电大学', '重庆交通大学',
    '重庆师范大学', '四川外国语大学', '四川美术学院', '重庆医科大学', '重庆理工大学',
    '北京大学', '清华大学', '中国人民大学', '北京师范大学', '北京航空航天大学',
    '复旦大学', '上海交通大学', '同济大学', '华东师范大学', '上海财经大学',
    '浙江大学', '南京大学', '东南大学', '中国科学技术大学', '武汉大学',
    '华中科技大学', '中山大学', '华南理工大学', '四川大学', '电子科技大学',
    '西安交通大学', '西北工业大学', '兰州大学', '东北大学', '大连理工大学',
    '吉林大学', '哈尔滨工业大学', '南开大学', '天津大学', '山东大学',
    '厦门大学', '中南大学', '湖南大学', '郑州大学', '中国海洋大学',
    '深圳大学', '苏州大学', '江南大学', '东华大学', '南京航空航天大学',
    '中国农业大学', '北京理工大学', '中央民族大学', '中国政法大学', '北京外国语大学',
    '上海外国语大学', '上海大学', '华东理工大学', '南京师范大学', '华中师范大学',
    '西南交通大学', '西南财经大学', '成都理工大学', '云南大学', '贵州大学',
    '广西大学', '海南大学', '西藏大学', '青海大学', '宁夏大学',
    '新疆大学', '内蒙古大学', '山西大学', '河北大学', '河南大学',
    '安徽大学', '江西财经大学', '福州大学', '广东工业大学', '南方科技大学'
  ];

  async aboutToAppear(): Promise<void> {
    await this.loadUserInfo();
    this.filteredSchools = this.allSchools;
  }

  async loadUserInfo(): Promise<void> {
    const info = await PreferencesUtil.get(AppConstants.KEY_USER_INFO, '');
    if (info && (info as string).length > 0) {
      try {
        const user: UserInfo = JSON.parse(info as string) as UserInfo;
        this.nickname = user.nickname || '用户';
        this.schoolInfo = user.schoolName || '重庆财经学院';
        this.avatarUrl = user.avatar || '';
        this.studentId = user.studentId || '';
        this.department = user.department || '';
        this.major = user.major || '';
        this.phone = user.phone || '';
        this.email = user.email || '';
      } catch (e) {
        // ignore
      }
    }
    this.isLoading = false;
  }

  filterSchools(): void {
    if (!this.schoolSearchText || this.schoolSearchText.length === 0) {
      this.filteredSchools = this.allSchools;
    } else {
      this.filteredSchools = this.allSchools.filter((s: string) =>
        s.toLowerCase().includes(this.schoolSearchText.toLowerCase())
      );
    }
  }

  openEditDialog(field: string, title: string, currentValue: string): void {
    this.editField = field;
    this.editTitle = title;
    this.editValue = currentValue;
    this.showEditDialog = true;
  }

  async saveEdit(): Promise<void> {
    if (this.isSaving) return;
    this.isSaving = true;

    // 更新本地状态
    switch (this.editField) {
      case 'department':
        this.department = this.editValue;
        break;
      case 'major':
        this.major = this.editValue;
        break;
      case 'phone':
        this.phone = this.editValue;
        break;
      case 'email':
        this.email = this.editValue;
        break;
    }

    // 保存到本地存储
    const info = await PreferencesUtil.get(AppConstants.KEY_USER_INFO, '');
    if (info && (info as string).length > 0) {
      try {
        const user: UserInfo = JSON.parse(info as string) as UserInfo;
        if (this.editField === 'department') user.department = this.editValue;
        else if (this.editField === 'major') user.major = this.editValue;
        else if (this.editField === 'phone') user.phone = this.editValue;
        else if (this.editField === 'email') user.email = this.editValue;
        await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(user));
      } catch (e) {
        // ignore
      }
    }

    // 尝试同步到后端
    try {
      const updateData: Partial<UserInfo> = {};
      if (this.editField === 'department') updateData.department = this.editValue;
      else if (this.editField === 'major') updateData.major = this.editValue;
      else if (this.editField === 'phone') updateData.phone = this.editValue;
      else if (this.editField === 'email') updateData.email = this.editValue;
      await ApiService.updateUserInfo(updateData);
    } catch (e) {
      // 后端同步失败，本地已保存
    }

    this.isSaving = false;
    this.showEditDialog = false;
    this.profileRefreshKey++; // 触发父页面刷新
    promptAction.showToast({ message: '保存成功' });
  }

  async saveSchool(school: string): Promise<void> {
    this.schoolInfo = school;
    this.showSchoolPicker = false;

    // 保存到本地
    const info = await PreferencesUtil.get(AppConstants.KEY_USER_INFO, '');
    if (info && (info as string).length > 0) {
      try {
        const user: UserInfo = JSON.parse(info as string) as UserInfo;
        user.schoolName = school;
        await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(user));
      } catch (e) {
        // ignore
      }
    }

    // 同步到后端
    try {
      await ApiService.updateUserInfo({ schoolName: school });
    } catch (e) {
      // ignore
    }
    
    this.profileRefreshKey++; // 触发父页面刷新
    promptAction.showToast({ message: '保存成功' });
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

        Text('个人信息')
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
          // 头像区域
          Column() {
            Stack() {
              if (this.avatarUrl && this.avatarUrl.length > 0) {
                Image(this.avatarUrl)
                  .width(72)
                  .height(72)
                  .borderRadius(36)
                  .objectFit(ImageFit.Cover)
              } else {
                Column() {
                  Text('U')
                    .fontSize(28)
                    .fontColor('#999999')
                }
                .width(72)
                .height(72)
                .borderRadius(36)
                .backgroundColor('#F0F0F0')
                .justifyContent(FlexAlign.Center)
              }
            }
            .width(72)
            .height(72)
            .borderRadius(36)

            Text(this.nickname)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#212121')
              .margin({ top: 12 })
          }
          .width('100%')
          .padding({ top: 20, bottom: 20 })

          // 基本信息
          Column() {
            Text('基本信息')
              .fontSize(14)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 8 })

            this.InfoRow('学校', this.schoolInfo, true, () => {
              this.schoolSearchText = '';
              this.filteredSchools = this.allSchools;
              this.showSchoolPicker = true;
            })
            this.InfoRow('院系', this.department || '未设置', true, () => {
              this.openEditDialog('department', '院系', this.department);
            })
            this.InfoRow('专业', this.major || '未设置', true, () => {
              this.openEditDialog('major', '专业', this.major);
            })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ left: 16, right: 16 })

          // 联系方式
          Column() {
            Text('联系方式')
              .fontSize(14)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 8 })

            this.InfoRow('手机', this.phone || '未绑定', true, () => {
              this.openEditDialog('phone', '手机号', this.phone);
            })
            this.InfoRow('邮箱', this.email || '未绑定', true, () => {
              this.openEditDialog('email', '邮箱', this.email);
            })
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ left: 16, right: 16, top: 16 })

          // 账号信息
          Column() {
            Text('账号信息')
              .fontSize(14)
              .fontColor('#999999')
              .width('100%')
              .margin({ bottom: 8 })

            Row() {
              Text('登录方式')
                .fontSize(14)
                .fontColor('#666666')
                .layoutWeight(1)

              Text('华为账号')
                .fontSize(14)
                .fontColor('#212121')
            }
            .width('100%')
            .height(44)
          }
          .width('100%')
          .padding(16)
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ left: 16, right: 16, top: 16 })

          // 退出登录
          Button('退出登录')
            .width('92%')
            .height(44)
            .backgroundColor('#FFFFFF')
            .fontColor('#FF5252')
            .borderRadius(12)
            .margin({ top: 24 })
            .onClick(async () => {
              promptAction.showDialog({
                title: '确认退出',
                message: '确定要退出登录吗？',
                buttons: [
                  { text: '取消', color: '#666666' },
                  { text: '退出', color: '#FF5252' }
                ]
              }).then(async (result) => {
                if (result.index === 1) {
                  await PreferencesUtil.remove(AppConstants.KEY_TOKEN);
                  await PreferencesUtil.remove(AppConstants.KEY_USER_INFO);
                  promptAction.showToast({ message: '已退出登录' });
                  router.back();
                }
              });
            })
        }
        .width('100%')
        .margin({ bottom: 40 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .bindSheet($$this.showSchoolPicker, this.schoolPickerSheet(), {
      height: SheetSize.LARGE,
      backgroundColor: Color.White,
      dragBar: true
    })
    .bindSheet($$this.showEditDialog, this.editDialogSheet(), {
      height: SheetSize.FIT_CONTENT,
      backgroundColor: Color.Transparent,
      dragBar: false
    })
  }

  @Builder
  InfoRow(title: string, value: string, showArrow: boolean, onClick: () => void) {
    Row() {
      Text(title)
        .fontSize(14)
        .fontColor('#666666')
        .width(60)

      Text(value)
        .fontSize(14)
        .fontColor('#212121')
        .layoutWeight(1)
        .textAlign(TextAlign.End)

      if (showArrow) {
        Text('>')
          .fontSize(14)
          .fontColor('#CCCCCC')
          .margin({ left: 8 })
      }
    }
    .width('100%')
    .height(44)
    .onClick(onClick)
  }

  @Builder
  schoolPickerSheet() {
    Column() {
      TextInput({ text: this.schoolSearchText, placeholder: '搜索学校' })
        .width('100%')
        .height(44)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .margin({ bottom: 12 })
        .onChange((value: string) => {
          this.schoolSearchText = value;
          this.filterSchools();
        })

      List() {
        ForEach(this.filteredSchools, (school: string) => {
          ListItem() {
            Row() {
              Text(school)
                .fontSize(14)
                .fontColor(school === this.schoolInfo ? '#1E90FF' : '#212121')
                .layoutWeight(1)

              if (school === this.schoolInfo) {
                Text('✓')
                  .fontSize(16)
                  .fontColor('#1E90FF')
              }
            }
            .width('100%')
            .height(44)
            .padding({ left: 8, right: 8 })
            .onClick(() => {
              this.saveSchool(school);
            })
          }
        })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Auto)
    }
    .width('100%')
    .height('100%')
    .padding(16)
  }

  @Builder
  editDialogSheet() {
    Column() {
      Text('设置' + this.editTitle)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 16 })

      TextInput({ text: this.editValue, placeholder: '请输入' + this.editTitle })
        .width('100%')
        .height(44)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .onChange((value: string) => { this.editValue = value; })

      Row() {
        Button('取消')
          .fontSize(14)
          .fontColor('#666666')
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .onClick(() => { this.showEditDialog = false; })

        Blank().width(12)

        Button(this.isSaving ? '保存中...' : '保存')
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor('#1E90FF')
          .borderRadius(8)
          .layoutWeight(1)
          .height(44)
          .enabled(!this.isSaving)
          .onClick(() => { this.saveEdit(); })
      }
      .width('100%')
      .margin({ top: 16 })
    }
    .width('85%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .shadow({ radius: 20, color: '#00000030', offsetX: 0, offsetY: 10 })
  }
}

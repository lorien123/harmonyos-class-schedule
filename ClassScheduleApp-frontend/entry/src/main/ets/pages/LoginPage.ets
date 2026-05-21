import { promptAction, router } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { AppConstants } from '../constants/AppConstants';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { ApiService, Semester } from '../service/ApiService';
import { httpUtil } from '../utils/HttpUtil';
import { authentication } from '@kit.AccountKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

const TAG = 'LoginPage';
const DOMAIN = 0x0002;

// 错误码枚举
enum AuthErrorCode {
  FINGERPRINT_ERROR = 1001500001,
  REQUEST_IN_PROGRESS = 1001500002,
  SCOPE_NOT_SUPPORTED = 1001500003,
  USER_NOT_LOGIN = 1001502001,
  APP_NOT_AUTHORIZED = 1001502002,
  INVALID_PARAM = 1001502003,
  NETWORK_ERROR = 1001502005,
  INTERNAL_ERROR = 1001502009,
  USER_CANCELLED = 1001502012,
  PERMISSION_DENIED = 1001502014,
  SYSTEM_ERROR = 12300001
}

// 登录方式枚举
enum LoginMode {
  HUAWEI = 'huawei',
  PASSWORD = 'password',
  REGISTER = 'register'
}

@Entry
@Component
struct LoginPage {
  @State isLoading: boolean = false;
  @State loginMode: LoginMode = LoginMode.PASSWORD;
  @State username: string = '';
  @State password: string = '';
  @State isPasswordVisible: boolean = false;
  // 注册相关
  @State regUsername: string = '';
  @State regPassword: string = '';
  @State regConfirmPassword: string = '';
  @State regNickname: string = '';
  @State regSchool: string = ''; // 学校
  @State isRegPasswordVisible: boolean = false;
  @State isRegConfirmPasswordVisible: boolean = false;

  build() {
    Column() {
      // 标题区域
      Column() {
        Text('登录课刻')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))

        Text('登录后可同步课表数据到云端')
          .fontSize(13)
          .fontColor($r('app.color.text_hint'))
          .margin({ top: 6 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
      .margin({ top: 40, bottom: 24 })

      // 登录方式切换
      Row() {
        Text('账号登录')
          .fontSize(14)
          .fontColor(this.loginMode === LoginMode.PASSWORD ? $r('app.color.primary_color') : $r('app.color.text_secondary'))
          .fontWeight(this.loginMode === LoginMode.PASSWORD ? FontWeight.Bold : FontWeight.Normal)
          .padding({ bottom: 8 })
          .borderWidth({ bottom: this.loginMode === LoginMode.PASSWORD ? 2 : 0 })
          .borderColor($r('app.color.primary_color'))
          .onClick(() => { this.loginMode = LoginMode.PASSWORD; })

        Blank().width(20)

        Text('注册')
          .fontSize(14)
          .fontColor(this.loginMode === LoginMode.REGISTER ? $r('app.color.primary_color') : $r('app.color.text_secondary'))
          .fontWeight(this.loginMode === LoginMode.REGISTER ? FontWeight.Bold : FontWeight.Normal)
          .padding({ bottom: 8 })
          .borderWidth({ bottom: this.loginMode === LoginMode.REGISTER ? 2 : 0 })
          .borderColor($r('app.color.primary_color'))
          .onClick(() => { this.loginMode = LoginMode.REGISTER; })
      }
      .width('100%')
      .padding({ left: 32, right: 32 })
      .margin({ bottom: 20 })

      // 登录区域
      if (this.loginMode === LoginMode.PASSWORD) {
        // 账号密码登录区域
        this.PasswordLoginArea()
      } else {
        // 注册区域
        this.RegisterArea()
      }

      Blank()

      // 底部提示
      Text('登录即表示同意《用户协议》和《隐私政策》')
        .fontSize(11)
        .fontColor($r('app.color.text_hint'))
        .margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }

  // 注册区域
  @Builder
  RegisterArea() {
    Column() {
      // 用户名输入框
      Column() {
        TextInput({ placeholder: '请输入账号', text: $$this.regUsername })
          .width('100%')
          .height(48)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(8)
          .placeholderColor($r('app.color.text_hint'))
          .fontColor($r('app.color.text_primary'))
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 昵称输入框
      Column() {
        TextInput({ placeholder: '请输入昵称（选填）', text: $$this.regNickname })
          .width('100%')
          .height(48)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(8)
          .placeholderColor($r('app.color.text_hint'))
          .fontColor($r('app.color.text_primary'))
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 学校输入框
      Column() {
        TextInput({ placeholder: '请输入学校名称', text: $$this.regSchool })
          .width('100%')
          .height(48)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(8)
          .placeholderColor($r('app.color.text_hint'))
          .fontColor($r('app.color.text_primary'))
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 密码输入框
      Column() {
        Row() {
          if (this.isRegPasswordVisible) {
            TextInput({ placeholder: '请输入密码', text: $$this.regPassword })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Normal)
              .padding({ left: 16, right: 48 })
          } else {
            TextInput({ placeholder: '请输入密码', text: $$this.regPassword })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Password)
              .padding({ left: 16, right: 48 })
          }
          
          Text(this.isRegPasswordVisible ? '👁️' : '👁️‍🗨️')
            .fontSize(20)
            .position({ x: '100%', y: '50%' })
            .translate({ x: '-32vp', y: '-50%' })
            .onClick(() => {
              this.isRegPasswordVisible = !this.isRegPasswordVisible;
            })
        }
        .width('100%')
        .height(48)
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 确认密码输入框
      Column() {
        Row() {
          if (this.isRegConfirmPasswordVisible) {
            TextInput({ placeholder: '请确认密码', text: $$this.regConfirmPassword })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Normal)
              .padding({ left: 16, right: 48 })
          } else {
            TextInput({ placeholder: '请确认密码', text: $$this.regConfirmPassword })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Password)
              .padding({ left: 16, right: 48 })
          }
          
          Text(this.isRegConfirmPasswordVisible ? '👁️' : '👁️‍🗨️')
            .fontSize(20)
            .position({ x: '100%', y: '50%' })
            .translate({ x: '-32vp', y: '-50%' })
            .onClick(() => {
              this.isRegConfirmPasswordVisible = !this.isRegConfirmPasswordVisible;
            })
        }
        .width('100%')
        .height(48)
      }
      .width('100%')
      .margin({ bottom: 24 })

      // 注册按钮
      Button() {
        if (this.isLoading) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color('#FFFFFF')
        } else {
          Text('注册')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
      }
      .width('100%')
      .height(48)
      .backgroundColor($r('app.color.primary_color'))
      .borderRadius(24)
      .enabled(!this.isLoading && this.regUsername.length > 0 && this.regPassword.length > 0 && this.regConfirmPassword.length > 0 && this.regSchool.length > 0)
      .onClick(() => { this.handleRegister(); })

      // 返回登录
      Text('已有账号？去登录')
        .fontSize(13)
        .fontColor($r('app.color.primary_color'))
        .margin({ top: 20 })
        .onClick(() => {
          this.loginMode = LoginMode.PASSWORD;
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16 })
  }

  /**
   * 注册处理
   */
  async handleRegister(): Promise<void> {
    if (this.isLoading) return;
    if (this.regUsername.length === 0) {
      promptAction.showToast({ message: '请输入账号' });
      return;
    }
    if (this.regPassword.length < 6) {
      promptAction.showToast({ message: '密码至少6位' });
      return;
    }
    if (this.regPassword !== this.regConfirmPassword) {
      promptAction.showToast({ message: '两次密码不一致' });
      return;
    }
    if (this.regSchool.length === 0) {
      promptAction.showToast({ message: '请输入学校名称' });
      return;
    }

    this.isLoading = true;
    hilog.info(DOMAIN, TAG, 'Starting register for user: %{public}s', this.regUsername);

    try {
      const result = await ApiService.register(this.regUsername, this.regPassword, this.regNickname, this.regSchool);
      
      if (result.code === 200 && result.data) {
        await PreferencesUtil.put(AppConstants.KEY_TOKEN, result.data.token);
        await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(result.data));
        httpUtil.setToken(result.data.token);
        promptAction.showToast({ message: '注册成功' });
        router.back();
      } else {
        hilog.error(DOMAIN, TAG, 'Register failed: %{public}s', result.message);
        promptAction.showToast({ message: result.message || '注册失败，请稍后重试' });
      }
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Register error: %{public}s', JSON.stringify(e));
      promptAction.showToast({ message: '注册失败，请稍后重试' });
    }

    this.isLoading = false;
  }

  // 账号密码登录区域
  @Builder
  PasswordLoginArea() {
    Column() {
      // 用户名输入框
      Column() {
        TextInput({ placeholder: '请输入账号', text: $$this.username })
          .width('100%')
          .height(48)
          .backgroundColor($r('app.color.card_background'))
          .borderRadius(8)
          .placeholderColor($r('app.color.text_hint'))
          .fontColor($r('app.color.text_primary'))
          .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .margin({ bottom: 16 })

      // 密码输入框
      Column() {
        Row() {
          if (this.isPasswordVisible) {
            TextInput({ placeholder: '请输入密码', text: $$this.password })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Normal)
              .padding({ left: 16, right: 48 })
          } else {
            TextInput({ placeholder: '请输入密码', text: $$this.password })
              .width('100%')
              .height(48)
              .backgroundColor($r('app.color.card_background'))
              .borderRadius(8)
              .placeholderColor($r('app.color.text_hint'))
              .fontColor($r('app.color.text_primary'))
              .type(InputType.Password)
              .padding({ left: 16, right: 48 })
          }
          
          // 密码可见切换按钮
          Text(this.isPasswordVisible ? '👁️' : '👁️‍🗨️')
            .fontSize(20)
            .position({ x: '100%', y: '50%' })
            .translate({ x: '-32vp', y: '-50%' })
            .onClick(() => {
              this.isPasswordVisible = !this.isPasswordVisible;
            })
        }
        .width('100%')
        .height(48)
      }
      .width('100%')
      .margin({ bottom: 24 })

      // 登录按钮
      Button() {
        if (this.isLoading) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color('#FFFFFF')
        } else {
          Text('登录')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
      }
      .width('100%')
      .height(48)
      .backgroundColor($r('app.color.primary_color'))
      .borderRadius(24)
      .enabled(!this.isLoading && this.username.length > 0 && this.password.length > 0)
      .onClick(() => { this.handlePasswordLogin(); })

      // 分隔线
      Row() {
        Line()
          .width('40%')
          .height(1)
          .backgroundColor('#E5E5E5')
        Text('或')
          .fontSize(12)
          .fontColor($r('app.color.text_hint'))
          .margin({ left: 12, right: 12 })
        Line()
          .width('40%')
          .height(1)
          .backgroundColor('#E5E5E5')
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 24, bottom: 16 })

      // 华为账号登录按钮
      Button() {
        if (this.isLoading) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color('#FFFFFF')
        } else {
          Text('华为账号一键登录')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
        }
      }
      .width('100%')
      .height(48)
      .backgroundColor('#E53333')
      .borderRadius(24)
      .enabled(!this.isLoading)
      .onClick(() => { this.handleHuaweiLogin(); })

      // 游客模式
      Text('跳过登录，先体验')
        .fontSize(13)
        .fontColor($r('app.color.text_hint'))
        .margin({ top: 20 })
        .onClick(() => {
          router.back();
        })
    }
    .width('100%')
    .padding({ left: 16, right: 16 })
  }

  /**
   * 账号密码登录处理
   */
  async handlePasswordLogin(): Promise<void> {
    if (this.isLoading) return;
    if (this.username.length === 0 || this.password.length === 0) {
      promptAction.showToast({ message: '请输入账号和密码' });
      return;
    }

    this.isLoading = true;
    hilog.info(DOMAIN, TAG, 'Starting password login for user: %{public}s', this.username);

    try {
      const result = await ApiService.login(this.username, this.password);
      
      if (result.code === 200 && result.data) {
        await PreferencesUtil.put(AppConstants.KEY_TOKEN, result.data.token);
        await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(result.data));
        httpUtil.setToken(result.data.token);
        promptAction.showToast({ message: '登录成功' });
        router.back();
      } else {
        hilog.error(DOMAIN, TAG, 'Password login failed: %{public}s', result.message);
        promptAction.showToast({ message: result.message || '登录失败，请检查账号密码' });
      }
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Password login error: %{public}s', JSON.stringify(e));
      promptAction.showToast({ message: '登录失败，请稍后重试' });
    }

    this.isLoading = false;
  }

  /**
   * 华为账号登录处理
   */
  async handleHuaweiLogin(): Promise<void> {
    if (this.isLoading) return;
    this.isLoading = true;
    hilog.info(DOMAIN, TAG, 'Starting Huawei account authorization');

    try {
      const context = getContext(this) as common.UIAbilityContext;
      const controller = new authentication.AuthenticationController(context);

      // 取消之前的授权
      try {
        const cancelRequest = new authentication.HuaweiIDProvider().createCancelAuthorizationRequest();
        cancelRequest.state = util.generateRandomUUID();
        await controller.executeRequest(cancelRequest);
        await new Promise<void>((resolve) => setTimeout(() => resolve(), 500));
      } catch (e) {
        // 忽略
      }

      // 创建授权请求
      const authRequest = new authentication.HuaweiIDProvider().createAuthorizationWithHuaweiIDRequest();
      authRequest.scopes = ['openid', 'profile'];
      authRequest.permissions = ['serviceauthcode'];
      authRequest.forceAuthorization = true;
      authRequest.state = util.generateRandomUUID();
      authRequest.nonce = util.generateRandomUUID();

      const response: authentication.AuthorizationWithHuaweiIDResponse = await controller.executeRequest(authRequest);

      // 验证state
      if (response.state && authRequest.state !== response.state) {
        promptAction.showToast({ message: '授权失败，请重试' });
        this.isLoading = false;
        return;
      }

      const credential = response.data;
      if (!credential) {
        promptAction.showToast({ message: '授权失败，请重试' });
        this.isLoading = false;
        return;
      }

      const openId: string = credential.openID || '';
      const unionId: string = credential.unionID || '';
      const authorizationCode: string = credential.authorizationCode || '';

      if (!openId || !authorizationCode) {
        promptAction.showToast({ message: '授权失败，请重试' });
        this.isLoading = false;
        return;
      }

      // 获取用户信息
      let displayName = '';
      let avatarUrl = '';
      try {
        const profileRequest = new authentication.HuaweiIDProvider().createAuthorizationWithHuaweiIDRequest();
        profileRequest.scopes = ['profile'];
        profileRequest.permissions = ['serviceauthcode'];
        profileRequest.forceAuthorization = false;
        profileRequest.state = util.generateRandomUUID();
        
        const profileResponse = await controller.executeRequest(profileRequest);
        const profileData = profileResponse as authentication.AuthorizationWithHuaweiIDResponse;
        if (profileData.data) {
          displayName = profileData.data.nickName || '';
          avatarUrl = profileData.data.avatarUri || '';
        }
      } catch (e) {
        // 忽略
      }

      // 调用后端接口
      const result = await ApiService.huaweiLogin(openId, unionId, displayName, avatarUrl, authorizationCode);

      if (result.code === 200 && result.data) {
        await PreferencesUtil.put(AppConstants.KEY_TOKEN, result.data.token);
        await PreferencesUtil.put(AppConstants.KEY_USER_INFO, JSON.stringify(result.data));
        await PreferencesUtil.put('huawei_openid', openId);
        httpUtil.setToken(result.data.token);
        promptAction.showToast({ message: '登录成功' });
        // 获取学期列表并设置当前学期
        try {
          const semesterResult = await ApiService.getSemesters();
          if (semesterResult.code === 200 && semesterResult.data && semesterResult.data.length > 0) {
            const currentSemester = semesterResult.data.find((s: Semester) => s.isCurrent) || semesterResult.data[0];
            await PreferencesUtil.put('current_semester_id', currentSemester.id.toString());
            await PreferencesUtil.put('semesters', JSON.stringify(semesterResult.data));
            console.info('[LoginPage] 自动设置学期: ' + currentSemester.name);
          }
        } catch (e) {
          console.error('[LoginPage] 获取学期列表失败: ' + (e as Error).message);
        }
        router.back();
      } else {
        promptAction.showToast({ message: result.message || '登录失败，请稍后重试' });
      }
    } catch (err) {
      const error = err as BusinessError;
      this.handleAuthError(error);
    }

    this.isLoading = false;
  }

  /**
   * 处理授权错误
   */
  private handleAuthError(error: BusinessError): void {
    switch (error.code) {
      case AuthErrorCode.USER_NOT_LOGIN:
        promptAction.showToast({ message: '请先登录华为账号' });
        break;
      case AuthErrorCode.USER_CANCELLED:
        promptAction.showToast({ message: '已取消授权' });
        break;
      case AuthErrorCode.NETWORK_ERROR:
        promptAction.showToast({ message: '网络错误，请检查网络连接' });
        break;
      default:
        promptAction.showToast({ message: `登录失败(${error.code})，请稍后重试` });
        break;
    }
  }
}

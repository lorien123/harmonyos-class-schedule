import { router } from '@kit.ArkUI';

@Entry
@Component
struct SplashPage {
  private timer: number = 0;

  aboutToAppear(): void {
    // 启动页显示 1.5 秒后跳转到主页
    this.timer = setTimeout(() => {
      router.replaceUrl({ url: 'pages/Index' });
    }, 1500);
  }

  aboutToDisappear(): void {
    // 清理定时器
    if (this.timer) {
      clearTimeout(this.timer);
    }
  }

  build() {
    Stack() {
      // 全屏启动背景图
      Image($r('app.media.splash_background'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
    }
    .width('100%')
    .height('100%')
  }
}

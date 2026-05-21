import { PreferencesUtil } from './PreferencesUtil';

/**
 * 应用设置接口
 */
export interface AppSettings {
  enableNotify: boolean;
  notifyMinutesBefore: number;
  themeMode: string;
  fontSize: string;
  showTimeDivider: boolean;
  autoFitWeeks: boolean;
  switchUiStyle: string;
  userRole: string;
}

/**
 * 全局设置管理类
 */
export class SettingsManager {
  private static instance: SettingsManager | null = null;

  static getInstance(): SettingsManager {
    if (!SettingsManager.instance) {
      SettingsManager.instance = new SettingsManager();
    }
    return SettingsManager.instance;
  }

  /**
   * 加载所有设置
   */
  async loadSettings(): Promise<AppSettings> {
    const enableNotify = await PreferencesUtil.get('enable_notify', true);
    const notifyMinutesBefore = await PreferencesUtil.get('notify_minutes_before', 15);
    const themeMode = await PreferencesUtil.get('theme_mode', 'auto');
    const fontSize = await PreferencesUtil.get('font_size', 'normal');
    const showTimeDivider = await PreferencesUtil.get('showTime_divider', true);
    const autoFitWeeks = await PreferencesUtil.get('auto_fit_weeks', true);
    const switchUiStyle = await PreferencesUtil.get('switch_ui_style', 'icon');
    const userRole = await PreferencesUtil.get('user_role', 'student1');

    return {
      enableNotify: enableNotify as boolean,
      notifyMinutesBefore: notifyMinutesBefore as number,
      themeMode: themeMode as string,
      fontSize: fontSize as string,
      showTimeDivider: showTimeDivider as boolean,
      autoFitWeeks: autoFitWeeks as boolean,
      switchUiStyle: switchUiStyle as string,
      userRole: userRole as string
    };
  }

  /**
   * 更新单个设置
   */
  async updateSetting(key: string, value: string | number | boolean): Promise<void> {
    await PreferencesUtil.put(key, value);
    // 同时更新AppStorage，触发UI刷新
    AppStorage.setOrCreate(key, value);
  }

  /**
   * 获取设置值
   */
  async getSetting(key: string, defaultValue: string | number | boolean): Promise<string | number | boolean> {
    return await PreferencesUtil.get(key, defaultValue);
  }

  /**
   * 保存设置值
   */
  async saveSetting(key: string, value: string | number | boolean): Promise<void> {
    await PreferencesUtil.put(key, value);
  }

  /**
   * 获取字体大小缩放比例
   */
  async getFontScale(): Promise<number> {
    const fontSize = await PreferencesUtil.get('font_size', 'normal');
    const size = fontSize as string;
    if (size === 'small') return 0.85;
    if (size === 'large') return 1.15;
    return 1.0;
  }

  /**
   * 根据字体大小设置获取缩放比例（同步方法）
   */
  getFontScaleBySize(fontSize: string): number {
    if (fontSize === 'small') return 0.85;
    if (fontSize === 'large') return 1.15;
    return 1.0;
  }

  /**
   * 计算缩放后的字体大小
   */
  getScaledFontSize(baseSize: number, fontSize: string): number {
    const scale = this.getFontScaleBySize(fontSize);
    return Math.round(baseSize * scale);
  }
}

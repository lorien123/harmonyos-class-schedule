import { liveViewManager } from '@kit.LiveViewKit';
import { Want, wantAgent } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 定义接口类型
interface SupportResult {
  supported: boolean;
  reason: string;
}

interface NotifyResult {
  success: boolean;
  method: string;
  message: string;
}

interface LiveViewResult {
  success: boolean;
  message: string;
}

const TAG = '[CourseNotifyUtil]';

/**
 * 课程提醒工具类
 * 当前版本：使用普通通知
 * 实况窗功能待适配（需要AGC开通Live View Kit权益）
 */
export class CourseNotifyUtil {
  private static liveViewId: number = 0;
  private static sequence: number = 0;
  // 实况窗暂不支持，待适配
  private static liveViewSupported: boolean = false;

  /**
   * 检查实况窗是否支持且可用
   * 当前返回不支持，待适配
   */
  static async checkLiveViewSupport(): Promise<SupportResult> {
    // TODO: 实况窗功能待适配
    // 需要在 AppGallery Connect 开通 Live View Kit 权益
    return { supported: false, reason: '实况窗功能待适配（需开通AGC权益）' } as SupportResult;
  }

  /**
   * 发送课程提醒
   * 当前使用普通通知
   */
  static async sendCourseReminder(
    courseName: string,
    teacher: string,
    classroom: string,
    startTime: string,
    remark: string
  ): Promise<NotifyResult> {
    console.info(TAG, 'sendCourseReminder 开始, 课程:', courseName);
    return await CourseNotifyUtil.sendNotification(courseName, teacher, classroom, startTime, remark);
  }

  /**
   * 发送普通通知
   */
  private static async sendNotification(
    courseName: string,
    teacher: string,
    classroom: string,
    startTime: string,
    remark: string
  ): Promise<NotifyResult> {
    console.info(TAG, 'sendNotification 开始');
    try {
      const wantAgentObj = await CourseNotifyUtil.buildWantAgent();
      console.info(TAG, 'WantAgent 创建成功');

      const notificationRequest: notificationManager.NotificationRequest = {
        id: Date.now(),
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: '📚 即将上课',
            text: `${courseName} | ${classroom}`,
            additionalText: startTime
          }
        },
        wantAgent: wantAgentObj
      };

      console.info(TAG, '调用 notificationManager.publish');
      
      await notificationManager.publish(notificationRequest);
      console.info(TAG, '通知发送成功');
      return { success: true, method: '通知', message: '通知已发送' } as NotifyResult;
    } catch (e) {
      console.error(TAG, 'sendNotification 异常:', JSON.stringify(e));
      const errorObj = e as BusinessError;
      const message = errorObj.message ?? '未知错误';
      const code = errorObj.code ?? 0;
      console.error(TAG, '通知错误码:', code, '错误信息:', message);
      
      if (code === 201) {
        return { 
          success: false, 
          method: '通知', 
          message: '权限未开启，请在设置中开启通知权限' 
        } as NotifyResult;
      }
      
      return { success: false, method: '通知', message: '发送失败[' + code + ']: ' + message } as NotifyResult;
    }
  }

  /**
   * 更新提醒内容（实况窗功能待适配）
   */
  static async updateReminder(
    courseName: string,
    remainingMinutes: number
  ): Promise<boolean> {
    // TODO: 实况窗功能待适配
    return false;
  }

  /**
   * 关闭提醒（实况窗功能待适配）
   */
  static async stopReminder(): Promise<boolean> {
    // TODO: 实况窗功能待适配
    return false;
  }

  /**
   * 构建 WantAgent
   */
  private static async buildWantAgent(): Promise<object> {
    console.info(TAG, 'buildWantAgent 开始');
    
    const want: Want = {
      bundleName: 'com.cfec.classschedule',
      abilityName: 'EntryAbility'
    };
    
    const wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [want],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    const agent = await wantAgent.getWantAgent(wantAgentInfo);
    console.info(TAG, 'WantAgent 创建成功');
    return agent;
  }

  /**
   * 获取当前支持的提醒方式
   */
  static async getSupportedMethod(): Promise<string> {
    return '通知';
  }
}

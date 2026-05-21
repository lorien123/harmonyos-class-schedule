import { liveViewManager } from '@kit.LiveViewKit';
import { Want, wantAgent } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';

/**
 * 实况窗工具类
 * 用于在锁屏、通知栏显示课程提醒信息
 * 
 * 使用前提：
 * 1. AppGallery Connect 开通 Live View Kit 权益
 * 2. 用户在系统设置中开启实况窗开关
 */
export class LiveViewUtil {
  private static liveViewId: number = 0;
  private static sequence: number = 0;

  /**
   * 检查实况窗是否可用
   */
  static async isLiveViewEnabled(): Promise<boolean> {
    try {
      const isEnabled = await liveViewManager.isLiveViewEnabled();
      return isEnabled;
    } catch (e) {
      console.error('检查实况窗状态失败:', JSON.stringify(e));
      return false;
    }
  }

  /**
   * 创建课程提醒实况窗
   */
  static async createCourseReminder(
    courseName: string,
    teacher: string,
    classroom: string,
    startTime: string,
    remark: string
  ): Promise<boolean> {
    try {
      // 检查实况窗开关
      const isEnabled = await LiveViewUtil.isLiveViewEnabled();
      if (!isEnabled) {
        promptAction.showToast({ message: '请在系统设置中开启实况窗功能' });
        return false;
      }

      LiveViewUtil.liveViewId = Date.now();
      LiveViewUtil.sequence = 1;

      const clickAction = await LiveViewUtil.buildWantAgent();

      const liveView: liveViewManager.LiveView = {
        id: LiveViewUtil.liveViewId,
        sequence: LiveViewUtil.sequence,
        event: 'TIMER',
        isMute: false,
        liveViewData: {
          primary: {
            title: '即将上课',
            content: [
              { text: courseName },
              { text: ' | ' },
              { text: classroom, textColor: '#FF1E90FF' }
            ],
            keepTime: 30,
            clickAction: clickAction,
            layoutData: {
              layoutType: liveViewManager.LayoutType.LAYOUT_TYPE_PICKUP,
              title: '上课时间',
              content: startTime,
              underlineColor: '#FF1E90FF'
            }
          },
          capsule: {
            type: liveViewManager.CapsuleType.CAPSULE_TYPE_TEXT,
            status: 1,
            title: '上课',
            content: courseName.length > 3 ? courseName.substring(0, 3) : courseName,
            backgroundColor: '#FF1E90FF'
          }
        }
      };

      const result = await liveViewManager.startLiveView(liveView);
      console.info('实况窗创建成功:', JSON.stringify(result));
      promptAction.showToast({ message: '实况窗已创建' });
      return true;
    } catch (e) {
      const errorObj = e as Record<string, string | number>;
      const message = errorObj.message !== undefined ? String(errorObj.message) : '未知错误';
      console.error('创建实况窗失败:', message);
      
      if (message.includes('1003500005')) {
        promptAction.showToast({ message: '实况窗权益未开通，请在AGC申请' });
      } else if (message.includes('1003500004')) {
        promptAction.showToast({ message: '请在系统设置中开启实况窗' });
      } else {
        promptAction.showToast({ message: '创建失败: ' + message });
      }
      return false;
    }
  }

  /**
   * 更新实况窗内容
   */
  static async updateCourseReminder(
    courseName: string,
    remainingMinutes: number
  ): Promise<boolean> {
    if (LiveViewUtil.liveViewId === 0) {
      return false;
    }

    try {
      LiveViewUtil.sequence++;

      const liveView: liveViewManager.LiveView = {
        id: LiveViewUtil.liveViewId,
        sequence: LiveViewUtil.sequence,
        event: 'TIMER',
        isMute: false,
        liveViewData: {
          primary: {
            title: '即将上课',
            content: [
              { text: courseName },
              { text: ` 还有 ${remainingMinutes} 分钟` }
            ]
          },
          capsule: {
            type: liveViewManager.CapsuleType.CAPSULE_TYPE_TEXT,
            status: 1,
            title: `${remainingMinutes}分钟后`,
            content: courseName.length > 3 ? courseName.substring(0, 3) : courseName,
            backgroundColor: '#FF1E90FF'
          }
        }
      };

      await liveViewManager.updateLiveView(liveView);
      return true;
    } catch (e) {
      console.error('更新实况窗失败:', JSON.stringify(e));
      return false;
    }
  }

  /**
   * 结束实况窗
   */
  static async stopCourseReminder(): Promise<boolean> {
    if (LiveViewUtil.liveViewId === 0) {
      return false;
    }

    try {
      const clickAction = await LiveViewUtil.buildWantAgent();
      
      const liveView: liveViewManager.LiveView = {
        id: LiveViewUtil.liveViewId,
        sequence: LiveViewUtil.sequence,
        event: 'TIMER',
        isMute: false,
        liveViewData: {
          primary: {
            title: '课程已开始',
            content: [{ text: '实况窗已关闭' }],
            clickAction: clickAction
          }
        }
      };

      await liveViewManager.stopLiveView(liveView);
      LiveViewUtil.liveViewId = 0;
      LiveViewUtil.sequence = 0;
      promptAction.showToast({ message: '实况窗已关闭' });
      return true;
    } catch (e) {
      console.error('关闭实况窗失败:', JSON.stringify(e));
      return false;
    }
  }

  /**
   * 构建点击实况窗后的跳转意图
   */
  private static async buildWantAgent(): Promise<Want> {
    const wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: 'com.cdufe.classschedule',
          abilityName: 'EntryAbility'
        } as Want
      ],
      actionType: wantAgent.OperationType.START_ABILITIES,
      requestCode: 0,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    const agent = await wantAgent.getWantAgent(wantAgentInfo);
    return agent;
  }
}

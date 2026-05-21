import { TimeSlotModel } from '../model/TimeSlotModel';

export class AppConstants {
  static readonly TAB_SCHEDULE: string = '课表';
  static readonly TAB_PROFILE: string = '我的';

  static readonly BASE_URL = "http://10.156.216.98:8081/api";
  static readonly CONNECT_TIMEOUT: number = 10000;
  static readonly READ_TIMEOUT: number = 15000;

  static readonly KEY_TOKEN: string = 'auth_token';
  static readonly KEY_REFRESH_TOKEN: string = 'refresh_token';
  static readonly KEY_USER_INFO: string = 'user_info';
  static readonly KEY_CURRENT_WEEK: string = 'current_week';
  static readonly KEY_TIME_SLOTS: string = 'time_slots';

  static readonly WEEK_DAYS: string[] = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  static readonly WEEK_DAYS_SHORT: string[] = ['一', '二', '三', '四', '五', '六', '日'];

  static readonly COURSE_COLORS: string[] = [
    '#4A90D9', '#5CB85C', '#F0AD4E', '#D9534F',
    '#5BC0DE', '#8E44AD', '#2ECC71', '#E74C3C',
    '#3498DB', '#1ABC9C', '#F39C12', '#9B59B6'
  ];

  static getDefaultTimeSlots(): TimeSlotModel[] {
    return [
      { slot: 1, startTime: '08:10', endTime: '08:50' },
      { slot: 2, startTime: '09:00', endTime: '09:40' },
      { slot: 3, startTime: '09:50', endTime: '10:30' },
      { slot: 4, startTime: '10:40', endTime: '11:20' },
      { slot: 5, startTime: '11:30', endTime: '12:10' },
      { slot: 6, startTime: '14:10', endTime: '14:50' },
      { slot: 7, startTime: '15:00', endTime: '15:40' },
      { slot: 8, startTime: '15:50', endTime: '16:40' },
      { slot: 9, startTime: '16:50', endTime: '17:30' },
      { slot: 10, startTime: '18:30', endTime: '19:10' },
      { slot: 11, startTime: '19:20', endTime: '20:00' },
      { slot: 12, startTime: '20:10', endTime: '20:50' },
      { slot: 13, startTime: '21:00', endTime: '21:40' },
    ];
  }
}

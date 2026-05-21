import { httpUtil } from '../utils/HttpUtil';
import { ApiResponse } from '../model/UserModel';
import { CourseModel } from '../model/CourseModel';
import { TimeSlotModel } from '../model/TimeSlotModel';

// ========== 请求参数接口 ==========

interface LoginRequest {
  username: string;
  password: string;
}

interface RegisterRequest {
  username: string;
  password: string;
  nickname?: string;
  schoolName?: string;
}

interface SlotSaveItem {
  slotNumber: number;
  startTime: string;
  endTime: string;
}

interface HuaweiLoginRequest {
  openId: string;
  unionId?: string;
  displayName?: string;
  avatarUrl?: string;
  authorizationCode?: string;
}

interface BatchImportRequest {
  semesterId?: number;
  courses?: CourseModel[];
  csvData?: string;
}

interface BatchImportResult {
  successCount: number;
  failCount: number;
  failList: string[];
}

interface ShareCreateRequest {
  semesterId: number;
  courseIds: number[];
}

interface ShareResult {
  shareCode: string;
  expireTime: string;
}

interface ShareImportRequest {
  code: string;
  semesterId: number;
}

interface CreateSemesterRequest {
  name: string;
  startDate: string;
  endDate: string;
  isCurrent: boolean;
}

interface AddCourseRequest {
  name: string;
  teacher: string;
  classroom: string;
  dayOfWeek: number;
  startSlot: number;
  endSlot: number;
  startWeek: number;
  endWeek: number;
  weekType: number;
  color: string;
  remark: string;
  semesterId?: number;
}

export interface Semester {
  id: number;
  name: string;
  startDate: string;
  endDate: string;
  isCurrent: boolean;
}

interface SyncStatus {
  lastSyncTime: string;
}

interface SyncData {
  courses: CourseModel[];
  timeSlots: TimeSlotModel[];
  semesters: Semester[];
}

interface JwcSemester {
  id?: number;
  name: string;
  startDate: string;
  endDate: string;
}

interface JwcImportRequest {
  jwcUrl: string;
  username?: string;   // 可选，自动登录模式使用
  password?: string;   // 可选，自动登录模式使用
  cookies?: string;    // 可选，Cookie模式使用（推荐）
  xnm?: string;        // 可选，学年（如 2025）
  xqm?: string;        // 可选，学期（3=第一学期, 12=第二学期）
  preview?: boolean;   // 可选，是否只预览不保存
  startDate?: string;  // 可选，开学日期（格式：YYYY-MM-DD）
}

interface JwcImportResult {
  courses: JwcCourse[];
  semester?: JwcSemester;
}

interface ShareViewData {
  creatorName: string;
  semesterName: string;
  courses: CourseModel[];
}

export class ApiService {
  // ==================== 用户相关 ====================

  static async login(username: string, password: string): Promise<ApiResponse<LoginResult>> {
    const params: LoginRequest = { username, password };
    return httpUtil.post<LoginResult>('/user/login', params);
  }

  static async register(username: string, password: string, nickname?: string, schoolName?: string): Promise<ApiResponse<LoginResult>> {
    const params: RegisterRequest = { username, password, nickname, schoolName };
    return httpUtil.post<LoginResult>('/user/register', params);
  }

  static async huaweiLogin(openId: string, unionId?: string, displayName?: string,
                            avatarUrl?: string, authorizationCode?: string): Promise<ApiResponse<LoginResult>> {
    const params: HuaweiLoginRequest = { openId, unionId, displayName, avatarUrl, authorizationCode };
    return httpUtil.post<LoginResult>('/auth/huawei', params);
  }

  static async getUserInfo(): Promise<ApiResponse<UserInfo>> {
    return httpUtil.get<UserInfo>('/user/info');
  }

  // ==================== 学期相关 ====================

  static async getSemesters(): Promise<ApiResponse<Semester[]>> {
    return httpUtil.get<Semester[]>('/semester/list');
  }

  static async createSemester(name: string, startDate: string, endDate: string,
                               isCurrent: boolean): Promise<ApiResponse<Semester>> {
    const params: CreateSemesterRequest = { name, startDate, endDate, isCurrent };
    return httpUtil.post<Semester>('/semester', params);
  }

  static async setCurrentSemester(id: number): Promise<ApiResponse<Object>> {
    return httpUtil.put<Object>(`/semester/${id}/current`);
  }

  static async deleteSemester(id: number): Promise<ApiResponse<Object>> {
    return httpUtil.delete<Object>(`/semester/${id}`);
  }

  // ==================== 课表相关 ====================

  static async getWeeklyCourses(week: number, semesterId?: number): Promise<ApiResponse<CourseModel[]>> {
    let url = `/course/week?week=${week}`;
    if (semesterId) {
      url += `&semesterId=${semesterId}`;
    }
    return httpUtil.get<CourseModel[]>(url);
  }

  static async addCourse(course: CourseModel, semesterId?: number): Promise<ApiResponse<CourseModel>> {
    const body: AddCourseRequest = {
      name: course.name,
      teacher: course.teacher,
      classroom: course.classroom,
      dayOfWeek: course.dayOfWeek,
      startSlot: course.startSlot,
      endSlot: course.endSlot,
      startWeek: course.startWeek,
      endWeek: course.endWeek,
      weekType: course.weekType,
      color: course.color,
      remark: course.remark,
      semesterId: semesterId
    };
    return httpUtil.post<CourseModel>('/course', body);
  }

  static async updateCourse(id: number, course: CourseModel): Promise<ApiResponse<CourseModel>> {
    return httpUtil.put<CourseModel>(`/course/${id}`, course);
  }

  static async deleteCourse(id: number): Promise<ApiResponse<Object>> {
    return httpUtil.delete<Object>(`/course/${id}`);
  }

  static async batchImportCourses(semesterId: number, courses: CourseModel[]): Promise<ApiResponse<BatchImportResult>> {
    const params: BatchImportRequest = { semesterId, courses };
    return httpUtil.post<BatchImportResult>('/course/batch', params);
  }

  /**
   * 批量导入课程（CSV文本）
   * @param semesterId 学期ID
   * @param csvData CSV文本内容
   */
  static async batchImportCSV(semesterId: number, csvData: string): Promise<ApiResponse<BatchImportResult>> {
    const params: BatchImportRequest = { semesterId, csvData };
    return httpUtil.post<BatchImportResult>('/course/batch', params);
  }

  // ==================== 用户信息更新 ====================

  static async updateUserInfo(data: Partial<UserInfo>): Promise<ApiResponse<UserInfo>> {
    return httpUtil.put<UserInfo>('/user/info', data);
  }

  // ==================== 时间段配置 ====================

  static async getTimeSlots(): Promise<ApiResponse<TimeSlotModel[]>> {
    return httpUtil.get<TimeSlotModel[]>('/timeslot/list');
  }

  static async saveTimeSlots(slots: TimeSlotModel[]): Promise<ApiResponse<TimeSlotModel[]>> {
    const body: SlotSaveItem[] = slots.map((s: TimeSlotModel): SlotSaveItem => ({
      slotNumber: s.slot,
      startTime: s.startTime,
      endTime: s.endTime
    }));
    return httpUtil.put<TimeSlotModel[]>('/timeslot', body);
  }

  // ==================== 分享相关 ====================

  static async createShare(semesterId: number, courseIds?: number[]): Promise<ApiResponse<ShareResult>> {
    const params: ShareCreateRequest = { semesterId, courseIds: courseIds ?? [] };
    return httpUtil.post<ShareResult>('/share/create', params);
  }

  static async getShare(code: string): Promise<ApiResponse<ShareViewData>> {
    return httpUtil.get<ShareViewData>(`/share/${code}`);
  }

  static async importShare(code: string, semesterId: number): Promise<ApiResponse<Object>> {
    const params: ShareImportRequest = { code, semesterId };
    return httpUtil.post<Object>('/share/import', params);
  }

  // ==================== 数据同步 ====================

  static async getSyncStatus(): Promise<ApiResponse<SyncStatus>> {
    return httpUtil.get<SyncStatus>('/sync/status');
  }

  static async pullSyncData(): Promise<ApiResponse<SyncData>> {
    return httpUtil.get<SyncData>('/sync/pull');
  }

  // ==================== 教务处导入 ====================

  // Cookie模式导入（推荐）
  static async importFromJwcWithCookies(jwcUrl: string, cookies: string, xnm?: string, xqm?: string, preview?: boolean, startDate?: string): Promise<ApiResponse<JwcImportResult>> {
    const params: JwcImportRequest = { jwcUrl, cookies, xnm, xqm, preview, startDate };
    return httpUtil.post<JwcImportResult>('/jwc/import', params);
  }

  // 自动登录模式导入（部分系统可能不支持）
  static async importFromJwc(jwcUrl: string, username: string, password: string, xnm?: string, xqm?: string): Promise<ApiResponse<JwcImportResult>> {
    const params: JwcImportRequest = { jwcUrl, username, password, xnm, xqm };
    return httpUtil.post<JwcImportResult>('/jwc/import', params);
  }
}

// ========== 类型导出 ==========

export interface LoginResult {
  token: string;
  id: number;
  username: string;
  nickname: string;
  schoolName: string;
  studentId: string;
}

export interface UserInfo {
  id: number;
  username: string;
  nickname: string;
  schoolName: string;
  studentId: string;
  department: string;
  major: string;
  phone: string;
  email: string;
  avatar: string;
}

export interface JwcCourse {
  courseName?: string;
  name?: string;
  teacher?: string;
  classroom?: string;
  weekDay?: number;
  dayOfWeek?: number;
  startSection?: number;
  startSlot?: number;
  endSection?: number;
  endSlot?: number;
  startWeek?: number;
  endWeek?: number;
  weekType?: number;
  remark?: string;
}

import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppConstants } from '../constants/AppConstants';
import { ApiResponse } from '../model/UserModel';

const TAG = 'HttpUtil';
const DOMAIN = 0x0002;

export class HttpUtil {
  private static instance: HttpUtil;
  private baseUrl: string;
  private token: string = '';
  private context: common.UIAbilityContext | null = null;

  private constructor() {
    this.baseUrl = AppConstants.BASE_URL;
  }

  static getInstance(): HttpUtil {
    if (!HttpUtil.instance) {
      HttpUtil.instance = new HttpUtil();
    }
    return HttpUtil.instance;
  }

  setBaseUrl(url: string): void {
    this.baseUrl = url;
  }

  setToken(token: string): void {
    this.token = token;
    hilog.info(DOMAIN, TAG, 'Token set: %{public}s', token ? '******' : 'empty');
  }

  setContext(context: common.UIAbilityContext): void {
    this.context = context;
  }

  async loadToken(): Promise<void> {
    try {
      if (!this.context) {
        hilog.warn(DOMAIN, TAG, 'Context not set, cannot load token');
        return;
      }
      // 使用与 PreferencesUtil 相同的存储文件名
      const dataPreferences = await preferences.getPreferences(this.context, 'class_schedule_prefs');
      this.token = dataPreferences.getSync(AppConstants.KEY_TOKEN, '') as string;
      hilog.info(DOMAIN, TAG, 'Token loaded: %{public}s', this.token ? '******' : 'empty');
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Failed to load token: %{public}s', JSON.stringify(err));
    }
  }

  private buildOptions(extraHeaders?: Record<string, string>): http.HttpRequestOptions {
    const options: http.HttpRequestOptions = {
      method: http.RequestMethod.GET,
      header: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      extraData: undefined,
      connectTimeout: AppConstants.CONNECT_TIMEOUT,
      readTimeout: AppConstants.READ_TIMEOUT,
      usingProtocol: http.HttpProtocol.HTTP1_1,
      usingCache: false,
    };

    if (this.token) {
      (options.header as Record<string, string>)['Authorization'] = `Bearer ${this.token}`;
    }
    if (extraHeaders) {
      const header = options.header as Record<string, string>;
      Object.keys(extraHeaders).forEach((key) => {
        header[key] = extraHeaders[key];
      });
    }

    return options;
  }

  private async request<T>(
    method: http.RequestMethod,
    url: string,
    data?: Object,
    extraHeaders?: Record<string, string>
  ): Promise<ApiResponse<T>> {
    const fullUrl = url.startsWith('http') ? url : `${this.baseUrl}${url}`;
    hilog.info(DOMAIN, TAG, 'Request: %{public}s %{public}s', method, fullUrl);

    try {
      const httpRequest = http.createHttp();
      const options = this.buildOptions(extraHeaders);
      options.method = method;

      if (data) {
        options.extraData = JSON.stringify(data);
      }

      const response = await httpRequest.request(fullUrl, options);
      httpRequest.destroy();

      const body = response.result as string;
      hilog.info(DOMAIN, TAG, 'Response [%{public}d]: %{public}s', response.responseCode, body);

      if (response.responseCode === 200) {
        return JSON.parse(body) as ApiResponse<T>;
      }

      if (response.responseCode === 401) {
        hilog.warn(DOMAIN, TAG, 'Token expired, need re-login');
      }

      return {
        code: response.responseCode,
        message: `HTTP ${response.responseCode}`,
        data: null,
      };
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, 'Request error [%{public}d]: %{public}s', error.code, error.message);

      let userMessage = '网络请求失败';
      if (error.code === 2300007) {
        userMessage = '无法连接到服务器，请检查网络';
      } else if (error.code === 2300025) {
        userMessage = '请求超时，请稍后重试';
      }

      return {
        code: error.code,
        message: userMessage,
        data: null,
      };
    }
  }

  async get<T>(url: string, params?: Record<string, string | number | boolean>): Promise<ApiResponse<T>> {
    let fullUrl = url;
    if (params) {
      const keys = Object.keys(params);
      const queryParts: string[] = [];
      for (let i = 0; i < keys.length; i++) {
        const k = keys[i];
        const v: string | number | boolean = params[k];
        if (v !== undefined && v !== null) {
          queryParts.push(`${encodeURIComponent(k)}=${encodeURIComponent(String(v))}`);
        }
      }
      if (queryParts.length > 0) {
        fullUrl += `?${queryParts.join('&')}`;
      }
    }
    return this.request<T>(http.RequestMethod.GET, fullUrl);
  }

  async post<T>(url: string, data?: Object): Promise<ApiResponse<T>> {
    return this.request<T>(http.RequestMethod.POST, url, data);
  }

  async put<T>(url: string, data?: Object): Promise<ApiResponse<T>> {
    return this.request<T>(http.RequestMethod.PUT, url, data);
  }

  async delete<T>(url: string): Promise<ApiResponse<T>> {
    return this.request<T>(http.RequestMethod.DELETE, url);
  }
}

export const httpUtil = HttpUtil.getInstance();

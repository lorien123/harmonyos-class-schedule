import { preferences } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

const STORE_NAME = 'class_schedule_prefs';

export class PreferencesUtil {
  static async put(key: string, value: string | number | boolean): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME);
      await prefs.put(key, value);
      await prefs.flush();
    } catch (err) {
      console.error('PreferencesUtil put failed:', JSON.stringify(err));
    }
  }

  static async get(key: string, defaultValue: string | number | boolean): Promise<string | number | boolean> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME);
      return prefs.getSync(key, defaultValue) as string | number | boolean;
    } catch (err) {
      return defaultValue;
    }
  }

  static async remove(key: string): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME);
      await prefs.delete(key);
      await prefs.flush();
    } catch (err) {
      console.error('PreferencesUtil remove failed:', JSON.stringify(err));
    }
  }

  static async clear(): Promise<void> {
    try {
      const prefs = await preferences.getPreferences(getContext(), STORE_NAME);
      await prefs.clear();
      await prefs.flush();
    } catch (err) {
      console.error('PreferencesUtil clear failed:', JSON.stringify(err));
    }
  }
}

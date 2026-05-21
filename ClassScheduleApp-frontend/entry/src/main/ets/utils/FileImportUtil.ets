import { picker } from '@kit.CoreFileKit';
import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 课程数据接口
 */
export interface ImportedCourse {
  courseName: string;
  teacher: string;
  classroom: string;
  weekDay: number;      // 1-7 表示周一到周日
  startSection: number; // 开始节次
  endSection: number;   // 结束节次
  startWeek: number;    // 开始周次
  endWeek: number;      // 结束周次
  remark?: string;      // 备注
}

/**
 * 导入结果接口
 */
export interface ImportResult {
  success: boolean;
  message: string;
  courses: ImportedCourse[];
  maxWeekDay: number; // 最大周几
  csvData?: string;   // 转换后的CSV内容（用于后端导入）
  csvUri?: string;    // 原始CSV文件URI
}

/**
 * 周次范围接口
 */
interface WeekRange {
  start: number;
  end: number;
  type: number;  // 0: 每周, 1: 单周, 2: 双周
}

/**
 * 文件导入工具类
 * 支持 CSV 格式导入课表
 */
export class FileImportUtil {
  /**
   * 选择并导入文件
   * 使用DocumentViewPicker选择CSV文件
   */
  static async selectAndImport(): Promise<ImportResult> {
    try {
      // 获取UIAbilityContext
      const context = getContext() as common.UIAbilityContext;
      
      // 配置文件选择选项
      const documentSelectOptions = new picker.DocumentSelectOptions();
      documentSelectOptions.maxSelectNumber = 1;
      documentSelectOptions.fileSuffixFilters = ['CSV文件|.csv', 'Excel文件|.xlsx,.xls'];
      
      // 创建文件选择器
      const documentPicker = new picker.DocumentViewPicker(context);
      
      // 选择文件
      const uris = await documentPicker.select(documentSelectOptions);
      
      if (!uris || uris.length === 0) {
        const result: ImportResult = {
          success: false,
          message: '未选择文件',
          courses: [],
          maxWeekDay: 5
        };
        return result;
      }
      
      const uri = uris[0];
      
      // 判断文件类型
      const lowerUri = uri.toLowerCase();
      if (lowerUri.endsWith('.csv')) {
        return await FileImportUtil.parseCSVFromUri(uri);
      } else if (lowerUri.endsWith('.xlsx') || lowerUri.endsWith('.xls')) {
        // 尝试解析Excel文件
        return await FileImportUtil.parseExcelFromUri(uri);
      } else {
        const result: ImportResult = {
          success: false,
          message: '不支持的文件格式，请选择CSV或Excel文件',
          courses: [],
          maxWeekDay: 5
        };
        return result;
      }
    } catch (e) {
      const error = e as BusinessError;
      const result: ImportResult = {
        success: false,
        message: '文件选择失败: ' + error.message,
        courses: [],
        maxWeekDay: 5
      };
      return result;
    }
  }

  /**
   * 从URI读取并解析CSV文件
   */
  static async parseCSVFromUri(uri: string): Promise<ImportResult> {
    try {
      // 打开文件
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      
      // 获取文件大小
      const stat = fileIo.statSync(file.fd);
      const bufferSize = stat.size;
      const buffer = new ArrayBuffer(bufferSize);
      
      // 读取文件内容
      fileIo.readSync(file.fd, buffer);
      fileIo.closeSync(file);
      
      // 解码为字符串
      const uint8Array = new Uint8Array(buffer);
      const decoder = new util.TextDecoder('utf-8');
      const content = decoder.decodeToString(uint8Array);
      
      // ========== 调试信息 ==========
      console.info('========== CSV导入调试 ==========');
      console.info(`文件URI: ${uri}`);
      console.info(`文件大小: ${bufferSize} 字节`);
      console.info(`内容长度: ${content.length} 字符`);
      console.info(`前100字符: ${content.substring(0, 100)}`);
      console.info(`BOM检测: ${uint8Array[0] === 0xEF && uint8Array[1] === 0xBB && uint8Array[2] === 0xBF ? '有BOM' : '无BOM'}`);
      console.info('================================');
      // ========== 调试结束 ==========
      
      // 转换CSV格式为后端期望的格式
      const convertedCSV = FileImportUtil.convertCSVForBackend(content);
      
      // 解析CSV
      const result = FileImportUtil.parseCSVContent(content);
      
      // 保存转换后的CSV内容和URI
      result.csvData = convertedCSV;
      result.csvUri = uri;
      
      return result;
    } catch (e) {
      const error = e as Error;
      console.error(`读取文件失败: ${error.message}`);
      const result: ImportResult = {
        success: false,
        message: '读取文件失败: ' + error.message,
        courses: [],
        maxWeekDay: 5
      };
      return result;
    }
  }

  /**
   * 解析CSV内容
   * 支持两种格式：
   * 格式1: 课程名称,教师,教室,周几,开始节,结束节,开始周,结束周,备注
   * 格式2: 课程名,星期,开始节次,结束节次,周次范围,教室,老师
   */
  static parseCSVContent(content: string): ImportResult {
    // 处理BOM头（UTF-8 BOM: EF BB BF）
    if (content.charCodeAt(0) === 0xFEFF) {
      content = content.substring(1);
    }
    
    // 按行分割（兼容不同换行符）
    let lines = content.split(/\r?\n/).filter((line: string) => line.trim());
    
    if (lines.length < 2) {
      const result: ImportResult = {
        success: false,
        message: 'CSV文件格式错误：数据行数不足',
        courses: [],
        maxWeekDay: 5
      };
      return result;
    }

    // 检测CSV格式
    const headerLine = lines[0].toLowerCase();
    const isFormat2 = headerLine.includes('星期') && headerLine.includes('周次范围');
    
    console.info('========== CSV解析调试 ==========');
    console.info(`检测格式: ${isFormat2 ? '格式2(教务系统导出)' : '格式1(标准格式)'}`);
    console.info(`总行数: ${lines.length}`);
    console.info(`标题行: ${lines[0]}`);
    console.info('================================');

    if (isFormat2) {
      return FileImportUtil.parseCSVFormat2(lines);
    } else {
      return FileImportUtil.parseCSVFormat1(lines);
    }
  }

  /**
   * 解析星期字符串为数字
   * "星期一" -> 1, "周一" -> 1, "一" -> 1
   */
  static parseWeekDay(weekStr: string): number {
    const str = weekStr.trim();
    const weekMap: Record<string, number> = {
      '星期一': 1, '周一': 1, '一': 1, '1': 1,
      '星期二': 2, '周二': 2, '二': 2, '2': 2,
      '星期三': 3, '周三': 3, '三': 3, '3': 3,
      '星期四': 4, '周四': 4, '四': 4, '4': 4,
      '星期五': 5, '周五': 5, '五': 5, '5': 5,
      '星期六': 6, '周六': 6, '六': 6, '6': 6,
      '星期日': 7, '周日': 7, '日': 7, '七': 7, '7': 7,
      '星期天': 7, '周天': 7, '天': 7
    };
    return weekMap[str] || 0;
  }

  /**
   * 解析周次范围字符串
   * "1-16周" -> {start: 1, end: 16}
   * "1-16" -> {start: 1, end: 16}
   * "单周" -> {start: 1, end: 16, type: 1}
   * "双周" -> {start: 1, end: 16, type: 2}
   */
  static parseWeekRange(weekStr: string): WeekRange {
    const str = weekStr.trim();
    const result: WeekRange = { start: 1, end: 16, type: 0 };
    
    // 单双周
    if (str.includes('单周')) {
      result.start = 1;
      result.end = 25;
      result.type = 1;
      return result;
    }
    if (str.includes('双周')) {
      result.start = 1;
      result.end = 25;
      result.type = 2;
      return result;
    }
    
    // 匹配 "1-16周" 或 "1-16" 格式
    const match = str.match(/(\d+)\s*-\s*(\d+)/);
    if (match) {
      result.start = parseInt(match[1]);
      result.end = parseInt(match[2]);
      result.type = 0;
      return result;
    }
    
    // 默认
    return result;
  }

  /**
   * 解析格式1: 课程名称,教师,教室,周几,开始节,结束节,开始周,结束周,备注
   */
  static parseCSVFormat1(lines: string[]): ImportResult {
    const courses: ImportedCourse[] = [];
    let maxWeekDay = 1;
    let skippedLines = 0;

    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;

      const fields = line.split(',').map((f: string) => f.trim());
      
      if (fields.length < 8) {
        console.warn(`第${i + 1}行字段不足8个，跳过: ${line}`);
        skippedLines++;
        continue;
      }

      const course: ImportedCourse = {
        courseName: fields[0] || '未命名课程',
        teacher: fields[1] || '',
        classroom: fields[2] || '',
        weekDay: parseInt(fields[3]) || 1,
        startSection: parseInt(fields[4]) || 1,
        endSection: parseInt(fields[5]) || 1,
        startWeek: parseInt(fields[6]) || 1,
        endWeek: parseInt(fields[7]) || 16,
        remark: fields[8] || ''
      };

      if (course.weekDay >= 1 && course.weekDay <= 7) {
        courses.push(course);
        if (course.weekDay > maxWeekDay) {
          maxWeekDay = course.weekDay;
        }
      } else {
        console.warn(`第${i + 1}行周几无效(${course.weekDay})，跳过`);
        skippedLines++;
      }
    }

    console.info(`解析结果: 成功${courses.length}门, 跳过${skippedLines}行`);

    if (courses.length === 0) {
      return {
        success: false,
        message: `未解析到有效课程数据`,
        courses: [],
        maxWeekDay: 5
      };
    }

    return {
      success: true,
      message: `成功导入 ${courses.length} 门课程`,
      courses: courses,
      maxWeekDay: maxWeekDay
    };
  }

  /**
   * 解析格式2: 课程名,星期,开始节次,结束节次,周次范围,教室,老师
   */
  static parseCSVFormat2(lines: string[]): ImportResult {
    const courses: ImportedCourse[] = [];
    let maxWeekDay = 1;
    let skippedLines = 0;

    console.info('========== 格式2解析 ==========');

    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;

      const fields = line.split(',').map((f: string) => f.trim());
      
      if (fields.length < 7) {
        console.warn(`第${i + 1}行字段不足7个，跳过: ${line}`);
        skippedLines++;
        continue;
      }

      // 格式2: 课程名(0), 星期(1), 开始节次(2), 结束节次(3), 周次范围(4), 教室(5), 老师(6)
      const weekDay = FileImportUtil.parseWeekDay(fields[1]);
      const weekRange = FileImportUtil.parseWeekRange(fields[4]);

      if (weekDay === 0) {
        console.warn(`第${i + 1}行星期解析失败("${fields[1]}")，跳过`);
        skippedLines++;
        continue;
      }

      const course: ImportedCourse = {
        courseName: fields[0] || '未命名课程',
        teacher: fields[6] || '',      // 老师在最后
        classroom: fields[5] || '',    // 教室在倒数第二
        weekDay: weekDay,
        startSection: parseInt(fields[2]) || 1,
        endSection: parseInt(fields[3]) || 1,
        startWeek: weekRange.start,
        endWeek: weekRange.end,
        remark: fields[4]              // 周次范围作为备注
      };

      console.info(`解析: ${course.courseName} | 周${weekDay} | ${course.startSection}-${course.endSection}节 | ${weekRange.start}-${weekRange.end}周 | ${course.classroom}`);
      
      courses.push(course);
      if (course.weekDay > maxWeekDay) {
        maxWeekDay = course.weekDay;
      }
    }

    console.info(`解析结果: 成功${courses.length}门, 跳过${skippedLines}行`);
    console.info('================================');

    if (courses.length === 0) {
      return {
        success: false,
        message: `未解析到有效课程数据`,
        courses: [],
        maxWeekDay: 5
      };
    }

    return {
      success: true,
      message: `成功导入 ${courses.length} 门课程`,
      courses: courses,
      maxWeekDay: maxWeekDay
    };
  }

  /**
   * 解析文件
   */
  static async parseFile(filePath: string): Promise<ImportResult> {
    try {
      // 判断文件类型
      const isCSV = filePath.toLowerCase().endsWith('.csv');
      
      if (isCSV) {
        return await FileImportUtil.parseCSV(filePath);
      } else {
        // Excel 文件需要特殊库处理，这里提示用户转换为CSV
        const result: ImportResult = { 
          success: false, 
          message: '暂不支持Excel格式，请将Excel另存为CSV格式后导入', 
          courses: [], 
          maxWeekDay: 5 
        };
        return result;
      }
    } catch (e) {
      const error = e as Error;
      const result: ImportResult = { 
        success: false, 
        message: '解析文件失败: ' + error.message, 
        courses: [], 
        maxWeekDay: 5 
      };
      return result;
    }
  }

  /**
   * 解析CSV文件
   * CSV格式要求：
   * 课程名称,教师,教室,周几,开始节,结束节,开始周,结束周,备注
   * 例如: 高等数学,张教授,教学楼A101,1,1,2,1,16,必修
   */
  static async parseCSV(filePath: string): Promise<ImportResult> {
    try {
      // 读取文件内容
      const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(filePath);
      const bufferSize = stat.size;
      const buffer = new ArrayBuffer(bufferSize);
      fileIo.readSync(file.fd, buffer);
      fileIo.closeSync(file);

      // 解码为字符串
      const uint8Array = new Uint8Array(buffer);
      const decoder = new util.TextDecoder('utf-8');
      const content = decoder.decodeToString(uint8Array);

      // 按行分割
      const lines = content.split('\n').filter((line: string) => line.trim());
      
      if (lines.length < 2) {
        const result: ImportResult = { 
          success: false, 
          message: 'CSV文件格式错误：数据行数不足', 
          courses: [], 
          maxWeekDay: 5 
        };
        return result;
      }

      const courses: ImportedCourse[] = [];
      let maxWeekDay = 1;

      // 跳过标题行，从第二行开始解析
      for (let i = 1; i < lines.length; i++) {
        const line = lines[i].trim();
        if (!line) continue;

        const fields = line.split(',').map((f: string) => f.trim());
        
        if (fields.length < 8) {
          continue; // 跳过格式不正确的行
        }

        const course: ImportedCourse = {
          courseName: fields[0] || '未命名课程',
          teacher: fields[1] || '',
          classroom: fields[2] || '',
          weekDay: parseInt(fields[3]) || 1,
          startSection: parseInt(fields[4]) || 1,
          endSection: parseInt(fields[5]) || 1,
          startWeek: parseInt(fields[6]) || 1,
          endWeek: parseInt(fields[7]) || 16,
          remark: fields[8] || ''
        };

        // 验证数据有效性
        if (course.weekDay >= 1 && course.weekDay <= 7) {
          courses.push(course);
          if (course.weekDay > maxWeekDay) {
            maxWeekDay = course.weekDay;
          }
        }
      }

      if (courses.length === 0) {
        const result: ImportResult = { 
          success: false, 
          message: '未解析到有效课程数据', 
          courses: [], 
          maxWeekDay: 5 
        };
        return result;
      }

      const result: ImportResult = { 
        success: true, 
        message: `成功导入 ${courses.length} 条课程`,
        courses: courses,
        maxWeekDay: maxWeekDay
      };
      return result;
    } catch (e) {
      const error = e as Error;
      const result: ImportResult = { 
        success: false, 
        message: '解析CSV失败: ' + error.message, 
        courses: [], 
        maxWeekDay: 5 
      };
      return result;
    }
  }

  /**
   * 生成CSV模板内容
   */
  static getCSVTemplate(): string {
    return `课程名称,教师,教室,周几,开始节,结束节,开始周,结束周,备注
高等数学,张教授,教学楼A101,1,1,2,1,16,必修
大学英语,李老师,外语楼201,2,3,4,1,16,
程序设计,王老师,机房301,3,5,6,2,15,实验课`;
  }

  /**
   * 从URI读取并解析Excel文件
   * 注意：Excel解析需要第三方库支持，这里尝试简单解析
   */
  static async parseExcelFromUri(uri: string): Promise<ImportResult> {
    try {
      // 打开文件
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      
      // 获取文件大小
      const stat = fileIo.statSync(file.fd);
      const bufferSize = stat.size;
      
      // 读取前几个字节判断文件类型
      const headerBuffer = new ArrayBuffer(8);
      fileIo.readSync(file.fd, headerBuffer, { offset: 0, length: 8 });
      
      const header = new Uint8Array(headerBuffer);
      
      // xlsx文件以PK(zip)开头
      const isZip = header[0] === 0x50 && header[1] === 0x4B;
      
      if (!isZip) {
        // 可能是旧的xls格式，尝试作为CSV解析
        fileIo.closeSync(file);
        return await FileImportUtil.parseCSVFromUri(uri);
      }
      
      fileIo.closeSync(file);
      
      // xlsx文件需要解压和XML解析，这里提示用户转换
      const result: ImportResult = {
        success: false,
        message: 'Excel(.xlsx)文件需要转换：请在Excel中选择"另存为"，格式选择"CSV UTF-8"后导入',
        courses: [],
        maxWeekDay: 5
      };
      return result;
      
    } catch (e) {
      const error = e as Error;
      const result: ImportResult = {
        success: false,
        message: '读取Excel文件失败: ' + error.message,
        courses: [],
        maxWeekDay: 5
      };
      return result;
    }
  }

  /**
   * 将CSV内容转换为后端期望的格式
   * 用户格式: 课程名,星期,开始节次,结束节次,周次范围,教室,老师
   * 后端格式: 课程名,星期(数字),开始节次,结束节次,周次范围(无"周"字),教室,老师
   */
  static convertCSVForBackend(content: string): string {
    // 处理BOM头
    if (content.charCodeAt(0) === 0xFEFF) {
      content = content.substring(1);
    }
    
    const lines = content.split(/\r?\n/).filter((line: string) => line.trim());
    if (lines.length < 2) {
      return content;
    }
    
    const convertedLines: string[] = [lines[0]]; // 保留标题行
    
    for (let i = 1; i < lines.length; i++) {
      const line = lines[i].trim();
      if (!line) continue;
      
      const fields = line.split(',').map((f: string) => f.trim());
      
      if (fields.length >= 7) {
        // 格式: 课程名(0), 星期(1), 开始节次(2), 结束节次(3), 周次范围(4), 教室(5), 老师(6)
        
        // 转换星期
        const weekDay = FileImportUtil.parseWeekDay(fields[1]);
        fields[1] = weekDay > 0 ? weekDay.toString() : fields[1];
        
        // 转换周次范围: "1-16周" -> "1-16", "1-16(单)" -> "1-16(单)"
        let weekRange = fields[4];
        weekRange = weekRange.replace('周', ''); // 去掉"周"字
        fields[4] = weekRange;
        
        convertedLines.push(fields.join(','));
      } else {
        convertedLines.push(line);
      }
    }
    
    console.info('========== CSV格式转换 ==========');
    console.info(`原始行数: ${lines.length}`);
    console.info(`转换后行数: ${convertedLines.length}`);
    console.info(`前3行预览:`);
    for (let i = 0; i < Math.min(3, convertedLines.length); i++) {
      console.info(`  ${convertedLines[i]}`);
    }
    console.info('================================');
    
    return convertedLines.join('\n');
  }

  /**
   * 获取转换后的CSV内容（用于上传到后端）
   */
  static async getConvertedCSVContent(uri: string): Promise<string> {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const stat = fileIo.statSync(file.fd);
      const bufferSize = stat.size;
      const buffer = new ArrayBuffer(bufferSize);
      fileIo.readSync(file.fd, buffer);
      fileIo.closeSync(file);
      
      const uint8Array = new Uint8Array(buffer);
      const decoder = new util.TextDecoder('utf-8');
      const content = decoder.decodeToString(uint8Array);
      
      return FileImportUtil.convertCSVForBackend(content);
    } catch (e) {
      console.error('读取CSV文件失败: ' + (e as Error).message);
      return '';
    }
  }
}

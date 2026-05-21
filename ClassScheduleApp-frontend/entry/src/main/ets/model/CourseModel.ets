export class CourseModel {
  id: number = 0;
  name: string = '';
  teacher: string = '';
  classroom: string = '';
  dayOfWeek: number = 1;
  startSlot: number = 1;
  endSlot: number = 2;
  startWeek: number = 1;
  endWeek: number = 16;
  weekType: number = 0;
  color: string = '#1E90FF';
  remark: string = '';
  semesterId?: number;  // 所属学期ID
}

export class CourseTableResponse {
  code: number = 0;
  message: string = '';
  data: CourseModel[] = [];
}

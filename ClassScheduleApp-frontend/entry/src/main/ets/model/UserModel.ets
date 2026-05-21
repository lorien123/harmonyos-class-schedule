export class UserModel {
  id: number = 0;
  username: string = '';
  nickname: string = '';
  avatar: string = '';
  schoolName: string = '';
  studentId: string = '';
  department: string = '';
  major: string = '';
  phone: string = '';
  email: string = '';
  token: string = '';
  refreshToken: string = '';
}

export class LoginRequest {
  username: string = '';
  password: string = '';
}

export class ApiResponse<T> {
  code: number = 0;
  message: string = '';
  data: T | null = null;
}

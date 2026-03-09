/**
 * 通过 HTTP 请求本机 MySQL 后端 API（与 server/index.js 约定一致）
 */
import type { FireEvent, AddEventInput, EventStatus } from '../model/FireEvent';
import { getApiBaseUrl } from './ApiConfig';
import http from '@ohos.net.http';

/** 删除事件接口返回：ok 为 true 表示成功 */
interface DeleteEventResponse {
  ok?: boolean;
}

/** 用于解析 http 返回的 result 字段（可能为 string 或 object） */
interface HttpResponseResultExt {
  result?: string | object;
}

function ensureSlash(url: string): string {
  return url.endsWith('/') ? url : url + '/';
}

function parseResponse<T>(data: http.HttpResponse | undefined): T | null {
  if (!data) return null;
  const res = data as HttpResponseResultExt;
  if (typeof res.result === 'undefined') return null;
  const raw = res.result;
  if (typeof raw === 'string') {
    try {
      return JSON.parse(raw) as T;
    } catch (_) {
      return null;
    }
  }
  if (typeof raw === 'object' && raw !== null) {
    return raw as T;
  }
  return null;
}

/** 上传图片接口返回 */
export interface UploadImageResult {
  path?: string;
  error?: string;
}

export function httpUploadImage(base64: string): Promise<UploadImageResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const r: UploadImageResult = { error: '未配置后端' };
    return Promise.resolve(r);
  }
  const url = `${ensureSlash(base)}api/upload`;
  interface UploadBody { image: string; }
  const body: UploadBody = { image: base64 };
  return new Promise<UploadImageResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify(body),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 15000,
      readTimeout: 15000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const r: UploadImageResult = { error: err.message };
        resolve(r);
        return;
      }
      const obj = parseResponse<UploadImageResult>(data);
      if (obj && obj.path) {
        const r: UploadImageResult = { path: obj.path };
        resolve(r);
      } else {
        const msg = (obj && obj.error) ? obj.error : '上传失败';
        const r: UploadImageResult = { error: msg };
        resolve(r);
      }
    });
  });
}

/** 获取电脑上 server/uploads 文件夹里的图片文件名列表；error 表示连接失败 */
export interface UploadListResult {
  files: string[];
  error?: string;
}

export function httpGetUploadList(): Promise<UploadListResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const r: UploadListResult = { files: [], error: '未配置后端地址（ApiConfig.BASE_URL）' };
    return Promise.resolve(r);
  }
  const url = `${ensureSlash(base)}api/upload/list`;
  return new Promise<UploadListResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.GET,
      header: { 'Content-Type': 'application/json' },
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 8000,
      readTimeout: 8000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const r: UploadListResult = { files: [], error: err.message || '无法连接后端' };
        resolve(r);
        return;
      }
      const arr = parseResponse<string[]>(data);
      const list = Array.isArray(arr) ? arr : [];
      resolve({ files: list });
    });
  });
}

export async function httpGetEvents(): Promise<FireEvent[]> {
  const base = getApiBaseUrl();
  if (!base) return [];
  const url = `${ensureSlash(base)}api/events`;
  return new Promise<FireEvent[]>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.GET,
      header: { 'Content-Type': 'application/json' },
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        reject(err);
        return;
      }
      const arr = parseResponse<FireEvent[]>(data);
      resolve(Array.isArray(arr) ? arr : []);
    });
  });
}

export async function httpAddEvent(input: AddEventInput): Promise<FireEvent | null> {
  const base = getApiBaseUrl();
  if (!base) return null;
  const url = `${ensureSlash(base)}api/events`;
  return new Promise<FireEvent | null>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify({
        lat: input.lat,
        lng: input.lng,
        level: input.level,
        source: input.source,
        desc: input.desc,
        createdBy: input.createdBy ?? '',
        imagePath: input.imagePath ?? ''
      }),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        reject(err);
        return;
      }
      resolve(parseResponse<FireEvent>(data));
    });
  });
}

export async function httpUpdateStatus(id: string, status: EventStatus): Promise<boolean> {
  const base = getApiBaseUrl();
  if (!base) return false;
  const url = `${ensureSlash(base)}api/events/${encodeURIComponent(id)}/status`;
  return new Promise<boolean>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.PUT,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify({ status }),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error) => {
      req.destroy();
      if (err) {
        reject(err);
        return;
      }
      resolve(true);
    });
  });
}

/** 删除事件（对应 DELETE /api/events/:id） */
export function httpDeleteEvent(id: string): Promise<boolean> {
  const base = getApiBaseUrl();
  if (!base) return Promise.resolve(false);
  const url = `${ensureSlash(base)}api/events/${encodeURIComponent(id)}`;
  return new Promise<boolean>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.DELETE,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 8000,
      readTimeout: 8000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        resolve(false);
        return;
      }
      const obj = parseResponse<DeleteEventResponse>(data);
      resolve(obj !== null && obj.ok === true);
    });
  });
}

/** 登录校验：账号密码由指挥中心发放，后端校验 */
export interface LoginResult {
  ok: boolean;
  error?: string;
}

/** 事件火势风险（与 GET /api/events/:id/risk 返回一致） */
export interface EventRiskResult {
  eventId: string;
  riskScore: number;
  levelScore: number;
  windScore: number;
  humidityScore: number;
  windValue: number;
  humidityValue: number;
}

export function httpGetEventRisk(eventId: string): Promise<EventRiskResult | null> {
  const base = getApiBaseUrl();
  if (!base || !eventId) return Promise.resolve(null);
  const url = `${ensureSlash(base)}api/events/${encodeURIComponent(eventId)}/risk`;
  return new Promise<EventRiskResult | null>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 8000,
      readTimeout: 8000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        resolve(null);
        return;
      }
      const obj = parseResponse<EventRiskResult>(data);
      if (obj && typeof obj.riskScore === 'number') {
        resolve(obj);
      } else {
        resolve(null);
      }
    });
  });
}

export function httpLogin(account: string, password: string): Promise<LoginResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const r: LoginResult = { ok: false, error: '未配置后端' };
    return Promise.resolve(r);
  }
  const url = `${ensureSlash(base)}api/auth/login`;
  return new Promise<LoginResult>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify({ account: account.trim(), password }),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const r: LoginResult = { ok: false, error: err.message };
        resolve(r);
        return;
      }
      const obj = parseResponse<LoginResult>(data);
      const fallback: LoginResult = { ok: false, error: '请求异常' };
      resolve(obj ?? fallback);
    });
  });
}

/** 指挥中心发放账号：需填被授权人电话、邮箱 */
export interface CreateUserResult {
  ok?: boolean;
  message?: string;
  error?: string;
}

export function httpCreateUser(account: string, password: string, name: string, phone: string, email: string): Promise<CreateUserResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const r: CreateUserResult = { error: '未配置后端' };
    return Promise.resolve(r);
  }
  const url = `${ensureSlash(base)}api/admin/users`;
  return new Promise<CreateUserResult>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify({
        account: account.trim(),
        password,
        name: name.trim(),
        phone: phone.trim(),
        email: email.trim()
      }),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const r: CreateUserResult = { error: err.message };
        resolve(r);
        return;
      }
      const obj = parseResponse<CreateUserResult>(data);
      if (obj && obj.ok) {
        const r: CreateUserResult = { ok: true, message: obj.message ?? '发放成功' };
        resolve(r);
      } else {
        const msg = (obj && obj.error) ? obj.error : '发放失败';
        const r: CreateUserResult = { error: msg };
        resolve(r);
      }
    });
  });
}

/** 已发放用户项（列表用） */
export interface UserItem {
  id: number;
  account: string;
  name: string;
  phone: string;
  email: string;
  created_at: string;
}

/** 编辑用户请求体（对应 PUT /api/admin/users/:id） */
interface UpdateUserBody {
  name: string;
  phone: string;
  email: string;
  password?: string;
}

export function httpGetUserList(): Promise<UserItem[]> {
  const base = getApiBaseUrl();
  if (!base) return Promise.resolve([]);
  const url = `${ensureSlash(base)}api/admin/users`;
  return new Promise<UserItem[]>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.GET,
      header: { 'Content-Type': 'application/json' },
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        resolve([]);
        return;
      }
      const arr = parseResponse<UserItem[]>(data);
      resolve(Array.isArray(arr) ? arr : []);
    });
  });
}

/** 编辑已发放账号（授权人姓名、电话、邮箱、可选新密码） */
export function httpUpdateUser(id: number, name: string, phone: string, email: string, password?: string): Promise<CreateUserResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const r: CreateUserResult = { error: '未配置后端' };
    return Promise.resolve(r);
  }
  const url = `${ensureSlash(base)}api/admin/users/${id}`;
  const body: UpdateUserBody = {
    name: name.trim(),
    phone: phone.trim(),
    email: email.trim()
  };
  if (password && password.length > 0) {
    body.password = password;
  }
  return new Promise<CreateUserResult>((resolve, reject) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.PUT,
      header: { 'Content-Type': 'application/json' },
      extraData: JSON.stringify(body),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const r: CreateUserResult = { error: err.message };
        resolve(r);
        return;
      }
      const obj = parseResponse<CreateUserResult>(data);
      if (obj && obj.ok) {
        const r: CreateUserResult = { ok: true, message: obj.message ?? '修改成功' };
        resolve(r);
      } else {
        const msg = (obj && obj.error) ? obj.error : '请求失败，请检查网络与后端地址';
        const r: CreateUserResult = { error: msg };
        resolve(r);
      }
    });
  });
}

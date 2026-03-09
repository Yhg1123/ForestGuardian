/**
 * 协同设备 HTTP API（与 server/index.js /api/devices 约定一致）
 */
import type { CollaborativeDevice } from '../model/CollaborativeDevice';
import { getApiBaseUrl } from './ApiConfig';
import http from '@ohos.net.http';

interface HttpResponseResultExt {
  result?: string | object;
}

/** 接口返回的 ok/error 结构 */
interface ApiOkResponse {
  ok?: boolean;
  error?: string;
}

/** 刷新心跳返回 */
export interface RefreshResult {
  ok: boolean;
  error?: string;
}

/** POST 添加设备请求体 */
interface DeviceAddBody {
  id: string;
  name?: string;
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

export interface DeviceListResult {
  list: CollaborativeDevice[];
  error?: string;
}

export function httpGetDevices(): Promise<DeviceListResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const out: DeviceListResult = { list: [], error: '未配置后端' };
    return Promise.resolve(out);
  }
  const url = `${ensureSlash(base)}api/devices`;
  return new Promise<DeviceListResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.GET,
      header: { 'Content-Type': 'application/json' } as Record<string, string>,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const out: DeviceListResult = { list: [], error: err.message || '连接失败' };
        resolve(out);
        return;
      }
      const arr = parseResponse<CollaborativeDevice[]>(data);
      const list = Array.isArray(arr) ? arr : [];
      const out: DeviceListResult = { list };
      resolve(out);
    });
  });
}

export interface DeviceAddResult {
  ok: boolean;
  error?: string;
}

export function httpAddDevice(id: string, name?: string): Promise<DeviceAddResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const out: DeviceAddResult = { ok: false, error: '未配置后端' };
    return Promise.resolve(out);
  }
  const url = `${ensureSlash(base)}api/devices`;
  const body: DeviceAddBody = { id: id.trim() };
  if (name !== undefined && String(name).trim().length > 0) {
    body.name = String(name).trim();
  }
  return new Promise<DeviceAddResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/json' } as Record<string, string>,
      extraData: JSON.stringify(body),
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const out: DeviceAddResult = { ok: false, error: err.message };
        resolve(out);
        return;
      }
      const obj = parseResponse<ApiOkResponse>(data);
      if (obj && obj.ok) {
        const out: DeviceAddResult = { ok: true };
        resolve(out);
      } else {
        const msg = (obj && obj.error) ? obj.error : '添加失败';
        const out: DeviceAddResult = { ok: false, error: msg };
        resolve(out);
      }
    });
  });
}

export interface DeviceRemoveResult {
  ok: boolean;
  error?: string;
}

export function httpRemoveDevice(id: string): Promise<DeviceRemoveResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const out: DeviceRemoveResult = { ok: false, error: '未配置后端' };
    return Promise.resolve(out);
  }
  const url = `${ensureSlash(base)}api/devices/${encodeURIComponent(id.trim())}`;
  return new Promise<DeviceRemoveResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.DELETE,
      header: { 'Content-Type': 'application/json' } as Record<string, string>,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const out: DeviceRemoveResult = { ok: false, error: err.message };
        resolve(out);
        return;
      }
      const obj = parseResponse<ApiOkResponse>(data);
      if (obj && obj.ok) {
        const out: DeviceRemoveResult = { ok: true };
        resolve(out);
      } else {
        const msg = (obj && obj.error) ? obj.error : '移除失败';
        const out: DeviceRemoveResult = { ok: false, error: msg };
        resolve(out);
      }
    });
  });
}

export function httpRefreshDevicesHeartbeat(): Promise<RefreshResult> {
  const base = getApiBaseUrl();
  if (!base) {
    const out: RefreshResult = { ok: false, error: '未配置后端' };
    return Promise.resolve(out);
  }
  const url = `${ensureSlash(base)}api/devices/refresh`;
  return new Promise<RefreshResult>((resolve) => {
    const req = http.createHttp();
    req.request(url, {
      method: http.RequestMethod.PUT,
      header: { 'Content-Type': 'application/json' } as Record<string, string>,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 10000,
      readTimeout: 10000
    }, (err: Error, data: http.HttpResponse) => {
      req.destroy();
      if (err) {
        const out: RefreshResult = { ok: false, error: err.message };
        resolve(out);
        return;
      }
      const obj = parseResponse<ApiOkResponse>(data);
      const out: RefreshResult = { ok: !!(obj && obj.ok) };
      resolve(out);
    });
  });
}

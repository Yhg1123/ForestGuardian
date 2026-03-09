/**
 * 协同设备 Store
 * - 若已配置后端（ApiConfig.BASE_URL），则从数据库拉取/增删设备；否则使用内存预设列表。
 * - 当前协同对象存 AppStorage，供首页/同步范围展示。
 */
import type { CollaborativeDevice } from '../model/CollaborativeDevice';
import {
  COLLAB_SELECTED_DEVICE_ID_KEY,
  COLLAB_SELECTED_DEVICE_NAME_KEY,
  COLLAB_DEVICE_LIST_VERSION_KEY
} from '../model/CollaborativeDevice';
import { useRemoteApi } from './ApiConfig';
import { httpGetDevices, httpAddDevice, httpRemoveDevice, httpRefreshDevicesHeartbeat } from './HttpDeviceApi';

if (!AppStorage.Has(COLLAB_SELECTED_DEVICE_ID_KEY)) {
  AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_ID_KEY, '');
}
if (!AppStorage.Has(COLLAB_SELECTED_DEVICE_NAME_KEY)) {
  AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_NAME_KEY, '');
}
if (!AppStorage.Has(COLLAB_DEVICE_LIST_VERSION_KEY)) {
  AppStorage.SetOrCreate(COLLAB_DEVICE_LIST_VERSION_KEY, 0);
}

function notifyDeviceListChange() {
  const v = (AppStorage.Get(COLLAB_DEVICE_LIST_VERSION_KEY) as number) ?? 0;
  AppStorage.SetOrCreate(COLLAB_DEVICE_LIST_VERSION_KEY, v + 1);
}

/** 设备发现 fallback：未配置后端时使用的预设列表 */
const FALLBACK_DEVICES: CollaborativeDevice[] = [
  { id: 'dev_192_168_1_101', name: '无人机 (192.168.1.101)', online: true, lastHeartbeat: Date.now() - 49000 },
  { id: 'dev_192_168_1_102', name: '巡护人员李明带的手表 (192.168.1.102)', online: true, lastHeartbeat: Date.now() - 60000 },
  { id: 'dev_192_168_1_103', name: '处置人员王强的手表 (192.168.1.103)', online: false, lastHeartbeat: Date.now() - 540000 },
  { id: 'dev_192_168_1_104', name: '指挥中心的TV (192.168.1.104)', online: true, lastHeartbeat: Date.now() - 15000 },
  { id: 'dev_192_168_1_105', name: '观察员的手表 (192.168.1.105)', online: true, lastHeartbeat: Date.now() - 20000 }
];

class CollaborativeDeviceStoreImpl {
  private devices: CollaborativeDevice[] = [...FALLBACK_DEVICES];
  private useRealDiscovery: boolean = false;

  constructor() {
    this.tryRealDiscovery();
  }

  /** 从后端拉取设备列表并更新本地。返回 true 表示成功，false 表示失败（保留原列表） */
  async loadFromServer(): Promise<boolean> {
    if (!useRemoteApi()) return false;
    const res = await httpGetDevices();
    if (res.error || !res.list) return false;
    this.devices = res.list.length > 0 ? res.list : [...FALLBACK_DEVICES];
    notifyDeviceListChange();
    return true;
  }

  /** 若运行环境支持设备发现可在此接入；否则保持 fallback */
  private tryRealDiscovery(): void {
    // 第三方应用通常无 deviceManager 权限，此处不调用真实 API，仅用 fallback
    // 若需真实发现，可接入 @ohos.distributedDeviceManager（需系统权限或签名）
    this.useRealDiscovery = false;
  }

  getDeviceList(): CollaborativeDevice[] {
    const list: CollaborativeDevice[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      const d = this.devices[i];
      list.push({ id: d.id, name: d.name, online: d.online, lastHeartbeat: d.lastHeartbeat });
    }
    return list;
  }

  /** 刷新设备列表：配置了后端则请求接口并拉取最新列表，否则仅刷新本地心跳 */
  async refreshDiscovery(): Promise<void> {
    if (useRemoteApi()) {
      await httpRefreshDevicesHeartbeat();
      await this.loadFromServer();
      return;
    }
    const now = Date.now();
    const next: CollaborativeDevice[] = [];
    for (let i = 0; i < this.devices.length; i++) {
      const d = this.devices[i];
      next.push({
        id: d.id,
        name: d.name,
        online: d.online,
        lastHeartbeat: d.online ? (now - (i * 15000)) : d.lastHeartbeat
      });
    }
    this.devices = next;
    notifyDeviceListChange();
  }

  /** 添加设备。配置了后端则先请求接口再更新本地。返回 true 表示已添加 */
  async addDeviceById(deviceId: string, name?: string): Promise<boolean> {
    const id = deviceId.trim();
    if (!id) return false;
    if (this.devices.some(d => d.id === id)) return false;
    if (useRemoteApi()) {
      const res = await httpAddDevice(id, name);
      if (!res.ok) return false;
    }
    const newDev: CollaborativeDevice = {
      id,
      name: (name?.trim() && name.trim().length > 0) ? name.trim() : `设备 ${id}`,
      online: true,
      lastHeartbeat: Date.now()
    };
    this.devices.push(newDev);
    notifyDeviceListChange();
    return true;
  }

  /** 移除设备。配置了后端则先请求接口再更新本地。若移除的是当前协同则断开。返回 true 表示已移除 */
  async removeDeviceById(deviceId: string): Promise<boolean> {
    const id = deviceId.trim();
    if (!id) return false;
    const idx = this.devices.findIndex(d => d.id === id);
    if (idx < 0) return false;
    if (useRemoteApi()) {
      const res = await httpRemoveDevice(id);
      if (!res.ok) return false;
    }
    this.devices.splice(idx, 1);
    if (this.getSelectedDeviceId() === id) {
      AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_ID_KEY, '');
      AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_NAME_KEY, '');
    }
    notifyDeviceListChange();
    return true;
  }

  getSelectedDeviceId(): string {
    return (AppStorage.Get(COLLAB_SELECTED_DEVICE_ID_KEY) as string) ?? '';
  }

  getSelectedDeviceName(): string {
    return (AppStorage.Get(COLLAB_SELECTED_DEVICE_NAME_KEY) as string) ?? '';
  }

  /** 选择为当前协同对象 */
  setSelectedDevice(id: string, name: string): void {
    AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_ID_KEY, id);
    AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_NAME_KEY, name);
  }

  /** 断开：清除当前协同对象 */
  disconnect(): void {
    AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_ID_KEY, '');
    AppStorage.SetOrCreate(COLLAB_SELECTED_DEVICE_NAME_KEY, '');
  }

  /** 是否已连接协同对象 */
  isConnected(): boolean {
    return this.getSelectedDeviceId().length > 0;
  }
}

export const CollaborativeDeviceStore = new CollaborativeDeviceStoreImpl();

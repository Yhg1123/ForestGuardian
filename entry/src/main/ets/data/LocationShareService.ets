/**
 * 位置协同服务（为后续开发做铺垫）
 * - 与当前协同设备共享本机位置
 * - 获取协同设备的实时位置
 * 后续可接入：@ohos.geoLocationManager、后端位置同步接口、WebSocket 等
 */
export interface GeoPosition {
  lat: number;
  lng: number;
  /** 可选：时间戳，用于显示“多久前” */
  updatedAt?: number;
}

const KEY_MY_POSITION_SHARED = 'locationShare_myPositionShared';
const KEY_PEER_POSITION_PREFIX = 'locationShare_peer_';

/** 是否已向当前协同设备共享我的位置（仅本地状态，后续可改为服务端同步） */
export function isMyPositionShared(deviceId: string): boolean {
  const key = `${KEY_MY_POSITION_SHARED}_${deviceId}`;
  return (AppStorage.Get(key) as boolean) ?? false;
}

export function setMyPositionShared(deviceId: string, shared: boolean): void {
  const key = `${KEY_MY_POSITION_SHARED}_${deviceId}`;
  AppStorage.SetOrCreate(key, shared);
}

/** 缓存对方设备位置，供 UI 展示（后续可改为从服务端/设备直连拉取） */
export function getCachedPeerPosition(deviceId: string): GeoPosition | null {
  const key = `${KEY_PEER_POSITION_PREFIX}${deviceId}`;
  const raw = AppStorage.Get(key) as GeoPosition | undefined;
  if (raw !== undefined && raw !== null && typeof raw.lat === 'number' && typeof raw.lng === 'number') {
    return raw;
  }
  return null;
}

export function setCachedPeerPosition(deviceId: string, pos: GeoPosition | null): void {
  const key = `${KEY_PEER_POSITION_PREFIX}${deviceId}`;
  if (pos) {
    const value: GeoPosition = {
      lat: pos.lat,
      lng: pos.lng,
      updatedAt: pos.updatedAt ?? Date.now()
    };
    AppStorage.SetOrCreate(key, value);
  } else {
    AppStorage.Delete(key);
  }
}

/**
 * 向指定设备共享本机位置（预留接口）
 * 后续实现：获取系统定位 -> 上报服务端 / 通过通道推送给该设备
 */
export function shareMyPosition(deviceId: string): Promise<void> {
  // TODO: 接入 geoLocationManager.getCurrentLocation，再上报到后端或直连设备
  setMyPositionShared(deviceId, true);
  return Promise.resolve();
}

/**
 * 停止向该设备共享位置
 */
export function stopSharingMyPosition(deviceId: string): void {
  setMyPositionShared(deviceId, false);
}

/**
 * 获取协同设备的当前位置（预留接口）
 * 后续实现：从服务端/设备通道拉取该设备上报的位置
 */
export function getPeerPosition(deviceId: string): Promise<GeoPosition | null> {
  // TODO: 请求后端 GET /api/devices/:id/position 或通过长连接收对方位置
  const cached = getCachedPeerPosition(deviceId);
  if (cached) return Promise.resolve(cached);
  // 暂无真实数据时返回 null，后续接入真实接口
  return Promise.resolve(null);
}

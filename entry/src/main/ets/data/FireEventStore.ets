/**
 * 火情事件存储：内存 + 分布式 KV 同步（或本机 MySQL 后端 HTTP 同步）
 * - 当 ApiConfig.BASE_URL 为空：使用分布式 KV，同账号同网多设备同步
 * - 当 ApiConfig.BASE_URL 已设置：使用本机 MySQL 后端，GET/POST/PUT 与 server 同步，手机/TV 两端数据一致
 */
import type { FireEvent, EventLevel, EventSource, EventStatus, AddEventInput } from '../model/FireEvent';
import distributedKVStore from '@ohos.data.distributedKVStore';
import { useRemoteApi } from './ApiConfig';
import { httpGetEvents, httpAddEvent, httpUpdateStatus, httpDeleteEvent } from './HttpFireEventApi';

const EVENT_LIST_VERSION_KEY = 'eventListVersion';
const SYNC_STATUS_KEY = 'syncStatus';

export type SyncStatus = 'Connected' | 'Syncing' | 'Offline';

if (!AppStorage.Has(EVENT_LIST_VERSION_KEY)) {
  AppStorage.SetOrCreate(EVENT_LIST_VERSION_KEY, 0);
}
if (!AppStorage.Has(SYNC_STATUS_KEY)) {
  AppStorage.SetOrCreate(SYNC_STATUS_KEY, 'Offline');
}

// 通知 UI 刷新：分布式同步后或本地增改后调用，列表页通过 @StorageLink('eventListVersion') 监听
function notifyListChange() {
  const v = (AppStorage.Get(EVENT_LIST_VERSION_KEY) as number) ?? 0;
  AppStorage.SetOrCreate(EVENT_LIST_VERSION_KEY, v + 1);
}

function setSyncStatus(status: SyncStatus) {
  AppStorage.SetOrCreate(SYNC_STATUS_KEY, status);
}

const FIRE_EVENTS_KEY = 'fire_events';
const STORE_ID = 'forest_guardian_fire_events';

class FireEventStoreImpl {
  private events: FireEvent[] = [];
  private idCounter: number = 1;
  private kvStore: distributedKVStore.SingleKVStore | null = null;
  private inited: boolean = false;

  /**
   * 在 EntryAbility 中调用，传入 context（如 this.context）
   */
  async init(context: Context): Promise<void> {
    if (this.inited) {
      return;
    }
    if (useRemoteApi()) {
      try {
        await this.loadFromRemote();
        this.inited = true;
        setSyncStatus('Connected');
      } catch (_e) {
        setSyncStatus('Offline');
      }
      return;
    }
    try {
      const kvManager = distributedKVStore.createKVManager({
        context: context,
        bundleName: 'com.example.forestguardian'
      });
      const options: distributedKVStore.Options = {
        createIfMissing: true,
        encrypt: false,
        kvStoreType: distributedKVStore.KVStoreType.SINGLE_VERSION,
        securityLevel: distributedKVStore.SecurityLevel.S1
      };
      this.kvStore = await kvManager.getKVStore(STORE_ID, options) as distributedKVStore.SingleKVStore;

      await this.loadFromRemote();
      this.subscribeRemote();
      this.inited = true;
      setSyncStatus('Connected');
    } catch (_e) {
      setSyncStatus('Offline');
    }
  }

  private async loadFromRemote(): Promise<void> {
    if (useRemoteApi()) {
      try {
        const arr = await httpGetEvents();
        this.events = arr;
        if (arr.length > 0) {
          this.idCounter = Math.max(1, ...arr.map(e => {
            const n = parseInt(e.id.split('_').pop() ?? '1', 10);
            return isNaN(n) ? 1 : n + 1;
          }));
        }
        notifyListChange();
      } catch (_) {
        // 网络失败保留当前内存数据
      }
      return;
    }
    if (!this.kvStore) return;
    try {
      const value = await this.kvStore.get(FIRE_EVENTS_KEY);
      if (value && typeof value === 'string') {
        const arr = JSON.parse(value) as FireEvent[];
        if (Array.isArray(arr)) {
          this.events = arr;
          if (arr.length > 0) {
            this.idCounter = Math.max(1, ...arr.map(e => {
              const n = parseInt(e.id.split('_').pop() ?? '1', 10);
              return isNaN(n) ? 1 : n + 1;
            }));
          }
          notifyListChange();
        }
      }
    } catch (_) {
      // 首次无数据或解析失败则保持空列表
    }
  }

  // 监听远端设备对 KV 的变更，收到后拉取最新数据并 notifyListChange 刷新 UI
  private subscribeRemote(): void {
    if (!this.kvStore) return;
    try {
      const observer = () => {
        this.loadFromRemote();
      };
      this.kvStore.on('dataChange', distributedKVStore.SubscribeType.SUBSCRIBE_TYPE_REMOTE, observer);
    } catch (_) {
      setSyncStatus('Offline');
    }
  }

  // 将内存事件列表写入分布式 KV，供其他设备订阅拉取
  private async persist(): Promise<void> {
    if (!this.kvStore) return;
    setSyncStatus('Syncing');
    try {
      const value = JSON.stringify(this.events);
      await this.kvStore.put(FIRE_EVENTS_KEY, value);
      setSyncStatus('Connected');
    } catch (_) {
      setSyncStatus('Offline');
    }
  }

  /**
   * 主动从远端拉取最新事件列表（后端或分布式 KV），供首页「刷新」按钮调用
   */
  async refreshFromRemote(): Promise<void> {
    await this.loadFromRemote();
  }

  addEvent(input: AddEventInput): FireEvent {
    const createdBy = input.createdBy ?? ((AppStorage.Get('currentAccount') as string) ?? '');
    const imagePath = input.imagePath ?? '';
    if (useRemoteApi()) {
      const fallback: FireEvent = {
        id: `e_${Date.now()}_${this.idCounter++}`,
        time: Date.now(),
        lat: input.lat,
        lng: input.lng,
        level: input.level,
        source: input.source,
        desc: input.desc,
        status: '待核实',
        createdBy,
        imagePath
      };
      this.events.push(fallback);
      notifyListChange();
      const withCreator: AddEventInput = {
        lat: input.lat,
        lng: input.lng,
        level: input.level,
        source: input.source,
        desc: input.desc,
        createdBy,
        imagePath
      };
      httpAddEvent(withCreator).then((_remote) => {
        this.loadFromRemote();
      }).catch(() => {});
      return fallback;
    }
    const id = `e_${Date.now()}_${this.idCounter++}`;
    const event: FireEvent = {
      id,
      time: Date.now(),
      lat: input.lat,
      lng: input.lng,
      level: input.level,
      source: input.source,
      desc: input.desc,
      status: '待核实',
      createdBy,
      imagePath
    };
    this.events.push(event);
    notifyListChange();
    this.persist();
    return event;
  }

  updateStatus(id: string, status: EventStatus): boolean {
    const index = this.events.findIndex(e => e.id === id);
    if (index < 0) {
      return false;
    }
    const old = this.events[index];
    const updated: FireEvent = {
      id: old.id,
      time: old.time,
      lat: old.lat,
      lng: old.lng,
      level: old.level,
      source: old.source,
      desc: old.desc,
      status,
      createdBy: old.createdBy,
      imagePath: old.imagePath
    };
    this.events[index] = updated;
    notifyListChange();
    if (useRemoteApi()) {
      httpUpdateStatus(id, status).then(() => {
        // 不再在此处调用 loadFromRemote()，避免用服务器滞后数据覆盖本地，导致列表与详情状态不一致
      }).catch(() => {});
      return true;
    }
    this.persist();
    return true;
  }

  /** 删除事件：本地立即移除并刷新，有后端则再请求 DELETE 同步 */
  deleteEvent(id: string): boolean {
    const index = this.events.findIndex(e => e.id === id);
    if (index < 0) return false;
    this.events.splice(index, 1);
    notifyListChange();
    if (useRemoteApi()) {
      httpDeleteEvent(id).catch(() => {});
      return true;
    }
    this.persist();
    return true;
  }

  listEvents(): FireEvent[] {
    const result: FireEvent[] = [];
    for (let i = 0; i < this.events.length; i++) {
      const e = this.events[i];
      result.push({
        id: e.id,
        time: e.time,
        lat: e.lat,
        lng: e.lng,
        level: e.level,
        source: e.source,
        desc: e.desc,
        status: e.status,
        createdBy: e.createdBy,
        imagePath: e.imagePath
      });
    }
    return result;
  }

  getById(id: string): FireEvent | undefined {
    const e = this.events.find(x => x.id === id);
    if (!e) return undefined;
    return {
      id: e.id,
      time: e.time,
      lat: e.lat,
      lng: e.lng,
      level: e.level,
      source: e.source,
      desc: e.desc,
      status: e.status,
      createdBy: e.createdBy,
      imagePath: e.imagePath
    };
  }

  getSyncStatus(): SyncStatus {
    return (AppStorage.Get(SYNC_STATUS_KEY) as SyncStatus) ?? 'Offline';
  }

  /**
   * 一键生成 5 条不同等级/来源的模拟事件，便于联调
   */
  addMockEvents(): void {
    const sources: EventSource[] = ['巡护', '无人机', '传感器'];
    const levels: EventLevel[] = [1, 2, 3];
    const descs: string[] = ['北坡发现烟点', '红外热源报警', '巡护员上报火情', '无人机巡检发现', '传感器温度异常'];
    for (let i = 0; i < 5; i++) {
      const input: AddEventInput = {
        lat: 28 + Math.random() * 12,
        lng: 108 + Math.random() * 25,
        level: levels[i % 3],
        source: sources[i % 3],
        desc: descs[i] ?? `模拟事件${i + 1}`
      };
      this.addEvent(input);
    }
  }
}

export const FireEventStore = new FireEventStoreImpl();

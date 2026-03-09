/**
 * 火情事件数据模型
 */
export type EventLevel = 1 | 2 | 3;

export type EventSource = '巡护' | '无人机' | '传感器';

export type EventStatus = '待核实' | '处理中' | '已解除';

export interface FireEvent {
  id: string;
  time: number;
  lat: number;
  lng: number;
  level: EventLevel;
  source: EventSource;
  desc: string;
  status: EventStatus;
  /** 上传人账号（指挥中心可看谁上传） */
  createdBy?: string;
  /** 图片资源名或路径（如 forest_tower） */
  imagePath?: string;
}

/** addEvent 入参，避免 ArkTS 对象字面量类型限制 */
export interface AddEventInput {
  lat: number;
  lng: number;
  level: EventLevel;
  source: EventSource;
  desc: string;
  createdBy?: string;
  imagePath?: string;
}

export const EVENT_LEVEL_LABELS: Record<EventLevel, string> = {
  1: '一般',
  2: '较大',
  3: '重大'
};

export const EVENT_SOURCE_OPTIONS: EventSource[] = ['巡护', '无人机', '传感器'];

export const EVENT_STATUS_OPTIONS: EventStatus[] = ['待核实', '处理中', '已解除'];

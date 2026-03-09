/**
 * 协同设备数据模型
 */
export interface CollaborativeDevice {
  id: string;
  name: string;
  online: boolean;
  lastHeartbeat: number;
}

export const COLLAB_SELECTED_DEVICE_ID_KEY = 'collabSelectedDeviceId';
export const COLLAB_SELECTED_DEVICE_NAME_KEY = 'collabSelectedDeviceName';
export const COLLAB_DEVICE_LIST_VERSION_KEY = 'collabDeviceListVersion';

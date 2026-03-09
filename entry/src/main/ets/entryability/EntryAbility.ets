import UIAbility from '@ohos.app.ability.UIAbility';
import hilog from '@ohos.hilog';
import window from '@ohos.window';
import { FireEventStore } from '../data/FireEventStore';

const CONTINUATION_EVENT_ID_KEY = 'continuationEventId';

/** 判断当前是否为 TV 段（大屏），用于多段融合：TV 段直接进入指挥中心 */
function isTvSegment(context: Context): boolean {
  try {
    const capability = context.resourceManager.getDeviceCapabilitySync();
    const deviceType = capability.deviceType;
    // DEVICE_TYPE_TV 一般为 2，或通过 DeviceType 枚举比较
    if (typeof deviceType === 'number' && deviceType === 2) {
      return true;
    }
    return false;
  } catch (_e) {
    return false;
  }
}

export default class EntryAbility extends UIAbility {
  private launchWantParams: Record<string, Object> | undefined = undefined;

  onCreate(want: object, launchParam: object) {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onCreate');
    const w = want as Record<string, object>;
    if (w && w['parameters']) {
      this.launchWantParams = w['parameters'] as Record<string, Object>;
    }
    if (!AppStorage.Has('currentRole')) {
      AppStorage.SetOrCreate('currentRole', '');
    }
    if (!AppStorage.Has('hasAccountAuth')) {
      AppStorage.SetOrCreate('hasAccountAuth', false);
    }
    if (!AppStorage.Has('isCommandAuthorized')) {
      AppStorage.SetOrCreate('isCommandAuthorized', false);
    }
    FireEventStore.init(this.context);
    AppStorage.SetOrCreate('isTvSegment', isTvSegment(this.context));
  }

  onDestroy() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    const targetPage = this.launchWantParams?.['targetPage'] as string | undefined;
    const eventId = this.launchWantParams?.['eventId'] as string | undefined;
    const loadCommandCenter = (targetPage === 'CommandCenter' && eventId);

    // 1）流转场景：手机端发起流转并带 eventId 时，大屏直接打开指挥中心并展示该事件
    if (loadCommandCenter) {
      AppStorage.SetOrCreate(CONTINUATION_EVENT_ID_KEY, eventId);
      windowStage.loadContent('pages/CommandCenter', (err: Error) => {
        if (err && (err as Error).message) {
          hilog.error(0x0000, 'testTag', 'Failed to load CommandCenter. Cause: %{public}s', (err as Error).message);
          return;
        }
        hilog.info(0x0000, 'testTag', 'CommandCenter loaded.');
      });
      return;
    }

    // 2）多段融合 - TV 段：在 TV/大屏上直接启动时，默认进入指挥中心（TV 段）
    if (isTvSegment(this.context)) {
      hilog.info(0x0000, 'testTag', 'TV segment: load CommandCenter as default.');
      windowStage.loadContent('pages/CommandCenter', (err: Error) => {
        if (err && (err as Error).message) {
          hilog.error(0x0000, 'testTag', 'Failed to load CommandCenter. Cause: %{public}s', (err as Error).message);
          return;
        }
        hilog.info(0x0000, 'testTag', 'CommandCenter (TV segment) loaded.');
      });
      return;
    }

    // 3）手机/平板段：账号登录 -> 身份选择 -> 事件列表
    const currentRole = (AppStorage.Get('currentRole') as string) ?? '';
    const hasAccountAuth = (AppStorage.Get('hasAccountAuth') as boolean) ?? false;
    let firstPage: string;
    if (currentRole.length > 0) {
      firstPage = 'pages/EventList';
    } else if (hasAccountAuth) {
      firstPage = 'pages/Login';
    } else {
      firstPage = 'pages/AccountLogin';
    }
    windowStage.loadContent(firstPage, (err: Error) => {
      if (err && (err as Error).message) {
        hilog.error(0x0000, 'testTag', 'Failed to load first page. Cause: %{public}s', (err as Error).message);
        return;
      }
      hilog.info(0x0000, 'testTag', 'First page loaded.');
    });
  }

  onWindowStageDestroy() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground() {
    hilog.info(0x0000, 'testTag', '%{public}s', 'Ability onBackground');
  }
}

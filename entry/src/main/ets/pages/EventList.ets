// 首页：火情事件列表 + 统计卡片 + 新增事件
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import type { FireEvent } from '../model/FireEvent';
import { EVENT_LEVEL_LABELS } from '../model/FireEvent';
import { FireEventStore } from '../data/FireEventStore';
import { CollaborativeDeviceStore } from '../data/CollaborativeDeviceStore';

/** 仅指挥中心可进入指挥大屏；巡护/处置/观察员看个人汇报数据 */
const ROLE_COMMAND = 'COMMAND';

@Entry
@Component
struct HomePage {
  @State eventList: FireEvent[] = FireEventStore.listEvents();
  @StorageLink('eventListVersion') @Watch('onVersionChange') eventListVersion: number = 0;
  @StorageLink('syncStatus') syncStatus: string = 'Offline';
  @StorageLink('collabSelectedDeviceName') collabDeviceName: string = '';
  @StorageLink('currentRole') currentRole: string = '';
  @StorageLink('currentAccount') currentAccount: string = '';

  onVersionChange() {
    this.eventList = FireEventStore.listEvents();
  }

  /** 从详情/其他页返回时刷新列表，保证右侧状态小标与统计、详情一致 */
  onPageShow() {
    this.eventList = FireEventStore.listEvents();
  }

  /** 当前身份下可见的事件列表：指挥中心看全部，其余看个人汇报 */
  private getDisplayList(): FireEvent[] {
    const list = this.eventList;
    if (this.currentRole === ROLE_COMMAND) return list;
    if (!this.currentAccount || this.currentAccount.length === 0) return list;
    return list.filter((e: FireEvent) => (e.createdBy ?? '') === this.currentAccount);
  }

  build() {
    Column() {
      Row() {
        Text('林火应急')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        Blank()
        Button('刷新')
          .fontSize(14)
          .onClick(() => {
            FireEventStore.refreshFromRemote().then(() => {
              this.eventList = FireEventStore.listEvents();
              promptAction.showToast({ message: '已刷新' });
            });
          })
        Button('协同设备')
          .fontSize(14)
          .margin({ left: 8 })
          .onClick(() => router.pushUrl({ url: 'pages/DeviceCollaboration' }))
        if (this.currentRole === ROLE_COMMAND) {
          Button('指挥大屏')
            .fontSize(14)
            .margin({ left: 8 })
            .onClick(() => router.pushUrl({ url: 'pages/CommandCenter' }))
        }
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#f5f5f5')

      // 实景横幅
      Image($r('app.media.forest_panorama'))
        .width('100%')
        .height(100)
        .objectFit(ImageFit.Cover)
        .margin({ left: 12, right: 12, top: 4 })

      if (this.collabDeviceName) {
        Row() {
          Text(`与 ${this.collabDeviceName} 协同`)
            .fontSize(12)
            .fontColor('#1565c0')
        }
        .width('100%')
        .padding({ left: 16, top: 4, bottom: 4 })
      }

      // 鸿蒙分布式能力展示区（冲奖展示）
      Column() {
        Text('鸿蒙分布式能力展示区')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor('#333')
          .margin({ bottom: 8 })
        Row() {
          Column() {
            Text('分布式数据')
              .fontSize(12)
              .fontColor('#666')
            Text(this.syncStatus === 'Connected' ? '已连接' : this.syncStatus === 'Syncing' ? '同步中' : '离线')
              .fontSize(13)
              .fontColor(this.syncStatus === 'Connected' ? '#2e7d32' : this.syncStatus === 'Syncing' ? '#f57c00' : '#c62828')
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .padding(8)
          .backgroundColor('#fafafa')
          .borderRadius(6)
          .margin(2)
          Column() {
            Text('跨端流转')
              .fontSize(12)
              .fontColor('#666')
            Text(this.collabDeviceName ? '已选设备' : '已支持')
              .fontSize(13)
              .fontColor('#1976d2')
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .padding(8)
          .backgroundColor('#fafafa')
          .borderRadius(6)
          .margin(2)
          Column() {
            Text('设备发现')
              .fontSize(12)
              .fontColor('#666')
            Text(`已启用 · ${CollaborativeDeviceStore.getDeviceList().length}台`)
              .fontSize(13)
              .fontColor('#555')
              .margin({ top: 2 })
          }
          .layoutWeight(1)
          .padding(8)
          .backgroundColor('#fafafa')
          .borderRadius(6)
          .margin(2)
        }
        .width('100%')
      }
      .width('100%')
      .padding(12)
      .backgroundColor('#fff')
      .margin({ left: 12, right: 12, top: 4 })
      .borderRadius(8)

      if (this.currentRole.length > 0 && this.currentRole !== ROLE_COMMAND) {
        Text('以下为本人汇报数据')
          .fontSize(12)
          .fontColor('#666')
          .alignSelf(ItemAlign.Start)
          .margin({ left: 16, top: 4 })
      }

      // 统计卡片（指挥中心看总数，巡护/处置/观察员看个人汇报统计）
      Row() {
        Column() {
          Text(this.getDisplayList().length.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1976d2')
          Text('总数')
            .fontSize(12)
            .fontColor('#666')
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#e3f2fd')
        .borderRadius(8)
        .margin(4)

        Column() {
          Text(this.getDisplayList().filter(e => e.status === '待核实').length.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#ff9800')
          Text('待核实')
            .fontSize(12)
            .fontColor('#666')
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#fff3e0')
        .borderRadius(8)
        .margin(4)

        Column() {
          Text(this.getDisplayList().filter(e => e.status === '处理中').length.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#2196f3')
          Text('处理中')
            .fontSize(12)
            .fontColor('#666')
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#e3f2fd')
        .borderRadius(8)
        .margin(4)

        Column() {
          Text(this.getDisplayList().filter(e => e.status === '已解除').length.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor('#4caf50')
          Text('已解除')
            .fontSize(12)
            .fontColor('#666')
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor('#e8f5e9')
        .borderRadius(8)
        .margin(4)
      }
      .width('100%')
      .padding(12)

      List({ space: 8 }) {
        ForEach(this.getDisplayList(), (item: FireEvent) => {
          ListItem() {
            Row() {
              Column() {
                Text(item.desc || '无描述')
                  .fontSize(16)
                  .fontColor('#333')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(`${item.source} · ${EVENT_LEVEL_LABELS[item.level]} · ${this.formatTime(item.time)}`)
                  .fontSize(12)
                  .fontColor('#999')
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text(item.status)
                .fontSize(12)
                .fontColor(this.statusColor(item.status))
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .backgroundColor(this.statusBg(item.status))
                .borderRadius(4)
            }
            .width('100%')
            .padding(12)
            .backgroundColor('#fff')
            .borderRadius(8)
            .onClick(() => {
              router.pushUrl({
                url: 'pages/EventDetail',
                params: { eventId: item.id }
              });
            })
          }
        }, (item: FireEvent) => `${item.id}_${item.status}`)
      }
      .layoutWeight(1)
      .width('100%')
      .padding({ left: 12, right: 12 })
      .divider({ strokeWidth: 0 })
      .scrollBar(BarState.Off)

      Row() {
        Button('+ 新增事件')
          .layoutWeight(1)
          .height(44)
          .fontSize(16)
          .backgroundColor('#1976d2')
          .onClick(() => {
            router.pushUrl({ url: 'pages/AddEvent' });
          })
      }
      .width('90%')
      .margin(16)
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#f0f0f0')
  }

  private formatTime(ts: number): string {
    const d = new Date(ts);
    const m = (d.getMonth() + 1).toString().padStart(2, '0');
    const day = d.getDate().toString().padStart(2, '0');
    const h = d.getHours().toString().padStart(2, '0');
    const min = d.getMinutes().toString().padStart(2, '0');
    return `${m}-${day} ${h}:${min}`;
  }

  private statusColor(s: string): string {
    if (s === '待核实') return '#e65100';
    if (s === '处理中') return '#1976d2';
    return '#2e7d32';
  }

  private statusBg(s: string): string {
    if (s === '待核实') return '#fff3e0';
    if (s === '处理中') return '#e3f2fd';
    return '#e8f5e9';
  }
}

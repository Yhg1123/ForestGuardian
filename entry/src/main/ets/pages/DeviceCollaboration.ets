// 协同设备页：已发现设备列表、当前协同对象、断开/重连、位置协同预留
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import type { CollaborativeDevice } from '../model/CollaborativeDevice';
import { CollaborativeDeviceStore } from '../data/CollaborativeDeviceStore';
import {
  shareMyPosition,
  stopSharingMyPosition,
  getPeerPosition,
  isMyPositionShared
} from '../data/LocationShareService';

@Entry
@Component
struct DeviceCollaboration {
  @State deviceList: CollaborativeDevice[] = CollaborativeDeviceStore.getDeviceList();
  @StorageLink('collabSelectedDeviceId') selectedId: string = '';
  @State manualDeviceId: string = '';
  /** 对方位置展示文案（预留：后续可改为地图标点） */
  @State peerPositionText: string = '';
  /** 是否已向当前设备共享位置，用于驱动按钮文案与颜色更新 */
  @State myPositionShared: boolean = false;

  aboutToAppear(): void {
    CollaborativeDeviceStore.loadFromServer().then(() => {
      this.deviceList = [...CollaborativeDeviceStore.getDeviceList()];
    });
  }

  private refreshList(): void {
    CollaborativeDeviceStore.refreshDiscovery().then(() => {
      this.deviceList = [...CollaborativeDeviceStore.getDeviceList()];
    });
  }

  private formatHeartbeat(ts: number): string {
    const sec = Math.floor((Date.now() - ts) / 1000);
    if (sec < 60) return `${sec}秒前`;
    if (sec < 3600) return `${Math.floor(sec / 60)}分钟前`;
    return `${Math.floor(sec / 3600)}小时前`;
  }

  /** 当前选中设备显示名：与列表同源，保证顶部横幅与列表高亮一致 */
  private getSelectedDisplayName(): string {
    const d = this.deviceList.find((item: CollaborativeDevice) => item.id === this.selectedId);
    if (d) return d.name;
    return CollaborativeDeviceStore.getSelectedDeviceName();
  }

  @Builder
  deleteButtonBuilder(d: CollaborativeDevice) {
    Row() {
      Text('删除')
        .fontSize(16)
        .fontColor('#fff')
        .padding(20)
        .backgroundColor('#f44336')
        .onClick(() => {
          CollaborativeDeviceStore.removeDeviceById(d.id).then((removed: boolean) => {
            if (removed) {
              if (this.selectedId === d.id) {
                this.selectedId = '';
              }
              this.deviceList = [...CollaborativeDeviceStore.getDeviceList()];
              promptAction.showToast({ message: '已移除' });
            } else {
              promptAction.showToast({ message: '移除失败' });
            }
          });
        })
    }
    .height('100%')
  }

  build() {
    Column() {
      Row() {
        Button('返回')
          .fontSize(16)
          .onClick(() => router.back())
        Text('协同设备')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 12 })
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#f5f5f5')

      if (this.selectedId.length > 0) {
        Row() {
          Text(`当前协同对象：${this.getSelectedDisplayName()}`)
            .fontSize(14)
            .fontColor('#1976d2')
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#e3f2fd')

        Column() {
          Text('位置协同')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333')
            .alignSelf(ItemAlign.Start)
          Row() {
            Button(this.myPositionShared ? '取消共享位置' : '向该设备共享我的位置')
              .fontSize(13)
              .backgroundColor(this.myPositionShared ? '#9e9e9e' : '#2196f3')
              .onClick(() => {
                if (this.myPositionShared) {
                  stopSharingMyPosition(this.selectedId);
                  this.myPositionShared = false;
                  promptAction.showToast({ message: '已停止共享位置' });
                } else {
                  shareMyPosition(this.selectedId).then(() => {
                    this.myPositionShared = true;
                    promptAction.showToast({ message: '已开启位置共享（后续将同步到对方）' });
                  });
                }
              })
            Button('查看该设备位置')
              .fontSize(13)
              .backgroundColor('#4caf50')
              .margin({ left: 8 })
              .onClick(() => {
                getPeerPosition(this.selectedId).then((pos) => {
                  if (pos) {
                    this.peerPositionText = `对方位置：${pos.lat.toFixed(4)}, ${pos.lng.toFixed(4)}`;
                    promptAction.showToast({ message: this.peerPositionText });
                  } else {
                    this.peerPositionText = '暂无对方位置（后续将实时同步）';
                    promptAction.showToast({ message: this.peerPositionText });
                  }
                });
              })
          }
          .margin({ top: 8 })
          if (this.peerPositionText.length > 0) {
            Text(this.peerPositionText)
              .fontSize(12)
              .fontColor('#666')
              .margin({ top: 6 })
          }
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#f5f5f5')
        .alignItems(HorizontalAlign.Start)
      }

      Row() {
        TextInput({ placeholder: '设备ID（可选）', text: this.manualDeviceId })
          .layoutWeight(1)
          .height(40)
          .onChange((v: string) => { this.manualDeviceId = v; })
        Button('添加')
          .fontSize(14)
          .margin({ left: 8 })
          .onClick(() => {
          const id = this.manualDeviceId.trim();
          if (id.length === 0) {
            promptAction.showToast({ message: '请输入设备ID' });
            return;
          }
          CollaborativeDeviceStore.addDeviceById(this.manualDeviceId).then((added: boolean) => {
            if (added) {
              this.deviceList = [...CollaborativeDeviceStore.getDeviceList()];
              this.manualDeviceId = '';
              promptAction.showToast({ message: '已添加' });
            } else {
              promptAction.showToast({ message: '该设备已在列表中或请求失败' });
            }
          });
        })
      }
      .width('100%')
      .padding(12)

      Row() {
        Button('刷新')
          .fontSize(14)
          .backgroundColor('#4caf50')
          .onClick(() => this.refreshList())
        Button('断开')
          .fontSize(14)
          .backgroundColor('#f44336')
          .margin({ left: 12 })
          .onClick(() => {
            CollaborativeDeviceStore.disconnect();
            this.selectedId = '';
            this.myPositionShared = false;
            this.peerPositionText = '';
          })
      }
      .width('100%')
      .padding(12)

      Text('已发现设备')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .alignSelf(ItemAlign.Start)
        .margin({ left: 16, top: 8 })

      List({ space: 8 }) {
        ForEach(this.deviceList, (d: CollaborativeDevice) => {
          ListItem() {
            Row() {
              Column() {
                Text(d.name)
                  .fontSize(16)
                  .fontColor('#333')
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .maxLines(1)
                Text(`${d.online ? '在线' : '离线'} · 心跳 ${this.formatHeartbeat(d.lastHeartbeat)}`)
                  .fontSize(12)
                  .fontColor('#666')
                  .margin({ top: 4 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              .onClick(() => {
                CollaborativeDeviceStore.setSelectedDevice(d.id, d.name);
                this.selectedId = d.id;
                this.myPositionShared = isMyPositionShared(d.id);
                this.peerPositionText = '';
              })
              if (this.selectedId === d.id) {
                Text('当前协同')
                  .fontSize(12)
                  .fontColor('#fff')
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .backgroundColor('#1976d2')
                  .borderRadius(4)
              }
            }
            .width('100%')
            .padding(12)
            .backgroundColor(this.selectedId === d.id ? '#e3f2fd' : '#fff')
            .borderRadius(8)
          }
          .swipeAction({
            end: this.deleteButtonBuilder(d),
            edgeEffect: SwipeEdgeEffect.Spring
          })
        }, (d: CollaborativeDevice) => d.id)
      }
      .layoutWeight(1)
      .width('100%')
      .padding(12)
      .divider({ strokeWidth: 0 })
      .scrollBar(BarState.Off)
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#f0f0f0')
  }
}

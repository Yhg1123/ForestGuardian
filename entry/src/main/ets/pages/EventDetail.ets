// 事件详情页：展示详情 + 状态切换按钮 + 投屏/流转到指挥屏（仅指挥中心可见）
import router from '@ohos.router';
import type { FireEvent, EventStatus } from '../model/FireEvent';
import { EVENT_LEVEL_LABELS, EVENT_STATUS_OPTIONS } from '../model/FireEvent';
import { FireEventStore } from '../data/FireEventStore';
import { getApiBaseUrl } from '../data/ApiConfig';

const ROLE_COMMAND = 'COMMAND';

@Entry
@Component
struct DetailPage {
  @State eventId: string = '';
  @State event: FireEvent | null = null;
  @StorageLink('currentRole') currentRole: string = '';
  @StorageLink('eventListVersion') @Watch('onEventListVersionChange') eventListVersion: number = 0;
  private demoTransferTimerId: number = -1;

  aboutToAppear() {
    const params = router.getParams() as Record<string, Object>;
    if (params && typeof params['eventId'] === 'string') {
      this.eventId = params['eventId'] as string;
      this.event = FireEventStore.getById(this.eventId) ?? null;
    }
    const role = AppStorage.Get('currentRole') as string | undefined;
    if (AppStorage.Get('demoMode') && this.eventId && role === ROLE_COMMAND) {
      this.demoTransferTimerId = setTimeout(() => {
        router.pushUrl({ url: 'pages/CommandCenter', params: { eventId: this.eventId } });
      }, 4000);
    }
  }

  /** 列表/Store 更新时同步详情展示，保证内外状态一致 */
  onEventListVersionChange() {
    if (this.eventId) {
      this.event = FireEventStore.getById(this.eventId) ?? null;
    }
  }

  aboutToDisappear() {
    if (this.demoTransferTimerId >= 0) {
      clearTimeout(this.demoTransferTimerId);
      this.demoTransferTimerId = -1;
    }
  }

  private formatTime(ts: number): string {
    const d = new Date(ts);
    const y = d.getFullYear();
    const m = (d.getMonth() + 1).toString().padStart(2, '0');
    const day = d.getDate().toString().padStart(2, '0');
    const h = d.getHours().toString().padStart(2, '0');
    const min = d.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${day} ${h}:${min}`;
  }

  private setStatus(status: EventStatus) {
    if (!this.eventId) return;
    FireEventStore.updateStatus(this.eventId, status);
    this.event = FireEventStore.getById(this.eventId) ?? null;
  }

  /** 详情页图片完整 URL（仅当 imagePath 为 uploads/ 开头且已配置 BASE_URL 时有效） */
  private detailImageUrl(): string {
    if (!this.event || !this.event.imagePath || !this.event.imagePath.startsWith('uploads/')) return '';
    const base = getApiBaseUrl();
    if (!base) return '';
    return base.replace(/\/$/, '') + '/' + this.event.imagePath;
  }

  /** 是否使用服务器图片（uploads/ 且 BASE_URL 已配置） */
  private useNetworkImage(): boolean {
    return this.event !== null && (this.event.imagePath?.startsWith('uploads/') ?? false) && this.detailImageUrl().length > 0;
  }

  /** 内置资源名对应的 Resource（forest_tower / forest_scene / forest_panorama 各不同） */
  private detailImageResource(): Resource {
    const name = this.event?.imagePath ?? '';
    if (name === 'forest_tower') return $r('app.media.forest_tower');
    if (name === 'forest_panorama') return $r('app.media.forest_panorama');
    return $r('app.media.forest_scene');
  }

  /** 投屏/流转到指挥屏：本机打开指挥中心并传入 eventId（跨设备需在 Ability 层用 startAbility 实现） */
  private transferToCommandCenter() {
    if (!this.eventId) return;
    router.pushUrl({ url: 'pages/CommandCenter', params: { eventId: this.eventId } });
  }

  build() {
    Column() {
      Row() {
        Button('返回')
          .fontSize(15)
          .fontColor('#1976d2')
          .backgroundColor('transparent')
          .height(40)
          .onClick(() => router.back())
        Text('事件详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1a1a1a')
          .margin({ left: 12 })
      }
      .width('100%')
      .padding({ left: 12, right: 16, top: 12, bottom: 12 })
      .backgroundColor('#FFFFFF')
      .shadow({ radius: 2, color: '#0d000000', offsetX: 0, offsetY: 1 })

      if (this.event === null) {
        Text('未找到该事件')
          .fontSize(15)
          .fontColor('#666666')
          .margin(24)
      } else {
        Scroll() {
          Column() {
            // 状态标签
            Row() {
              Text(this.event.status)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .backgroundColor(this.statusBg(this.event.status))
                .borderRadius(20)
            }
            .width('100%')
            .margin({ bottom: 16 })

            // 详情卡片
            Column() {
              this.detailRow('描述', this.event.desc)
              this.detailRow('等级', EVENT_LEVEL_LABELS[this.event.level])
              this.detailRow('来源', this.event.source)
              this.detailRow('时间', this.formatTime(this.event.time))
              this.detailRow('经纬度', `${this.event.lat.toFixed(4)}, ${this.event.lng.toFixed(4)}`)
            }
            .width('100%')
            .padding(16)
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .shadow({ radius: 6, color: '#1a000000', offsetX: 0, offsetY: 2 })
            .alignItems(HorizontalAlign.Start)

            // 实景监测图卡片：优先用服务器图（uploads/），否则用 event.imagePath 对应的内置图（forest_tower/scene/panorama 各不同）
            Column() {
              if (this.useNetworkImage()) {
                Image(this.detailImageUrl())
                  .objectFit(ImageFit.Cover)
                  .width('100%')
                  .height(200)
                  .borderRadius(12)
                  .alt($r('app.media.forest_scene'))
              } else {
                Image(this.detailImageResource())
                  .objectFit(ImageFit.Cover)
                  .width('100%')
                  .height(200)
                  .borderRadius(12)
              }
              Text('实景监测画面')
                .fontSize(12)
                .fontColor('#9E9E9E')
                .margin({ top: 10 })
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#FFFFFF')
            .borderRadius(12)
            .shadow({ radius: 6, color: '#1a000000', offsetX: 0, offsetY: 2 })
            .margin({ top: 12 })

            // 状态切换
            Text('状态切换')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor('#333333')
              .alignSelf(ItemAlign.Start)
              .margin({ top: 24, bottom: 10 })

            Row() {
              ForEach(EVENT_STATUS_OPTIONS, (s: EventStatus) => {
                Button(s)
                  .fontSize(14)
                  .height(40)
                  .layoutWeight(1)
                  .backgroundColor(this.event!.status === s ? '#1976d2' : '#F5F5F5')
                  .fontColor(this.event!.status === s ? '#FFFFFF' : '#616161')
                  .borderRadius(8)
                  .margin({ left: 4, right: 4 })
                  .onClick(() => this.setStatus(s))
              })
            }
            .width('100%')

            if (this.currentRole === ROLE_COMMAND) {
              Button('投屏/流转到指挥屏')
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor('#FFFFFF')
                .width('100%')
                .height(48)
                .backgroundColor('#1a237e')
                .borderRadius(24)
                .margin({ top: 28 })
                .onClick(() => this.transferToCommandCenter())
            }
          }
          .width('100%')
          .padding(16)
        }
        .layoutWeight(1)
        .width('100%')
        .scrollBar(BarState.Auto)
      }
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#F5F5F5')
  }

  @Builder
  detailRow(label: string, value: string) {
    Row() {
      Text(label + '：')
        .fontSize(14)
        .fontColor('#757575')
        .width(72)
      Text(value)
        .fontSize(14)
        .fontColor('#212121')
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .alignItems(VerticalAlign.Top)
  }

  private statusBg(s: string): string {
    if (s === '待核实') return '#ff9800';
    if (s === '处理中') return '#2196f3';
    return '#4caf50';
  }
}

// 指挥中心大屏页：左事件列表、中当前事件详情、右火势风险卡片（政务应急 + 科技感）
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import type { FireEvent } from '../model/FireEvent';
import { EVENT_LEVEL_LABELS } from '../model/FireEvent';
import { FireEventStore } from '../data/FireEventStore';
import { getApiBaseUrl } from '../data/ApiConfig';
import { httpGetEventRisk } from '../data/HttpFireEventApi';
import type { EventRiskResult } from '../data/HttpFireEventApi';
import { AppColors, AppTheme } from '../theme/Color';

// 跨端流转时由 EntryAbility 写入，本页据此从 FireEventStore 拉取同一 eventId 的详情
const CONTINUATION_EVENT_ID_KEY = 'continuationEventId';
const ROLE_COMMAND = 'COMMAND';

/** 火势风险评分：等级 + 风速(模拟) + 湿度(模拟) -> 0-100 */
function calcRiskScore(level: number, windMock: number, humidityMock: number): number {
  const levelScore = level * 28;
  const windScore = (10 - Math.min(10, windMock)) * 3;
  const humidityScore = (10 - Math.min(10, humidityMock)) * 2;
  return Math.min(100, Math.round(levelScore + windScore + humidityScore));
}

/** 得分构成，用于图表展示 */
interface RiskScoreBreakdown {
  total: number;
  levelScore: number;
  windScore: number;
  humidityScore: number;
}

function riskScoreBreakdown(level: number, windMock: number, humidityMock: number): RiskScoreBreakdown {
  const levelScore = level * 28;
  const windScore = (10 - Math.min(10, windMock)) * 3;
  const humidityScore = (10 - Math.min(10, humidityMock)) * 2;
  const total = Math.min(100, Math.round(levelScore + windScore + humidityScore));
  const result: RiskScoreBreakdown = {
    total: total,
    levelScore: levelScore,
    windScore: windScore,
    humidityScore: humidityScore
  };
  return result;
}

/** 根据分数返回风险等级文案与颜色 */
interface RiskLevelResult {
  text: string;
  color: string;
}

/** 无后端数据时，按事件 id 生成不同风速/湿度，使每个事件图表不同（避免“点谁都一样”） */
function fallbackWindFromEventId(eventId: string): number {
  let h = 0;
  for (let i = 0; i < eventId.length; i++) {
    h = (h + eventId.charCodeAt(i)) % 1000;
  }
  return 3 + (h % 5);
}
function fallbackHumidityFromEventId(eventId: string): number {
  let h = 0;
  for (let i = 0; i < eventId.length; i++) {
    h = (h + eventId.charCodeAt(i) * (i + 1)) % 1000;
  }
  return 4 + (h % 5);
}

function riskLevel(score: number): RiskLevelResult {
  if (score <= 35) {
    const r: RiskLevelResult = { text: '较低', color: AppColors.SuccessGreen };
    return r;
  }
  if (score <= 65) {
    const r: RiskLevelResult = { text: '中等', color: AppColors.WarningOrange };
    return r;
  }
  const r: RiskLevelResult = { text: '较高', color: '#EF4444' };
  return r;
}

@Entry
@Component
struct CommandCenterPage {
  @State eventList: FireEvent[] = FireEventStore.listEvents();
  @StorageLink('eventListVersion') @Watch('onListChange') eventListVersion: number = 0;
  @StorageLink('isTvSegment') isTvSegment: boolean = false;
  @State currentEventId: string = '';
  @State event: FireEvent | null = null;
  /** 当前事件从后端拉取的风险数据（按事件变化，无则用本地计算） */
  @State riskData: EventRiskResult | null = null;
  @State windMock: number = 4;
  @State humidityMock: number = 5;
  @State riskPanelKey: number = 0;

  private tvScale(v: number): number {
    return this.isTvSegment ? Math.round(v * 1.6) : v;
  }

  aboutToAppear() {
    const isTv = (AppStorage.Get('isTvSegment') as boolean) ?? false;
    const role = AppStorage.Get('currentRole') as string | undefined;
    if (!isTv && role !== ROLE_COMMAND) {
      router.replaceUrl({ url: 'pages/EventList' });
      return;
    }
    const fromRouter = router.getParams() as Record<string, Object>;
    const idFromRouter = fromRouter?.['eventId'] as string | undefined;
    const idFromContinuation = AppStorage.Get(CONTINUATION_EVENT_ID_KEY) as string | undefined;
    this.currentEventId = idFromRouter || idFromContinuation || '';
    if (this.currentEventId) {
      AppStorage.SetOrCreate(CONTINUATION_EVENT_ID_KEY, this.currentEventId);
    }
    this.eventList = FireEventStore.listEvents();
    this.event = this.currentEventId ? (FireEventStore.getById(this.currentEventId) ?? null) : null;
    this.riskData = null;
    if (this.currentEventId.length > 0) {
      this.loadRiskForCurrentEvent();
    }
  }

  /** 按当前选中事件从后端拉取风险，使每个事件显示各自的风险分 */
  private loadRiskForCurrentEvent() {
    const id = this.currentEventId;
    if (!id) return;
    httpGetEventRisk(id).then((r: EventRiskResult | null) => {
      if (r !== null && r.eventId === id) {
        this.riskData = {
          eventId: r.eventId,
          riskScore: r.riskScore,
          levelScore: r.levelScore,
          windScore: r.windScore,
          humidityScore: r.humidityScore,
          windValue: r.windValue,
          humidityValue: r.humidityValue
        };
      }
    });
  }

  onListChange() {
    this.eventList = FireEventStore.listEvents();
    this.event = this.currentEventId ? (FireEventStore.getById(this.currentEventId) ?? null) : null;
  }

  private setCurrentEvent(id: string) {
    this.currentEventId = id;
    this.riskPanelKey++;
    AppStorage.SetOrCreate(CONTINUATION_EVENT_ID_KEY, id);
    this.event = FireEventStore.getById(id) ?? null;
    this.riskData = null;
    if (id.length > 0) {
      this.loadRiskForCurrentEvent();
    }
  }

  @Builder
  deleteEventButtonBuilder(item: FireEvent) {
    Row() {
      Text('删除')
        .fontSize(this.tvScale(14))
        .fontColor('#fff')
        .padding(this.tvScale(16))
        .backgroundColor('#f44336')
        .onClick(() => {
          const deletedId = item.id;
          const wasSelected = this.currentEventId === deletedId;
          const ok = FireEventStore.deleteEvent(deletedId);
          if (ok) {
            if (wasSelected) {
              this.currentEventId = '';
              this.event = null;
              this.riskData = null;
            }
            this.eventList = FireEventStore.listEvents();
            promptAction.showToast({ message: '已删除' });
          } else {
            promptAction.showToast({ message: '删除失败' });
          }
        })
    }
    .height('100%')
  }

  /** 当前事件详情图片 URL（与 EventDetail 一致：uploads/ 且已配置 BASE_URL） */
  private detailImageUrl(): string {
    if (!this.event || !this.event.imagePath || !this.event.imagePath.startsWith('uploads/')) return '';
    const base = getApiBaseUrl();
    if (!base) return '';
    return base.replace(/\/$/, '') + '/' + this.event.imagePath;
  }

  private useNetworkImage(): boolean {
    return this.event !== null && (this.event.imagePath?.startsWith('uploads/') ?? false) && this.detailImageUrl().length > 0;
  }

  /** 内置资源（forest_tower / forest_scene / forest_panorama） */
  private detailImageResource(): Resource {
    const name = this.event?.imagePath ?? '';
    if (name === 'forest_tower') return $r('app.media.forest_tower');
    if (name === 'forest_panorama') return $r('app.media.forest_panorama');
    return $r('app.media.forest_scene');
  }

  private formatTime(ts: number): string {
    const d = new Date(ts);
    const m = (d.getMonth() + 1).toString().padStart(2, '0');
    const day = d.getDate().toString().padStart(2, '0');
    const h = d.getHours().toString().padStart(2, '0');
    const min = d.getMinutes().toString().padStart(2, '0');
    return `${m}-${day} ${h}:${min}`;
  }

  build() {
    Column() {
      // 顶部导航栏：深蓝背景 + 返回 + 标题 + 管理用户
      Row() {
        Button('返回')
          .fontSize(this.tvScale(15))
          .fontColor('#FFFFFF')
          .backgroundColor(AppColors.PrimaryBlue)
          .borderRadius(AppTheme.ButtonRadius)
          .height(this.tvScale(36))
          .padding({ left: this.tvScale(16), right: this.tvScale(16) })
          .onClick(() => router.back())
        Text(this.isTvSegment ? '指挥中心（TV 段）' : '指挥中心')
          .fontSize(this.tvScale(20))
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ left: this.tvScale(16) })
        Blank()
        Button('管理用户')
          .fontSize(this.tvScale(14))
          .fontColor('#FFFFFF')
          .backgroundColor(AppColors.AccentOrange)
          .borderRadius(AppTheme.ButtonRadius)
          .height(this.tvScale(36))
          .padding({ left: this.tvScale(12), right: this.tvScale(12) })
          .onClick(() => router.pushUrl({ url: 'pages/ManageUsers' }))
      }
      .width('100%')
      .height(this.tvScale(56))
      .padding({ left: this.tvScale(16), right: this.tvScale(16) })
      .backgroundColor(AppColors.DeepBlue)

      // 主内容区：浅灰底 + 三栏卡片
      Column() {
        Row() {
          // 左：事件列表卡片
          Column() {
            Text('事件列表')
              .fontSize(this.tvScale(AppTheme.Heading2))
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: this.tvScale(12) })
            List({ space: this.tvScale(8) }) {
              ForEach(this.eventList, (item: FireEvent) => {
                ListItem() {
                  Row() {
                    Column() {
                      Text(item.desc || '无描述')
                        .fontSize(this.tvScale(AppTheme.Body))
                        .fontColor(this.currentEventId === item.id ? '#FFFFFF' : AppColors.TextPrimary)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      if (item.createdBy && item.createdBy.length > 0) {
                        Text('上传：' + item.createdBy)
                          .fontSize(this.tvScale(11))
                          .fontColor(this.currentEventId === item.id ? '#E0E0E0' : AppColors.TextMuted)
                          .margin({ top: 2 })
                      }
                    }
                    .alignItems(HorizontalAlign.Start)
                    .width('100%')
                  }
                  .width('100%')
                  .height(this.tvScale(44))
                  .padding({ left: this.tvScale(12), right: this.tvScale(12) })
                  .backgroundColor(this.currentEventId === item.id ? AppColors.PrimaryBlue : AppColors.Divider)
                  .borderRadius(this.tvScale(12))
                  .onClick(() => this.setCurrentEvent(item.id))
                }
                .swipeAction({ end: this.deleteEventButtonBuilder(item), edgeEffect: SwipeEdgeEffect.Spring })
              }, (item: FireEvent) => item.id)
            }
            .layoutWeight(1)
            .width('100%')
            .scrollBar(BarState.Auto)
          }
          .layoutWeight(1)
          .height('100%')
          .padding(this.tvScale(AppTheme.CardPadding))
          .alignItems(HorizontalAlign.Start)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .margin(this.tvScale(8))
          .shadow(AppTheme.CardShadow)

          // 中：当前事件详情卡片
          Column() {
            Text('当前事件详情')
              .fontSize(this.tvScale(AppTheme.Heading2))
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: this.tvScale(12) })
            if (this.event === null) {
              Text(this.currentEventId ? '加载中或事件已不存在' : '请从左侧选择事件')
                .fontSize(this.tvScale(AppTheme.Body))
                .fontColor(AppColors.TextMuted)
                .width('100%')
            } else {
              Scroll() {
                Column() {
                  Column() {
                    this.detailRow('描述', this.event.desc)
                    this.detailRow('等级', EVENT_LEVEL_LABELS[this.event.level])
                    this.detailRow('状态', this.event.status)
                    if (this.event.createdBy && this.event.createdBy.length > 0) {
                      this.detailRow('上传人', this.event.createdBy)
                    }
                    this.detailRow('坐标', `${this.event.lat.toFixed(4)}, ${this.event.lng.toFixed(4)}`)
                    this.detailRow('时间', this.formatTime(this.event.time))
                    this.detailRow('来源', this.event.source)
                  }
                  .width('100%')
                  .alignItems(HorizontalAlign.Start)
                  Column() {
                    if (this.useNetworkImage()) {
                      Image(this.detailImageUrl())
                        .objectFit(ImageFit.Cover)
                        .width('100%')
                        .height(this.tvScale(200))
                        .borderRadius(this.tvScale(8))
                    } else {
                      Image(this.detailImageResource())
                        .objectFit(ImageFit.Cover)
                        .width('100%')
                        .height(this.tvScale(200))
                        .borderRadius(this.tvScale(8))
                    }
                  }
                  .width('100%')
                  .margin({ top: this.tvScale(12) })
                  .alignItems(HorizontalAlign.Center)
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
              }
              .layoutWeight(1)
              .scrollBar(BarState.Auto)
              .width('100%')
              .align(Alignment.Top)
            }
          }
          .layoutWeight(1)
          .height('100%')
          .padding(this.tvScale(AppTheme.CardPadding))
          .alignItems(HorizontalAlign.Start)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .margin(this.tvScale(8))
          .shadow(AppTheme.CardShadow)

          // 右：火势风险卡片
          Column() {
            Text('火势风险')
              .fontSize(this.tvScale(AppTheme.Heading2))
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: this.tvScale(12) })
            if (this.event === null) {
              Text('-')
                .fontSize(this.tvScale(AppTheme.Body))
                .fontColor(AppColors.TextMuted)
            } else {
              Scroll() {
                Column() {
                  this.buildRiskPanelContent()
                }
                .width('100%')
                .alignItems(HorizontalAlign.Start)
                .key(`${this.currentEventId}_${this.riskPanelKey}`)
              }
              .layoutWeight(1)
              .scrollBar(BarState.Auto)
              .width('100%')
              .align(Alignment.Top)
            }
          }
          .layoutWeight(1)
          .height('100%')
          .padding(this.tvScale(AppTheme.CardPadding))
          .alignItems(HorizontalAlign.Start)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .margin(this.tvScale(8))
          .shadow(AppTheme.CardShadow)
        }
        .layoutWeight(1)
        .width('100%')
        .padding(this.tvScale(8))

        // 底部态势概览：填充空白并增强科技感
        Row() {
          Column() {
            Text(`${this.eventList.length}`)
              .fontSize(this.tvScale(20))
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.PrimaryBlue)
            Text('事件总数')
              .fontSize(this.tvScale(12))
              .fontColor(AppColors.TextMuted)
              .margin({ top: this.tvScale(4) })
          }
          .layoutWeight(1)
          .padding(this.tvScale(12))
          .backgroundColor(AppColors.CardBg)
          .borderRadius(this.tvScale(12))
          .margin(this.tvScale(4))
          .shadow(AppTheme.CardShadow)

          Column() {
            Text(`${this.eventList.filter(e => e.status === '处理中').length}`)
              .fontSize(this.tvScale(20))
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.WarningOrange)
            Text('处理中')
              .fontSize(this.tvScale(12))
              .fontColor(AppColors.TextMuted)
              .margin({ top: this.tvScale(4) })
          }
          .layoutWeight(1)
          .padding(this.tvScale(12))
          .backgroundColor(AppColors.CardBg)
          .borderRadius(this.tvScale(12))
          .margin(this.tvScale(4))
          .shadow(AppTheme.CardShadow)

          Column() {
            Text(`${this.eventList.filter(e => e.status === '已解除').length}`)
              .fontSize(this.tvScale(20))
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.SuccessGreen)
            Text('已解除')
              .fontSize(this.tvScale(12))
              .fontColor(AppColors.TextMuted)
              .margin({ top: this.tvScale(4) })
          }
          .layoutWeight(1)
          .padding(this.tvScale(12))
          .backgroundColor(AppColors.CardBg)
          .borderRadius(this.tvScale(12))
          .margin(this.tvScale(4))
          .shadow(AppTheme.CardShadow)
        }
        .width('100%')
        .height(this.tvScale(88))
        .padding({ left: this.tvScale(12), right: this.tvScale(12), bottom: this.tvScale(12) })
      }
      .layoutWeight(1)
      .width('100%')
      .backgroundColor(AppColors.LightGrayBg)
    }
    .height('100%')
    .width('100%')
  }

  @Builder
  detailRow(label: string, value: string) {
    Row() {
      Text(label + '：')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .width(this.tvScale(56))
      Text(value)
        .fontSize(this.tvScale(AppTheme.Body))
        .fontColor(AppColors.TextPrimary)
        .layoutWeight(1)
    }
    .width('100%')
    .margin({ bottom: this.tvScale(8) })
  }

  /** 风险区域：不传参，直接读 this.event / this.currentEventId / this.riskData，切换事件必刷新 */
  @Builder
  buildRiskPanelContent() {
    Column() {
      Text('风险评分')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .width('100%')
      Text(`${this.riskData !== null ? this.riskData.riskScore : calcRiskScore(this.event!.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))}`)
        .fontSize(this.tvScale(28))
        .fontWeight(FontWeight.Bold)
        .fontColor(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(this.event!.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).color)
        .margin({ top: this.tvScale(4) })
      Text(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(this.event!.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).text)
        .fontSize(this.tvScale(14))
        .fontColor(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(this.event!.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).color)
        .margin({ top: this.tvScale(4) })
      Text(`等级${this.event!.level} · 风速(模拟)${this.riskData !== null ? this.riskData.windValue : fallbackWindFromEventId(this.currentEventId)} · 湿度(模拟)${this.riskData !== null ? this.riskData.humidityValue : fallbackHumidityFromEventId(this.currentEventId)}`)
        .fontSize(this.tvScale(11))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(12) })
    }
    .width('100%')
    .padding(this.tvScale(16))
    .backgroundColor(AppColors.LightGrayBg)
    .borderRadius(AppTheme.CardRadius)

    Column() {
      Text('风险因子')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(16), bottom: this.tvScale(8) })
      Row() {
        Text('等级')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: this.event!.level, total: 3, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.PrimaryBlue)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(6) })
      Row() {
        Text('风速')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: this.riskData !== null ? this.riskData.windValue : fallbackWindFromEventId(this.currentEventId), total: 10, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.WarningOrange)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(6) })
      Row() {
        Text('湿度')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: this.riskData !== null ? this.riskData.humidityValue : fallbackHumidityFromEventId(this.currentEventId), total: 10, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.SuccessGreen)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(12) })
      Text('得分构成')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(8), bottom: this.tvScale(8) })
      Row() {
        Column() {
          Text('等级')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, ((this.riskData !== null ? this.riskData.levelScore : (this.event!.level * 28)) / 100) * 80)))
            .backgroundColor(AppColors.PrimaryBlue)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
        Column() {
          Text('风速')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, ((this.riskData !== null ? this.riskData.windScore : (10 - Math.min(10, fallbackWindFromEventId(this.currentEventId))) * 3) / 100) * 80)))
            .backgroundColor(AppColors.WarningOrange)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
        Column() {
          Text('湿度')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, ((this.riskData !== null ? this.riskData.humidityScore : (10 - Math.min(10, fallbackHumidityFromEventId(this.currentEventId))) * 2) / 100) * 80)))
            .backgroundColor(AppColors.SuccessGreen)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
      }
      .width('100%')
      .margin({ top: this.tvScale(4) })
    }
    .width('100%')
    .margin({ top: this.tvScale(8) })
  }

  @Builder
  buildRiskCard(event: FireEvent) {
    Column() {
      Text('风险评分')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .width('100%')
      Text(`${this.riskData !== null ? this.riskData.riskScore : calcRiskScore(event.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))}`)
        .fontSize(this.tvScale(28))
        .fontWeight(FontWeight.Bold)
        .fontColor(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(event.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).color)
        .margin({ top: this.tvScale(4) })
      Text(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(event.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).text)
        .fontSize(this.tvScale(14))
        .fontColor(riskLevel(this.riskData !== null ? this.riskData.riskScore : calcRiskScore(event.level, fallbackWindFromEventId(this.currentEventId), fallbackHumidityFromEventId(this.currentEventId))).color)
        .margin({ top: this.tvScale(4) })
      Text(`等级${event.level} · 风速(模拟)${this.riskData !== null ? this.riskData.windValue : fallbackWindFromEventId(this.currentEventId)} · 湿度(模拟)${this.riskData !== null ? this.riskData.humidityValue : fallbackHumidityFromEventId(this.currentEventId)}`)
        .fontSize(this.tvScale(11))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(12) })
    }
    .width('100%')
    .padding(this.tvScale(16))
    .backgroundColor(AppColors.LightGrayBg)
    .borderRadius(AppTheme.CardRadius)
  }

  /** 风险因子进度条 + 得分构成柱状示意（levelScore/windScore/humidityScore 由外部计算传入，@Builder 内仅允许 UI 语法） */
  @Builder
  buildRiskCharts(event: FireEvent, breakdown: RiskScoreBreakdown, windValue: number, humidityValue: number) {
    Column() {
      Text('风险因子')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(16), bottom: this.tvScale(8) })
      Row() {
        Text('等级')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: event.level, total: 3, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.PrimaryBlue)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(6) })
      Row() {
        Text('风速')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: windValue, total: 10, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.WarningOrange)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(6) })
      Row() {
        Text('湿度')
          .fontSize(this.tvScale(11))
          .fontColor(AppColors.TextSecondary)
          .width(this.tvScale(52))
        Progress({ value: humidityValue, total: 10, type: ProgressType.Linear })
          .layoutWeight(1)
          .height(this.tvScale(8))
          .color(AppColors.SuccessGreen)
          .backgroundColor('#E0E0E0')
          .borderRadius(4)
      }
      .width('100%')
      .margin({ bottom: this.tvScale(12) })

      Text('得分构成')
        .fontSize(this.tvScale(12))
        .fontColor(AppColors.TextMuted)
        .margin({ top: this.tvScale(8), bottom: this.tvScale(8) })
      Row() {
        Column() {
          Text('等级')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, (breakdown.levelScore / 100) * 80)))
            .backgroundColor(AppColors.PrimaryBlue)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
        Column() {
          Text('风速')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, (breakdown.windScore / 100) * 80)))
            .backgroundColor(AppColors.WarningOrange)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
        Column() {
          Text('湿度')
            .fontSize(this.tvScale(10))
            .fontColor(AppColors.TextMuted)
          Column()
            .width(this.tvScale(24))
            .height(this.tvScale(Math.max(8, (breakdown.humidityScore / 100) * 80)))
            .backgroundColor(AppColors.SuccessGreen)
            .borderRadius({ topLeft: 4, topRight: 4 })
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .height(this.tvScale(100))
        .justifyContent(FlexAlign.End)
      }
      .width('100%')
      .margin({ top: this.tvScale(4) })
    }
    .width('100%')
    .margin({ top: this.tvScale(8) })
  }
}


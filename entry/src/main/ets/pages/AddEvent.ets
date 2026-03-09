// 新增事件页：上传图片（相册/文件夹选择）、等级/来源/描述、设备定位，提交后提示完成
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import fs from '@ohos.file.fs';
import util from '@ohos.util';
import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import type { EventLevel, EventSource, AddEventInput } from '../model/FireEvent';
import { EVENT_LEVEL_LABELS, EVENT_SOURCE_OPTIONS } from '../model/FireEvent';
import { FireEventStore } from '../data/FireEventStore';
import { getApiBaseUrl } from '../data/ApiConfig';
import { httpUploadImage, httpGetUploadList } from '../data/HttpFireEventApi';

/** 选图结果：相册返回 photoUris，文档选择返回 documentUris */
interface PickResult {
  photoUris?: string[];
  documentUris?: string[];
}

@Entry
@Component
struct AddEventPage {
  @State level: EventLevel = 1;
  @State source: EventSource = '巡护';
  @State desc: string = '';
  @State lat: string = '31.23';
  @State lng: string = '121.47';
  /** 已上传到后端的图片路径（提交时带给服务器） */
  @State imagePath: string = '';
  /** 当前选中待预览的本地 URI（仅用于界面展示） */
  @State previewUri: string = '';
  @State locating: boolean = false;
  @State uploading: boolean = false;
  /** 电脑 uploads 文件夹中的图片列表（模拟器从电脑选图） */
  @State pcFileList: string[] = [];
  @State showPcFileList: boolean = false;
  @State loadingPcList: boolean = false;
  /** 是否显示「选择上传方式」弹窗 */
  @State showUploadChoice: boolean = false;

  /** 从相册选择一张图片（真机相册/拍照） */
  private async pickFromAlbum() {
    await this.pickImageAndUpload(() => {
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;
      const photoViewPicker = new picker.PhotoViewPicker();
      return photoViewPicker.select(photoSelectOptions);
    });
  }

  /** 从文件夹选择一张图片（手机/模拟器内的文件管理器）- 保留逻辑供扩展 */
  private async pickFromFolder() {
    const ctx = getContext(this) as common.UIAbilityContext;
    await this.pickImageAndUpload(() => {
      const documentSelectOptions = new picker.DocumentSelectOptions();
      documentSelectOptions.maxSelectNumber = 1;
      documentSelectOptions.fileSuffixFilters = ['.png', '.jpg', '.jpeg', '.webp', '.bmp'];
      const documentViewPicker = new picker.DocumentViewPicker(ctx);
      return documentViewPicker.select(documentSelectOptions).then((uris: string[]): PickResult => {
        const r: PickResult = { documentUris: uris };
        return r;
      });
    });
  }

  /** 从电脑文件夹选择：列出 server/uploads 里的图片，选后直接使用 */
  private async pickFromPcFolder() {
    const base = getApiBaseUrl();
    if (!base || base.length === 0) {
      promptAction.showToast({ message: '请先在 ApiConfig.ets 中配置 BASE_URL（模拟器可用 http://10.0.2.2:3000）' });
      return;
    }
    this.loadingPcList = true;
    this.pcFileList = [];
    const res = await httpGetUploadList();
    this.loadingPcList = false;
    if (res.error) {
      promptAction.showToast({
        message: '无法连接电脑后端。请确认：1) 在电脑上已运行 server（cd server 后 npm start）2) BASE_URL 为 http://10.0.2.2:3000（模拟器）或电脑 IP'
      });
      return;
    }
    this.pcFileList = res.files;
    this.showPcFileList = true;
  }

  /** 刷新电脑文件夹列表（弹窗内点击刷新） */
  private async refreshPcFileList() {
    const base = getApiBaseUrl();
    if (!base) return;
    this.loadingPcList = true;
    const res = await httpGetUploadList();
    this.loadingPcList = false;
    if (!res.error) {
      this.pcFileList = res.files;
      if (res.files.length > 0) {
        promptAction.showToast({ message: `已加载 ${res.files.length} 张图片` });
      }
    } else {
      promptAction.showToast({ message: '连接失败，请确认 server 已启动' });
    }
  }

  private selectPcFile(filename: string) {
    this.imagePath = `uploads/${filename}`;
    const base = getApiBaseUrl();
    this.previewUri = base ? `${base.replace(/\/$/, '')}/uploads/${filename}` : '';
    this.showPcFileList = false;
    this.pcFileList = [];
    promptAction.showToast({ message: '已选择电脑上的图片' });
  }

  /** 关闭上传方式弹窗并执行拍照上传 */
  private async doCameraUpload() {
    this.showUploadChoice = false;
    await this.pickFromAlbum();
  }

  /** 关闭弹窗并打开系统文件选择器（可浏览文件夹、直接选图上传） */
  private async doBrowseAndPick() {
    this.showUploadChoice = false;
    await this.pickFromFolder();
  }

  /** 关闭上传方式弹窗并打开电脑 server 文件夹列表 */
  private async doPcFolderUpload() {
    this.showUploadChoice = false;
    await this.pickFromPcFolder();
  }

  /** 通用：选图后读为 base64 并上传 */
  private async pickImageAndUpload(selectFn: () => Promise<PickResult>) {
    try {
      const result = await selectFn();
      const uris: string[] = result.photoUris ?? result.documentUris ?? [];
      if (!uris || uris.length === 0) return;
      const uri = uris[0];
      this.previewUri = uri;
      this.uploading = true;
      const base64 = this.readUriToBase64(uri);
      if (!base64) {
        promptAction.showToast({ message: '读取图片失败' });
        this.uploading = false;
        return;
      }
      const uploadRes = await httpUploadImage(base64);
      this.uploading = false;
      if (uploadRes.path) {
        this.imagePath = uploadRes.path;
        promptAction.showToast({ message: '图片上传成功' });
      } else {
        promptAction.showToast({ message: uploadRes.error ?? '上传失败' });
      }
    } catch (e) {
      this.uploading = false;
      const msg = (e && typeof (e as Error).message === 'string') ? (e as Error).message : '选择图片失败';
      promptAction.showToast({ message: msg });
    }
  }

  /** 将 URI 对应文件读成 base64 字符串 */
  private readUriToBase64(uri: string): string {
    try {
      const file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      const stat = fs.statSync(file.fd);
      const size = stat.size;
      const buffer = new ArrayBuffer(size);
      fs.readSync(file.fd, buffer);
      fs.closeSync(file);
      const helper = new util.Base64Helper();
      const uint8 = new Uint8Array(buffer);
      return helper.encodeToStringSync(uint8);
    } catch (_) {
      return '';
    }
  }

  private getLocation() {
    this.locating = true;
    promptAction.showToast({ message: '正在获取定位…' });
    // 真机可接入 @kit.LocationKit 的 getCurrentLocation；模拟器请手动输入
    setTimeout(() => {
      this.locating = false;
      promptAction.showToast({ message: '请手动输入经纬度（真机可配置定位）' });
    }, 800);
  }

  private submit() {
    const latNum = parseFloat(this.lat) || 31.23;
    const lngNum = parseFloat(this.lng) || 121.47;
    const params: AddEventInput = {
      lat: latNum,
      lng: lngNum,
      level: this.level,
      source: this.source,
      desc: this.desc || '无描述'
    };
    if (this.imagePath.length > 0) {
      params.imagePath = this.imagePath;
    }
    FireEventStore.addEvent(params);
    promptAction.showToast({ message: '火情事件新增完成' });
    router.back();
  }

  build() {
    Stack() {
      Column() {
      Row() {
        Button('取消')
          .fontSize(16)
          .onClick(() => router.back())
        Text('新增火情事件')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ left: 12 })
      }
      .width('100%')
      .padding(16)
      .backgroundColor('#f5f5f5')

      Scroll() {
        Column() {
          // 上传图片：一个按钮，点击弹出「拍照上传 / 从电脑文件夹选择」
          Column() {
            Text('上传图片')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor('#333333')
              .alignSelf(ItemAlign.Start)
              .margin({ bottom: 10 })
            Row() {
              if (this.previewUri) {
                Image(this.previewUri)
                  .width(96)
                  .height(96)
                  .borderRadius(12)
                  .objectFit(ImageFit.Cover)
                  .alt($r('app.media.forest_scene'))
                  .margin({ right: 14 })
                Column() {
                  Text(this.uploading ? '上传中…' : '已选图')
                    .fontSize(13)
                    .fontColor('#666666')
                  Blank()
                }
                .alignItems(HorizontalAlign.Start)
              }
              Button(this.uploading ? '上传中…' : '上传图片')
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .backgroundColor('#1976d2')
                .fontColor('#FFFFFF')
                .height(44)
                .padding({ left: 24, right: 24 })
                .borderRadius(22)
                .enabled(!this.uploading)
                .onClick(() => { this.showUploadChoice = true; })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          .width('100%')
          .padding({ top: 16, bottom: 16, left: 16, right: 16 })
          .backgroundColor('#FFFFFF')
          .borderRadius(12)
          .margin({ left: 12, right: 12, top: 12, bottom: 8 })
          .shadow({ radius: 8, color: '#1a000000', offsetX: 0, offsetY: 2 })

          Text('等级')
            .fontSize(14)
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 12 })
          Row() {
            ForEach([1, 2, 3] as EventLevel[], (v: EventLevel) => {
              Button(EVENT_LEVEL_LABELS[v])
                .fontSize(14)
                .backgroundColor(this.level === v ? '#1976d2' : '#e0e0e0')
                .fontColor(this.level === v ? '#fff' : '#333')
                .margin(4)
                .onClick(() => { this.level = v; })
            })
          }
          .margin(8)

          Text('来源')
            .fontSize(14)
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 8 })
          Row() {
            ForEach(EVENT_SOURCE_OPTIONS, (s: EventSource) => {
              Button(s)
                .fontSize(14)
                .backgroundColor(this.source === s ? '#1976d2' : '#e0e0e0')
                .fontColor(this.source === s ? '#fff' : '#333')
                .margin(4)
                .onClick(() => { this.source = s; })
            })
          }
          .margin(8)

          Text('描述')
            .fontSize(14)
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 8 })
          TextInput({ placeholder: '请输入事件描述', text: this.desc })
            .width('100%')
            .height(40)
            .onChange((v: string) => { this.desc = v; })
            .margin(8)

          Text('经纬度（设备定位）')
            .fontSize(14)
            .alignSelf(ItemAlign.Start)
            .margin({ left: 16, top: 8 })
          Row() {
            TextInput({ placeholder: '纬度', text: this.lat })
              .layoutWeight(1)
              .height(36)
              .type(InputType.Number)
              .onChange((v: string) => { this.lat = v; })
            TextInput({ placeholder: '经度', text: this.lng })
              .layoutWeight(1)
              .height(36)
              .type(InputType.Number)
              .onChange((v: string) => { this.lng = v; })
            Button(this.locating ? '定位中…' : '获取定位')
              .fontSize(12)
              .onClick(() => this.getLocation())
              .enabled(!this.locating)
          }
          .width('100%')
          .margin(8)

          Button('提交')
            .fontSize(16)
            .width('100%')
            .height(44)
            .backgroundColor('#1976d2')
            .margin({ top: 24 })
            .onClick(() => this.submit())
        }
        .width('100%')
        .padding(16)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)
    }
    .height('100%')
    .width('100%')
    .backgroundColor('#fff')

      // 弹窗：选择上传方式（拍照 / 电脑文件夹）
      if (this.showUploadChoice) {
        Column() {
          Blank()
            .onClick(() => { this.showUploadChoice = false; })
          Column() {
            Text('选择上传方式')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1a1a1a')
              .margin({ bottom: 20 })
            Button('拍照上传')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .height(48)
              .backgroundColor('#1976d2')
              .fontColor('#FFFFFF')
              .borderRadius(24)
              .onClick(() => this.doCameraUpload())
            Button('浏览并选择图片')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .height(48)
              .backgroundColor('#5a9bd5')
              .fontColor('#FFFFFF')
              .borderRadius(24)
              .margin({ top: 12 })
              .onClick(() => this.doBrowseAndPick())
            Text('弹出文件选择器，可浏览文件夹后直接选图上传')
              .fontSize(11)
              .fontColor('#888888')
              .width('100%')
              .margin({ top: 4, left: 4 })
            Button('从 server 文件夹选择')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .width('100%')
              .height(48)
              .backgroundColor('#388e3c')
              .fontColor('#FFFFFF')
              .borderRadius(24)
              .margin({ top: 12 })
              .onClick(() => this.doPcFolderUpload())
            Button('取消')
              .fontSize(15)
              .width('100%')
              .height(44)
              .backgroundColor('transparent')
              .fontColor('#666666')
              .margin({ top: 16 })
              .onClick(() => { this.showUploadChoice = false; })
          }
          .width('85%')
          .padding(24)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .shadow({ radius: 16, color: '#33000000', offsetX: 0, offsetY: 4 })
          Blank()
            .onClick(() => { this.showUploadChoice = false; })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
      }

      if (this.showPcFileList) {
        Column() {
          Blank()
            .onClick(() => { this.showPcFileList = false; this.pcFileList = []; })
          Column() {
            Text('选择电脑中的图片')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1a1a1a')
              .margin({ bottom: 8 })
            Text('路径：server/uploads')
              .fontSize(12)
              .fontColor('#888888')
              .margin({ bottom: 12 })
            if (this.pcFileList.length === 0) {
              Text('请将图片放入电脑上的 server/uploads 文件夹后点击下方「刷新」')
                .fontSize(13)
                .fontColor('#666666')
                .textAlign(TextAlign.Center)
                .width('100%')
                .margin({ bottom: 12 })
            }
            Scroll() {
              Column() {
                ForEach(this.pcFileList, (name: string) => {
                  Button(name)
                    .fontSize(14)
                    .fontColor('#333333')
                    .width('100%')
                    .height(44)
                    .backgroundColor('#f5f5f5')
                    .borderRadius(8)
                    .margin({ bottom: 8 })
                    .onClick(() => this.selectPcFile(name))
                }, (name: string) => name)
              }
              .width('100%')
            }
            .layoutWeight(1)
            .width('100%')
            .height(200)
            .scrollBar(BarState.Auto)
            .margin({ bottom: 12 })
            Button(this.loadingPcList ? '加载中…' : '刷新')
              .fontSize(15)
              .width('100%')
              .height(40)
              .backgroundColor('#1976d2')
              .fontColor('#FFFFFF')
              .borderRadius(8)
              .enabled(!this.loadingPcList)
              .onClick(() => this.refreshPcFileList())
            Button('取消')
              .fontSize(15)
              .width('100%')
              .height(44)
              .backgroundColor('transparent')
              .fontColor('#666666')
              .margin({ top: 8 })
              .onClick(() => { this.showPcFileList = false; this.pcFileList = []; })
          }
          .width('88%')
          .padding(24)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .height('70%')
          .shadow({ radius: 16, color: '#33000000', offsetX: 0, offsetY: 4 })
          Blank()
            .onClick(() => { this.showPcFileList = false; this.pcFileList = []; })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#66000000')
      }
    }
    .width('100%')
    .height('100%')
  }
}

// 指挥大屏页 - 与指挥中心同一界面，直接跳转到 CommandCenter
import router from '@ohos.router';

@Entry
@Component
struct CommandDashboard {
  aboutToAppear() {
    router.replaceUrl({ url: 'pages/CommandCenter' });
  }

  build() {
    Column() {
      Text('加载中…')
        .fontSize(16)
        .fontColor('#fff')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1a237e')
    .justifyContent(FlexAlign.Center)
  }
}

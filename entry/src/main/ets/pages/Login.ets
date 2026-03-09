// 登录页：角色选择式进入，指挥中心（COMMAND）需管理员授权码
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { AppColors, AppTheme } from '../theme/Color';

const ROLE_KEY = 'currentRole';
// 指挥中心授权标记：授权成功后置为 true，退出登录时可一并清除
const IS_COMMAND_AUTH_KEY = 'isCommandAuthorized';
// 管理员授权码（指挥中心进入用）
const ADMIN_CODE = '1234';

@Entry
@Component
struct LoginPage {
  @State selected: string = '';
  @State showAdminDialog: boolean = false;
  @State adminInput: string = '';

  private enterWithRole(role: string) {
    AppStorage.SetOrCreate(ROLE_KEY, role);
    if (role === 'COMMAND') {
      AppStorage.SetOrCreate(IS_COMMAND_AUTH_KEY, true);
    }
    router.replaceUrl({ url: 'pages/EventList' });
  }

  private openAdminDialogIfNeeded() {
    if (this.selected !== 'COMMAND') {
      return;
    }
    const authorized = (AppStorage.Get(IS_COMMAND_AUTH_KEY) as boolean) ?? false;
    if (authorized) {
      this.enterWithRole('COMMAND');
      return;
    }
    this.adminInput = '';
    this.showAdminDialog = true;
  }

  private confirm() {
    if (!this.selected) {
      return;
    }
    if (this.selected === 'COMMAND') {
      this.openAdminDialogIfNeeded();
    } else {
      this.enterWithRole(this.selected);
    }
  }

  private onAdminConfirm() {
    if (this.adminInput === ADMIN_CODE) {
      this.showAdminDialog = false;
      this.enterWithRole('COMMAND');
    } else {
      this.showAdminDialog = false;
      promptAction.showToast({ message: '授权失败' });
    }
  }

  private onAdminCancel() {
    this.showAdminDialog = false;
  }

  build() {
    Stack() {
      // 背景层
      Column() {}.width('100%').height('100%').backgroundColor(AppColors.LightGrayBg);

      // 主内容：上方品牌区 + 中部角色卡片 + 底部操作区
      Column() {
        // 顶部预留空间，让整体略偏中间
        Blank().layoutWeight(1)

        // 品牌 / 标题区（放大）
        Column() {
          Text('F-Guardian')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.PrimaryBlue)
          Text('林火多设备协同应急系统')
            .fontSize(14)
            .fontColor(AppColors.TextSecondary)
            .margin({ top: 2 })
        }
        .width('100%')
        .padding({ top: 16, left: 24, right: 24, bottom: 12 })

        // 实景氛围图
        Column() {
          Image($r('app.media.forest_tower'))
            .width('85%')
            .height(120)
            .borderRadius(20)
            .objectFit(ImageFit.Cover)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 12 })

        // 身份选择卡片
        Column() {
          Text('请选择身份进入')
            .fontSize(AppTheme.Heading2)
            .fontColor(AppColors.TextPrimary)
            .margin({ bottom: 4 })
          Text('不同角色将看到不同的林火态势与指挥视图')
            .fontSize(12)
            .fontColor(AppColors.TextSecondary)
            .margin({ bottom: 16 })

          // 巡护人员
          Button('巡护人员')
            .width('85%')
            .height(48)
            .margin({ top: 8, bottom: 8 })
            .backgroundColor(this.selected === 'PATROL' ? AppColors.PrimaryBlue : AppColors.Divider)
            .fontColor(this.selected === 'PATROL' ? '#FFFFFF' : AppColors.TextPrimary)
            .borderRadius(24)
            .onClick(() => {
              this.selected = 'PATROL';
            })

          // 处置人员
          Button('处置人员')
            .width('85%')
            .height(48)
            .margin({ top: 8, bottom: 8 })
            .backgroundColor(this.selected === 'DISPATCH' ? AppColors.PrimaryBlue : AppColors.Divider)
            .fontColor(this.selected === 'DISPATCH' ? '#FFFFFF' : AppColors.TextPrimary)
            .borderRadius(24)
            .onClick(() => {
              this.selected = 'DISPATCH';
            })

          // 指挥中心：中间文字 + 右侧“需授权”徽标
          Button() {
            Row() {
              Blank().width(24)
              Text('指挥中心')
                .fontSize(AppTheme.Body)
                .fontColor(this.selected === 'COMMAND' ? '#FFFFFF' : AppColors.TextPrimary)
                .layoutWeight(1)
                .textAlign(TextAlign.Center)
              Text('需授权')
                .fontSize(12)
                .fontColor('#FFE4D6')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .backgroundColor('#F9731644')
                .borderRadius(999)
            }
            .width('100%')
            .justifyContent(FlexAlign.Center)
          }
          .width('85%')
          .height(48)
          .margin({ top: 8, bottom: 8 })
          .backgroundColor(this.selected === 'COMMAND' ? AppColors.AccentOrange : AppColors.Divider)
          .borderRadius(24)
          .onClick(() => {
            this.selected = 'COMMAND';
            this.openAdminDialogIfNeeded();
          })

          // 观察员
          Button('观察员')
            .width('85%')
            .height(48)
            .margin({ top: 8, bottom: 8 })
            .backgroundColor(this.selected === 'VIEWER' ? AppColors.PrimaryBlue : AppColors.Divider)
            .fontColor(this.selected === 'VIEWER' ? '#FFFFFF' : AppColors.TextPrimary)
            .borderRadius(24)
            .onClick(() => {
              this.selected = 'VIEWER';
            })
        }
        .width('88%')
        .padding(AppTheme.CardPadding)
        .backgroundColor(AppColors.CardBg)
        .borderRadius(AppTheme.CardRadius)
        .shadow(AppTheme.CardShadow)
        .alignSelf(ItemAlign.Center)

        // 中下部空间
        Blank().layoutWeight(1)

        // 底部按钮 + 提示
        Column() {
          Button(this.selected ? '进入系统' : '请选择身份进入')
            .width('85%')
            .height(48)
            .fontSize(AppTheme.Body)
            .backgroundColor(this.selected ? AppColors.PrimaryBlue : '#9CA3AF')
            .fontColor('#FFFFFF')
            .borderRadius(24)
            .onClick(() => this.confirm())
          Text('本应用方案用于森林防火应急演示')
            .fontSize(11)
            .fontColor(AppColors.TextMuted)
            .margin({ top: 12, bottom: 24 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')

      // 授权码弹窗（保持不变）
      if (this.showAdminDialog) {
        Column() {
          Blank()
          Column() {
            Text('管理员授权')
              .fontSize(AppTheme.Heading2)
              .fontWeight(FontWeight.Bold)
              .margin({ bottom: 8 })
            Text('授权码由管理员授予')
              .fontSize(12)
              .fontColor(AppColors.TextSecondary)
              .margin({ bottom: 12 })
            TextInput({ placeholder: '请输入授权码' })
              .width('100%')
              .height(36)
              .margin({ bottom: 16 })
              .onChange((v: string) => { this.adminInput = v; })

            Row() {
              Button('取消')
                .layoutWeight(1)
                .height(36)
                .backgroundColor(AppColors.Divider)
                .fontColor(AppColors.TextPrimary)
                .borderRadius(AppTheme.ButtonRadius)
                .onClick(() => this.onAdminCancel())
              Button('确认')
                .layoutWeight(1)
                .height(36)
                .margin({ left: 8 })
                .backgroundColor(AppColors.PrimaryBlue)
                .fontColor('#FFFFFF')
                .borderRadius(AppTheme.ButtonRadius)
                .onClick(() => this.onAdminConfirm())
            }
          }
          .width('80%')
          .padding(AppTheme.CardPadding)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .shadow(AppTheme.CardShadow)
          .alignItems(HorizontalAlign.Start)

          Blank()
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
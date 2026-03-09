// 账号密码登录页：账号密码由指挥中心发放，后端校验后进入身份选择页
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { AppColors, AppTheme } from '../theme/Color';
import { httpLogin } from '../data/HttpFireEventApi';

const HAS_ACCOUNT_AUTH_KEY = 'hasAccountAuth';

@Entry
@Component
struct AccountLoginPage {
  @State account: string = '';
  @State password: string = '';
  @State loading: boolean = false;

  private validate(): boolean {
    const a = this.account.trim();
    const p = this.password.trim();
    if (!a || !p) {
      promptAction.showToast({ message: '请输入账号和密码' });
      return false;
    }
    return true;
  }

  private doLogin() {
    if (!this.validate() || this.loading) return;
    this.loading = true;
    httpLogin(this.account.trim(), this.password).then((res) => {
      this.loading = false;
      if (res.ok) {
        AppStorage.SetOrCreate(HAS_ACCOUNT_AUTH_KEY, true);
        AppStorage.SetOrCreate('currentAccount', this.account.trim());
        router.replaceUrl({ url: 'pages/Login' });
      } else {
        promptAction.showToast({ message: res.error ?? '账号或密码错误' });
      }
    });
  }

  build() {
    Column() {
      // 背景
      Column() {}.width('100%').height('100%').backgroundColor(AppColors.LightGrayBg).position({ x: 0, y: 0 })

      Column() {
        Blank().layoutWeight(1)

        // 品牌 / 标题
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

        // 氛围图
        Column() {
          Image($r('app.media.forest_tower'))
            .width('85%')
            .height(120)
            .borderRadius(20)
            .objectFit(ImageFit.Cover)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 16 })

        // 登录卡片：账号、密码、登录按钮
        Column() {
          Text('账号密码登录')
            .fontSize(AppTheme.Heading2)
            .fontColor(AppColors.TextPrimary)
            .margin({ bottom: 4 })
          Text('登录后选择身份进入系统')
            .fontSize(12)
            .fontColor(AppColors.TextSecondary)
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入账号', text: this.account })
            .width('100%')
            .height(44)
            .fontSize(AppTheme.Body)
            .fontColor('#000000')
            .placeholderColor('#666666')
            .backgroundColor(AppColors.LightGrayBg)
            .borderRadius(8)
            .margin({ bottom: 12 })
            .onChange((v: string) => { this.account = v; })

          TextInput({ placeholder: '请输入密码', text: this.password })
            .width('100%')
            .height(44)
            .fontSize(AppTheme.Body)
            .fontColor('#000000')
            .placeholderColor('#666666')
            .backgroundColor(AppColors.LightGrayBg)
            .borderRadius(8)
            .type(InputType.Password)
            .margin({ bottom: 20 })
            .onChange((v: string) => { this.password = v; })

          Button(this.loading ? '登录中...' : '登录')
            .width('100%')
            .height(48)
            .fontSize(AppTheme.Body)
            .backgroundColor(AppColors.PrimaryBlue)
            .fontColor('#FFFFFF')
            .borderRadius(24)
            .enabled(!this.loading)
            .onClick(() => this.doLogin())
        }
        .width('88%')
        .padding(AppTheme.CardPadding)
        .backgroundColor(AppColors.CardBg)
        .borderRadius(AppTheme.CardRadius)
        .shadow(AppTheme.CardShadow)
        .alignSelf(ItemAlign.Center)

        Blank().layoutWeight(1)

        Text('本应用方案用于森林防火应急演示')
          .fontSize(11)
          .fontColor(AppColors.TextMuted)
          .margin({ bottom: 24 })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}

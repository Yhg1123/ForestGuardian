// 指挥中心 - 管理用户：发放账号密码，需填被授权人电话、邮箱
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { AppColors, AppTheme } from '../theme/Color';
import { httpCreateUser, httpGetUserList, httpUpdateUser, type UserItem } from '../data/HttpFireEventApi';

@Entry
@Component
struct ManageUsersPage {
  @State account: string = '';
  @State password: string = '';
  @State name: string = '';
  @State phone: string = '';
  @State email: string = '';
  @State loading: boolean = false;
  @State list: UserItem[] = [];
  @State showEditDialog: boolean = false;
  @State editingItem: UserItem | null = null;
  @State editName: string = '';
  @State editPhone: string = '';
  @State editEmail: string = '';
  @State editPassword: string = '';
  @State editLoading: boolean = false;

  aboutToAppear() {
    this.loadList();
  }

  private loadList() {
    httpGetUserList().then((arr: UserItem[]) => {
      this.list = arr;
    });
  }

  private validate(): boolean {
    const a = this.account.trim();
    const p = this.password.trim();
    if (!a || !p) {
      promptAction.showToast({ message: '请填写账号和密码' });
      return false;
    }
    if (!this.name.trim()) {
      promptAction.showToast({ message: '请填写授权人姓名' });
      return false;
    }
    if (!this.phone.trim() || !this.email.trim()) {
      promptAction.showToast({ message: '请填写被授权人电话和邮箱' });
      return false;
    }
    return true;
  }

  private doSubmit() {
    if (!this.validate() || this.loading) return;
    this.loading = true;
    httpCreateUser(this.account.trim(), this.password, this.name.trim(), this.phone.trim(), this.email.trim()).then((res) => {
      this.loading = false;
      if (res.ok) {
        promptAction.showToast({ message: res.message ?? '发放成功' });
        this.account = '';
        this.password = '';
        this.name = '';
        this.phone = '';
        this.email = '';
        this.loadList();
      } else {
        promptAction.showToast({ message: res.error ?? '发放失败' });
      }
    });
  }

  private openEdit(item: UserItem) {
    this.editingItem = item;
    this.editName = item.name;
    this.editPhone = item.phone;
    this.editEmail = item.email;
    this.editPassword = '';
    this.showEditDialog = true;
  }

  private closeEdit() {
    this.showEditDialog = false;
    this.editingItem = null;
    this.editName = '';
    this.editPhone = '';
    this.editEmail = '';
    this.editPassword = '';
  }

  private doSaveEdit() {
    if (!this.editingItem || this.editLoading) return;
    if (!this.editName.trim() || !this.editPhone.trim() || !this.editEmail.trim()) {
      promptAction.showToast({ message: '请填写授权人姓名、电话与邮箱' });
      return;
    }
    this.editLoading = true;
    httpUpdateUser(this.editingItem.id, this.editName.trim(), this.editPhone.trim(), this.editEmail.trim(), this.editPassword).then((res) => {
      this.editLoading = false;
      if (res.ok) {
        promptAction.showToast({ message: res.message ?? '修改成功' });
        this.closeEdit();
        this.loadList();
      } else {
        promptAction.showToast({ message: res.error ?? '修改失败' });
      }
    });
  }

  build() {
    Stack() {
      Column() {
      Row() {
        Button('返回')
          .fontSize(15)
          .fontColor('#FFFFFF')
          .backgroundColor(AppColors.PrimaryBlue)
          .borderRadius(AppTheme.ButtonRadius)
          .height(36)
          .padding({ left: 16, right: 16 })
          .onClick(() => router.back())
        Text('管理用户')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ left: 16 })
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor(AppColors.DeepBlue)

      Scroll() {
        Column() {
          // 发放表单
          Column() {
            Text('发放账号')
              .fontSize(AppTheme.Heading2)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: 4 })
            Text('填写账号、密码、授权人姓名及被授权人电话与邮箱')
              .fontSize(12)
              .fontColor(AppColors.TextSecondary)
              .margin({ bottom: 16 })

            TextInput({ placeholder: '账号', text: this.account })
              .width('100%')
              .height(44)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 10 })
              .onChange((v: string) => { this.account = v; })

            TextInput({ placeholder: '密码', text: this.password })
              .width('100%')
              .height(44)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .type(InputType.Password)
              .margin({ bottom: 10 })
              .onChange((v: string) => { this.password = v; })

            TextInput({ placeholder: '授权人姓名', text: this.name })
              .width('100%')
              .height(44)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 10 })
              .onChange((v: string) => { this.name = v; })

            TextInput({ placeholder: '被授权人电话', text: this.phone })
              .width('100%')
              .height(44)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 10 })
              .onChange((v: string) => { this.phone = v; })

            TextInput({ placeholder: '被授权人邮箱', text: this.email })
              .width('100%')
              .height(44)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 16 })
              .onChange((v: string) => { this.email = v; })

            Button(this.loading ? '发放中...' : '发放')
              .width('100%')
              .height(48)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.PrimaryBlue)
              .fontColor('#FFFFFF')
              .borderRadius(24)
              .enabled(!this.loading)
              .onClick(() => this.doSubmit())
          }
          .width('90%')
          .padding(AppTheme.CardPadding)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .shadow(AppTheme.CardShadow)
          .alignItems(HorizontalAlign.Start)
          .margin({ top: 16, bottom: 16 })

          // 已发放列表
          Column() {
            Text('已发放账号')
              .fontSize(AppTheme.Heading2)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: 12 })
            if (this.list.length === 0) {
              Text('暂无')
                .fontSize(AppTheme.Body)
                .fontColor(AppColors.TextMuted)
                .width('100%')
            } else {
              ForEach(this.list, (item: UserItem) => {
                Row() {
                  Column() {
                    Text(item.account)
                      .fontSize(AppTheme.Body)
                      .fontColor(AppColors.TextPrimary)
                    Text(`${item.name ? item.name + ' · ' : ''}电话 ${item.phone} · ${item.email}`)
                      .fontSize(12)
                      .fontColor(AppColors.TextMuted)
                      .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  Button('编辑')
                    .fontSize(12)
                    .height(32)
                    .backgroundColor(AppColors.PrimaryBlue)
                    .fontColor('#FFFFFF')
                    .borderRadius(AppTheme.ButtonRadius)
                    .onClick(() => this.openEdit(item))
                }
                .width('100%')
                .padding(12)
                .backgroundColor(AppColors.LightGrayBg)
                .borderRadius(8)
                .margin({ bottom: 8 })
              }, (item: UserItem) => String(item.id))
            }
          }
          .width('90%')
          .padding(AppTheme.CardPadding)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .shadow(AppTheme.CardShadow)
          .alignItems(HorizontalAlign.Start)
          .margin({ bottom: 24 })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Auto)
      .backgroundColor(AppColors.LightGrayBg)
      }
      .width('100%')
      .height('100%')

      // 编辑弹窗
      if (this.showEditDialog && this.editingItem !== null) {
        Column() {
          Blank()
            .onClick(() => this.closeEdit())
          Column() {
            Text('编辑账号')
              .fontSize(AppTheme.Heading2)
              .fontColor(AppColors.TextPrimary)
              .margin({ bottom: 8 })
            Text('账号：' + this.editingItem.account)
              .fontSize(12)
              .fontColor(AppColors.TextMuted)
              .margin({ bottom: 12 })
            TextInput({ placeholder: '授权人姓名', text: this.editName })
              .width('100%')
              .height(40)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 8 })
              .onChange((v: string) => { this.editName = v; })
            TextInput({ placeholder: '被授权人电话', text: this.editPhone })
              .width('100%')
              .height(40)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 8 })
              .onChange((v: string) => { this.editPhone = v; })
            TextInput({ placeholder: '被授权人邮箱', text: this.editEmail })
              .width('100%')
              .height(40)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .margin({ bottom: 8 })
              .onChange((v: string) => { this.editEmail = v; })
            TextInput({ placeholder: '新密码（不填则不改）', text: this.editPassword })
              .width('100%')
              .height(40)
              .fontSize(AppTheme.Body)
              .backgroundColor(AppColors.LightGrayBg)
              .borderRadius(8)
              .type(InputType.Password)
              .margin({ bottom: 16 })
              .onChange((v: string) => { this.editPassword = v; })
            Row() {
              Button('取消')
                .layoutWeight(1)
                .height(40)
                .backgroundColor(AppColors.Divider)
                .fontColor(AppColors.TextPrimary)
                .borderRadius(AppTheme.ButtonRadius)
                .onClick(() => this.closeEdit())
              Button(this.editLoading ? '保存中...' : '保存')
                .layoutWeight(1)
                .height(40)
                .margin({ left: 12 })
                .backgroundColor(AppColors.PrimaryBlue)
                .fontColor('#FFFFFF')
                .borderRadius(AppTheme.ButtonRadius)
                .enabled(!this.editLoading)
                .onClick(() => this.doSaveEdit())
            }
            .width('100%')
          }
          .width('85%')
          .padding(AppTheme.CardPadding)
          .backgroundColor(AppColors.CardBg)
          .borderRadius(AppTheme.CardRadius)
          .shadow(AppTheme.CardShadow)
          Blank()
            .onClick(() => this.closeEdit())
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

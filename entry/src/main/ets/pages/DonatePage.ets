/**
 * AppFactory donation page.
 *
 * The sidebar heart opens this dedicated ArkWeb surface so the Buy Me a Coffee
 * page is rendered in-app rather than being handed to another browser. The
 * support page is independent of the Gecko browser session.
 */
import { router } from '@kit.ArkUI';
import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { uiText } from '../common/I18n';

const DONATE_DOMAIN = 0x3208;
const DONATE_TAG = 'ZenDonate';
const DONATE_URL: string = 'https://buymeacoffee.com/appfactorystudio';
const DONATE_TITLE: string = 'Support AppFactory';
const DONATE_UA: string =
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Safari/537.36';

@Entry
@Component
struct DonatePage {
  @State private progress: number = 0;
  @State private loadError: string = '';
  @State private loading: boolean = true;
  private controller: webview.WebviewController = new webview.WebviewController();

  aboutToAppear(): void {
    try {
      webview.WebviewController.initializeWebEngine();
    } catch (error) {
      hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'ArkWeb init failed: %{public}s', JSON.stringify(error));
    }
    hilog.info(DONATE_DOMAIN, DONATE_TAG, 'opening AppFactory support page');
  }

  onBackPress(): boolean {
    try {
      if (this.controller.accessBackward()) {
        this.controller.backward();
        return true;
      }
    } catch (error) {
      hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'webview back failed: %{public}s', JSON.stringify(error));
    }
    return false;
  }

  private goBack(): void {
    try {
      if (this.controller.accessBackward()) {
        this.controller.backward();
        return;
      }
    } catch (error) {
      hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'webview back failed: %{public}s', JSON.stringify(error));
    }
    router.back();
  }

  private reloadPage(): void {
    this.loadError = '';
    try {
      if (this.loading) {
        this.controller.stop();
        this.loading = false;
        return;
      }
      if (this.progress < 100) {
        this.controller.loadUrl(DONATE_URL);
      } else {
        this.controller.refresh();
      }
    } catch (error) {
      this.loading = false;
      this.loadError = uiText('Could not reload the donation page.', '无法重新加载捐赠页面。');
      hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'reload failed: %{public}s', JSON.stringify(error));
    }
  }

  private retryPage(): void {
    this.loadError = '';
    this.loading = true;
    this.progress = 0;
    try {
      this.controller.loadUrl(DONATE_URL);
    } catch (error) {
      this.loading = false;
      this.loadError = uiText('Could not open the donation page.', '无法打开捐赠页面。');
      hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'loadUrl failed: %{public}s', JSON.stringify(error));
    }
  }

  build() {
    Column() {
      Row({ space: 10 }) {
        Button() {
          Row({ space: 4 }) {
            SymbolGlyph($r('sys.symbol.chevron_left'))
              .fontSize(18)
              .fontColor(['#F2ECE0'])
              .fontWeight(FontWeight.Medium)
            Text(uiText('Back', '返回'))
              .fontSize(13)
              .fontColor('#F2ECE0')
          }
        }
        .accessibilityText(uiText('Back', '返回'))
        .height(36)
        .padding({ left: 7, right: 12 })
        .backgroundColor('#1B2B25')
        .borderRadius(10)
        .onClick(() => {
          this.goBack();
        })

        Image($r('app.media.appfactory_donate'))
          .width(30)
          .height(30)
          .borderRadius(8)
          .objectFit(ImageFit.Contain)

        Column({ space: 1 }) {
          Text(DONATE_TITLE)
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor('#F2ECE0')
          Text('buymeacoffee.com/appfactorystudio')
            .fontSize(11)
            .fontColor('#8FAA9E')
        }
        .alignItems(HorizontalAlign.Start)

        Button() {
          SymbolGlyph($r('sys.symbol.arrow_clockwise'))
            .fontSize(18)
            .fontColor(['#C7D8CF'])
            .fontWeight(FontWeight.Medium)
        }
        .accessibilityText(uiText('Reload donation page', '重新加载捐赠页面'))
        .width(38)
        .height(36)
        .padding(0)
        .backgroundColor('#18251F')
        .borderRadius(10)
        .margin({ left: 10 })
        .onClick(() => {
          this.reloadPage();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 10 })

      if (this.progress > 0 && this.progress < 100) {
        Progress({ value: this.progress, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color('#FF9760')
          .backgroundColor('#00000000')
      }

      if (this.loadError.length > 0) {
        Row({ space: 10 }) {
          Text(this.loadError)
            .fontSize(12)
            .fontColor('#FFD0B2')
            .layoutWeight(1)
            .maxLines(2)
          Button(uiText('Try again', '重试'))
            .fontSize(12)
            .height(30)
            .backgroundColor('#3B2418')
            .fontColor('#FFD0B2')
            .onClick(() => {
              this.retryPage();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor('#33FF9760')
      }

      Stack() {
        Web({ src: DONATE_URL, controller: this.controller })
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .fileAccess(false)
          .mediaPlayGestureAccess(false)
          .onControllerAttached(() => {
            try {
              this.controller.setCustomUserAgent(DONATE_UA);
            } catch (error) {
              hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'setCustomUserAgent failed: %{public}s', JSON.stringify(error));
            }
          })
          .onPageBegin(() => {
            this.loading = true;
            this.loadError = '';
          })
          .onProgressChange((event) => {
            this.progress = event.newProgress;
            this.loading = event.newProgress < 100;
          })
          .onPageEnd(() => {
            this.loading = false;
            this.progress = 100;
          })
          .onErrorReceive((event) => {
            try {
              if (!event.request.isMainFrame()) {
                return;
              }
              this.loading = false;
              this.loadError = uiText('The AppFactory donation page could not be loaded. Check your connection and try again.',
                '无法加载 AppFactory 捐赠页面，请检查网络后重试。');
              hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'load error code=%{public}d info=%{public}s',
                event.error.getErrorCode(), event.error.getErrorInfo());
            } catch (error) {
              hilog.warn(DONATE_DOMAIN, DONATE_TAG, 'error handler failed: %{public}s', JSON.stringify(error));
            }
          })
          .width('100%')
          .height('100%')
          .backgroundColor('#0B1512')

        if (this.loadError.length > 0) {
          Column({ space: 14 }) {
            Text('AppFactory')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#F2ECE0')
            Text(this.loadError)
              .fontSize(14)
              .fontColor('#B6C7BE')
              .textAlign(TextAlign.Center)
              .maxLines(3)
            Button(uiText('Retry', '重试'))
              .height(36)
              .fontSize(13)
              .fontColor('#101714')
              .backgroundColor('#FFAC7B')
              .borderRadius(10)
              .onClick(() => {
                this.retryPage();
              })
          }
          .width('100%')
          .height('100%')
          .padding({ left: 24, right: 24 })
          .backgroundColor('#EE0B1512')
          .justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#0B1512')
  }
}

import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';

const ZEN_PANE_DOMAIN = 0x3205;
const ZEN_PANE_TAG = 'ZenPane';

/**
 * Small right-hand preview used by Zen Split View and Glance. It is deliberately
 * an ArkWeb pane so the main Gecko surface stays live and interactive on the
 * left; it is not a second Gecko tab.
 */
@Component
export struct ZenPreviewPane {
  @Prop @Watch('onPaneUrlChanged') url: string = '';
  @Prop mode: string = 'split';
  @Prop title: string = '';
  onClose: () => void = () => {
  };
  onOpenInTab: (url: string) => void = () => {
  };

  @State private pageTitle: string = '';
  private controller: webview.WebviewController = new webview.WebviewController();
  private lastLoadedUrl: string = '';

  aboutToAppear(): void {
    try {
      webview.WebviewController.initializeWebEngine();
    } catch (error) {
      hilog.warn(ZEN_PANE_DOMAIN, ZEN_PANE_TAG, 'initializeWebEngine failed');
    }
    this.lastLoadedUrl = this.url;
  }

  private onPaneUrlChanged(): void {
    const next: string = this.url;
    if (next.length === 0 || next === this.lastLoadedUrl) {
      return;
    }
    this.lastLoadedUrl = next;
    try {
      this.controller.loadUrl(next);
    } catch (error) {
      hilog.warn(ZEN_PANE_DOMAIN, ZEN_PANE_TAG, 'loadUrl failed');
    }
  }

  build() {
    Column() {
      Row({ space: 8 }) {
        Text(this.mode === 'glance' ? 'Glance' : 'Split View')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.mode === 'glance' ? '#BFD7FF' : '#E7C59A')
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .backgroundColor('#33161A22')
          .borderRadius(7)
        Text(this.pageTitle.length > 0 ? this.pageTitle : this.title)
          .fontSize(11)
          .fontColor('#C4C1C8')
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Button('Open in tab')
          .fontSize(10)
          .height(26)
          .padding({ left: 8, right: 8 })
          .backgroundColor('#263246')
          .fontColor('#CFE0FF')
          .onClick(() => {
            this.onOpenInTab(this.url);
          })
        Button('×')
          .fontSize(16)
          .width(28)
          .height(28)
          .padding(0)
          .backgroundColor(Color.Transparent)
          .fontColor('#C4C1C8')
          .accessibilityText('Close Zen pane')
          .onClick(() => {
            this.onClose();
          })
      }
      .width('100%')
      .height(38)
      .padding({ left: 8, right: 4 })
      .backgroundColor('#221C2029')

      Web({ src: this.url, controller: this.controller })
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .width('100%')
        .layoutWeight(1)
        .onPageEnd((event) => {
          this.pageTitle = event.url;
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F210141B')
    .borderRadius(14)
    .border({ width: 1, color: '#33FFFFFF' })
    .clip(true)
    .shadow({ radius: 24, color: '#66000000', offsetX: -6, offsetY: 4 })
  }
}

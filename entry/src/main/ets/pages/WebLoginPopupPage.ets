/**
 * ArkWeb account-login dialog. Linux/HarmonyOS Web component gives the popup
 * a real Chromium-style web view without switching Gecko's single surface.
 * The injected opener turns the OAuth callback's window.opener.postMessage
 * and window.close() calls into bridge calls for the Gecko opener tab.
 */
import { window as p1window } from '@kit.ArkUI';
import { webview } from '@kit.ArkWeb';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { GeckoViewBoot } from 'gecko';

const LOGIN_DOMAIN = 0x0000;
const LOGIN_TAG = 'ZenLogin';
// Mobile Chrome identity (and matching User-Agent Client Hints metadata) makes
// Google serve its mobile account UI without treating ArkWeb as a mismatched
// embedded browser. Do not add a WebView/"wv" token.
const LOGIN_MOBILE_CHROME_UA: string =
  'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/132.0.0.0 Mobile Safari/537.36';

const OPENER_SHIM: string =
  '(function () {' +
  '  try {' +
  '    var hn = String((window.location && window.location.hostname) || "").toLowerCase();' +
  '    var isGoogleHost = hn === "google.com" || hn.endsWith(".google.com") || hn === "youtube.com" || hn.endsWith(".youtube.com");' +
  '    if (isGoogleHost) { return; }' +
  '    var bridge = window.zenPopupBridge;' +
  '    if (!bridge) { return; }' +
  '    var fakeOpener = {' +
  '      closed: false,' +
  '      location: { origin: String(window.location.origin || "") },' +
  '      postMessage: function (data, targetOrigin) {' +
  '        try {' +
  '          bridge.postMessage(JSON.stringify(data), String(targetOrigin || "*"), String(window.location.origin || ""));' +
  '        } catch (e) {}' +
  '      },' +
  '      webOAuthCallback: function (payload) {' +
  '        try { bridge.webOAuthCallback(JSON.stringify(payload)); } catch (e) {}' +
  '      },' +
  '      close: function () { bridge.close(); },' +
  '      focus: function () {},' +
  '      blur: function () {}' +
  '    };' +
  '    try {' +
  '      Object.defineProperty(window, "opener", { value: fakeOpener, configurable: true });' +
  '    } catch (e) {' +
  '      try { window.opener = fakeOpener; } catch (e2) {}' +
  '    }' +
  '    window.close = function () { bridge.close(); };' +
  '    window.open = function (url) {' +
  '      if (url) { window.location.href = String(url); }' +
  '      return window;' +
  '    };' +
  '  } catch (e) {}' +
  '})();';

class ZenPopupBridge {
  onMessage: (data: string, origin: string) => void = (data: string, origin: string): void => {
  };
  onOAuthCallback: (data: string) => void = (data: string): void => {
  };
  onClose: () => void = (): void => {
  };

  postMessage(data: string, origin: string): void {
    this.onMessage(data, origin);
  }

  webOAuthCallback(data: string): void {
    this.onOAuthCallback(data);
  }

  close(): void {
    this.onClose();
  }
}

@Entry
@Component
struct WebLoginPopupPage {
  @StorageProp('zenPopupUrl') @Watch('onPopupUrlChanged') private popupUrl: string = '';
  private controller: webview.WebviewController = new webview.WebviewController();
  private bridge: ZenPopupBridge = new ZenPopupBridge();
  private lastLoadedUrl: string = '';

  aboutToAppear(): void {
    try {
      webview.WebviewController.initializeWebEngine();
      this.configureLoginIdentity();
    } catch (error) {
      hilog.warn(LOGIN_DOMAIN, LOGIN_TAG, 'ArkWeb init failed: %{public}s', JSON.stringify(error));
    }
    hilog.info(LOGIN_DOMAIN, LOGIN_TAG, 'login page url length=%{public}d', this.popupUrl.length);
    this.lastLoadedUrl = this.popupUrl;
    this.bridge.onMessage = (data: string, origin: string): void => {
      try {
        const id: string = AppStorage.get<string>('zenPopupId') ?? '';
        GeckoViewBoot.chromeJSCall('deliverArkPopupMessage',
          JSON.stringify({ id: id, data: data, origin: origin }));
      } catch (error) {
      }
    };
    this.bridge.onOAuthCallback = (data: string): void => {
      this.bridge.onMessage(data, 'https://secure.soundcloud.com');
    };
    this.bridge.onClose = (): void => {
      try {
        const win: p1window.Window = p1window.findWindow('zen-ark-login');
        win.destroyWindow().catch((error: Object) => {
        });
      } catch (error) {
      }
    };
  }

  /** Chrome custom UA alone leaves ArkWeb's default client hints mismatched. */
  private configureLoginIdentity(): void {
    try {
      this.controller.setCustomUserAgent(LOGIN_MOBILE_CHROME_UA);
    } catch (error) {
      hilog.warn(LOGIN_DOMAIN, LOGIN_TAG, 'setCustomUserAgent failed: %{public}s', JSON.stringify(error));
    }
    try {
      const metadata: webview.UserAgentMetadata = new webview.UserAgentMetadata();
      metadata.setArchitecture('arm');
      metadata.setBitness('64');
      metadata.setFormFactors([webview.UserAgentFormFactor.MOBILE]);
      metadata.setFullVersion('132.0.0.0');
      metadata.setMobile(true);
      metadata.setModel('Pixel 8');
      metadata.setPlatform('Android');
      metadata.setPlatformVersion('14.0.0');
      metadata.setWow64(false);
      const brands: Array<webview.UserAgentBrandVersion> = new Array<webview.UserAgentBrandVersion>();
      const chromeBrand: webview.UserAgentBrandVersion = new webview.UserAgentBrandVersion();
      chromeBrand.setBrand('Google Chrome');
      chromeBrand.setMajorVersion('132');
      chromeBrand.setFullVersion('132.0.0.0');
      brands.push(chromeBrand);
      const chromiumBrand: webview.UserAgentBrandVersion = new webview.UserAgentBrandVersion();
      chromiumBrand.setBrand('Chromium');
      chromiumBrand.setMajorVersion('132');
      chromiumBrand.setFullVersion('132.0.0.0');
      brands.push(chromiumBrand);
      const notABrand: webview.UserAgentBrandVersion = new webview.UserAgentBrandVersion();
      notABrand.setBrand('Not_A Brand');
      notABrand.setMajorVersion('24');
      notABrand.setFullVersion('24.0.0.0');
      brands.push(notABrand);
      metadata.setBrandVersionList(brands);
      this.controller.setUserAgentMetadata(LOGIN_MOBILE_CHROME_UA, metadata);
    } catch (error) {
      hilog.warn(LOGIN_DOMAIN, LOGIN_TAG, 'setUserAgentMetadata failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * SoundCloud calls window.open('about:blank') first and later
   * popup.location.assign(providerUrl). The Gecko shim relays that address as
   * __arkpopupnav__, which updates AppStorage; load it into the existing Web.
   */
  private onPopupUrlChanged(): void {
    const next: string = this.popupUrl;
    if (next.length === 0 || next === this.lastLoadedUrl || next === 'about:blank') {
      return;
    }
    this.lastLoadedUrl = next;
    try {
      hilog.info(LOGIN_DOMAIN, LOGIN_TAG, 'login navigation url length=%{public}d', next.length);
      this.controller.loadUrl(next);
    } catch (error) {
      hilog.warn(LOGIN_DOMAIN, LOGIN_TAG, 'login loadUrl failed: %{public}s', JSON.stringify(error));
    }
  }

  build() {
    Stack() {
      Web({ src: this.popupUrl, controller: this.controller })
        .javaScriptProxy({
          object: this.bridge,
          name: 'zenPopupBridge',
          methodList: ['postMessage', 'webOAuthCallback', 'close'],
          controller: this.controller
        })
        .javaScriptAccess(true)
        .domStorageAccess(true)
        .onControllerAttached(() => {
          this.configureLoginIdentity();
        })
        .javaScriptOnDocumentStart([{ script: OPENER_SHIM, scriptRules: ['*'] }])
        .onPageBegin((event) => {
          try {
            const host: string = event.url.split('/')[2] ?? '';
            hilog.info(LOGIN_DOMAIN, LOGIN_TAG, 'page begin host=%{public}s', host);
          } catch (error) {
          }
          try {
            this.controller.runJavaScript(OPENER_SHIM).catch((error: Object) => {
            });
          } catch (error) {
          }
        })
        .onPageEnd((event) => {
          try {
            const host: string = event.url.split('/')[2] ?? '';
            hilog.info(LOGIN_DOMAIN, LOGIN_TAG, 'page end host=%{public}s', host);
          } catch (error) {
          }
        })
        .onErrorReceive((event) => {
          try {
            hilog.warn(LOGIN_DOMAIN, LOGIN_TAG, 'load error code=%{public}d info=%{public}s',
              event.error.getErrorCode(), event.error.getErrorInfo());
          } catch (error) {
          }
        })
        .width('100%')
        .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#101014')
  }
}

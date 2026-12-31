/**
 * ZenToolbar - the macOS-Zen sidebar omnibox (navigation row + address field).
 *
 * It intentionally mirrors AddressBar's draft protection (engine URL updates
 * never clobber text the user is typing) while using Zen's palette and adding
 * the port's bookmark / compact-mode / private-mode actions.
 */

import { uiText } from '../common/I18n';

@Component
export struct ZenToolbar {
  @Prop @Watch('onUrlChanged') url: string = '';
  @Prop canGoBack: boolean = false;
  @Prop canGoForward: boolean = false;
  @Prop loading: boolean = false;
  @Prop privateMode: boolean = false;
  @Prop accentColor: string = '';
  @Prop @Watch('onAddressFocusRequest') addressFocusNonce: number = 0;

  @State private draft: string = '';
  @State private addressFocused: boolean = false;
  private isEditing: boolean = false;
  private blurTimer: number = -1;

  onNavigate: (input: string) => void = () => {
  };
  onBack: () => void = () => {
  };
  onForward: () => void = () => {
  };
  onReload: () => void = () => {
  };
  onStop: () => void = () => {
  };
  onInput: (text: string) => void = () => {
  };
  onBookmark: () => void = () => {
  };
  onToggleCompact: () => void = () => {
  };
  onTogglePrivate: () => void = () => {
  };

  aboutToAppear(): void {
    this.draft = this.displayUrl(this.url);
  }

  onUrlChanged(): void {
    if (!this.isEditing) {
      this.draft = this.displayUrl(this.url);
    }
  }

  private onAddressFocusRequest(): void {
    setTimeout(() => {
      try {
        this.getUIContext().getFocusController().requestFocus('zen-address-input');
      } catch (error) {
      }
    }, 40);
  }

  /** about:newtab is rendered by a local start page; show a clean omnibox. */
  private displayUrl(url: string): string {
    if (url === 'about:newtab' || url === 'about:home') {
      return '';
    }
    return url;
  }

  private hideIme(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (error) {
    }
  }

  private submit(): void {
    const target: string = this.draft;
    if (this.blurTimer >= 0) {
      clearTimeout(this.blurTimer);
      this.blurTimer = -1;
    }
    this.isEditing = false;
    this.onInput('');
    this.onNavigate(target);
    this.hideIme();
  }

  @Builder
  navButton(icon: Resource, label: string, enabled: boolean, action: () => void) {
    Button() {
      SymbolGlyph(icon)
        .fontSize(17)
        .fontColor([enabled ? '#D7D5CA' : '#55544F'])
        .fontWeight(FontWeight.Medium)
    }
      .accessibilityText(label)
      .backgroundColor(Color.Transparent)
      .borderRadius(8)
      .width(28)
      .height(28)
      .padding(0)
      .enabled(enabled)
      .onClick(() => {
        action();
      })
  }

  @Builder
  toolButton(icon: Resource, label: string, active: boolean, action: () => void) {
    Button() {
      SymbolGlyph(icon)
        .fontSize(16)
        .fontColor([active ? '#171717' : '#C7C5BA'])
        .fontWeight(FontWeight.Medium)
    }
      .accessibilityText(label)
      .backgroundColor(active ? '#F2F0E3' : Color.Transparent)
      .borderRadius(8)
      .width(28)
      .height(28)
      .padding(0)
      .onClick(() => {
        action();
      })
  }

  build() {
    // macOS-Zen sidebar structure: navigation/action row above a full-width
    // rounded address field. The whole toolbar now lives inside the sidebar,
    // not in a separate horizontal strip over the page.
    Column({ space: 6 }) {
      Row({ space: 2 }) {
        this.navButton($r('sys.symbol.chevron_left'), uiText('Back', '后退'), this.canGoBack, () => {
          this.onBack();
        })
        this.navButton($r('sys.symbol.chevron_right'), uiText('Forward', '前进'), this.canGoForward, () => {
          this.onForward();
        })
        this.navButton(this.loading ? $r('sys.symbol.xmark') : $r('sys.symbol.arrow_clockwise'),
          this.loading ? uiText('Stop loading', '停止加载') : uiText('Reload', '重新加载'), true, () => {
            if (this.loading) {
              this.onStop();
            } else {
              this.onReload();
            }
          })
        Blank()
        this.toolButton($r('sys.symbol.star'), uiText('Bookmark this page', '将此页加入书签'), false, () => {
          this.onBookmark();
        })
        this.toolButton($r('sys.symbol.close_sidebar'), uiText('Enter compact mode', '进入紧凑模式'), false, () => {
          this.onToggleCompact();
        })
        this.toolButton($r('sys.symbol.private_browsing_mode'),
          this.privateMode ? uiText('Exit private mode', '退出隐私模式') : uiText('Enter private mode', '进入隐私模式'), this.privateMode, () => {
            this.onTogglePrivate();
          })
      }
      .width('100%')
      .height(28)

      Row({ space: 8 }) {
        SymbolGlyph(this.privateMode ? $r('sys.symbol.private_browsing_mode') :
          $r('sys.symbol.magnifyingglass'))
          .fontSize(15)
          .fontColor([this.privateMode ? '#F1A4B3' : '#B4ADA4'])
          .fontWeight(FontWeight.Medium)
          .margin({ left: 11 })
        TextInput({ text: this.draft, placeholder: this.privateMode ? uiText('Private browsing · Search or enter address', '隐私浏览 · 搜索或输入网址') : uiText('Search or enter address', '搜索或输入网址') })
          .id('zen-address-input')
          .fontSize(13)
          .fontColor('#F7F1E7')
          .placeholderColor('#A19C99')
          .backgroundColor(Color.Transparent)
          .padding({ left: 0, right: 8 })
          .borderRadius(0)
          .height(34)
          .layoutWeight(1)
          .enterKeyType(EnterKeyType.Go)
          .onFocus(() => {
            if (this.blurTimer >= 0) {
              clearTimeout(this.blurTimer);
              this.blurTimer = -1;
            }
            this.isEditing = true;
            this.addressFocused = true;
          })
          .onBlur(() => {
            if (this.blurTimer >= 0) {
              clearTimeout(this.blurTimer);
            }
            this.addressFocused = false;
            this.blurTimer = setTimeout(() => {
              this.isEditing = false;
              this.blurTimer = -1;
              this.draft = this.displayUrl(this.url);
            }, 250);
          })
          .onChange((value: string) => {
            this.draft = value;
            this.onInput(value);
          })
          .onSubmit(() => {
            this.submit();
          })
      }
      .width('100%')
      .height(38)
      .backgroundColor(this.addressFocused ? '#3AFFFFFF' : '#20FFFFFF')
      .borderRadius(12)
      .border({
        width: 1,
        color: this.addressFocused ?
          (this.accentColor.length > 0 ? this.accentColor : '#66E8C69A') : '#26FFFFFF'
      })
      .shadow({
        radius: this.addressFocused ? 12 : 4,
        color: this.addressFocused ? '#30E8B98B' : '#1A000000',
        offsetY: 3
      })
      .animation({ duration: 180, curve: Curve.EaseOut })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 10, right: 10, top: 0, bottom: 8 })
  }
}

/**
 * SettingsView - browser settings, local account and diagnostics entry.
 *
 * The view is fully controlled: it never mutates persisted state itself, it
 * reports intent through callbacks so BrowserPage/SettingsRepository stay the
 * single source of truth.
 */

import { uiText } from '../common/I18n';

@Component
export struct SettingsView {
  @Prop javascriptEnabled: boolean = true;
  @Prop imagesEnabled: boolean = true;
  @Prop doNotTrack: boolean = true;
  @Prop privateByDefault: boolean = false;
  @Prop popupWindowsEnabled: boolean = true;
  @Prop searchEngine: string = 'Bing';
  @Prop accountName: string = '';
  @Prop engineLabel: string = '';
  @Prop uaMode: string = 'standard';
  @Prop dataActionStatus: string = '';
  @Prop drmProbeStatus: string = '';
  @Prop themeMode: string = 'dark';
  @Prop accentColor: string = '#E7C59A';

  onToggleJavascript: (enabled: boolean) => void = () => {
  };
  onToggleImages: (enabled: boolean) => void = () => {
  };
  onToggleDoNotTrack: (enabled: boolean) => void = () => {
  };
  onTogglePrivateByDefault: (enabled: boolean) => void = () => {
  };
  onTogglePopupWindows: (enabled: boolean) => void = () => {
  };
  onChangeSearchEngine: (value: string) => void = () => {
  };
  onExportData: () => void = () => {
  };
  onImportData: () => void = () => {
  };
  onOpenDiagnostics: () => void = () => {
  };
  onUaModeChange: (mode: string) => void = () => {
  };
  onClearHistory: () => void = () => {
  };
  onClearCache: () => void = () => {
  };
  onClearCookies: () => void = () => {
  };
  onRunDrmProbe: () => void = () => {
  };
  onThemeChange: (mode: string) => void = () => {
  };
  onAccentChange: (value: string) => void = () => {
  };

  @State private engineDraft: string = '';
  @State private accentDraft: string = '';

  aboutToAppear(): void {
    this.engineDraft = this.searchEngine;
    this.accentDraft = this.accentColor;
  }

  private handleToggle(kind: string, isOn: boolean): void {
    if (kind === 'javascript') {
      this.onToggleJavascript(isOn);
    } else if (kind === 'images') {
      this.onToggleImages(isOn);
    } else if (kind === 'dnt') {
      this.onToggleDoNotTrack(isOn);
    } else if (kind === 'private') {
      this.onTogglePrivateByDefault(isOn);
    } else if (kind === 'popups') {
      this.onTogglePopupWindows(isOn);
    }
  }

  @Builder
  toggleRow(title: string, description: string, checked: boolean, kind: string) {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(14)
          .fontColor('#E6E6F0')
        Text(description)
          .fontSize(11)
          .fontColor('#7C7C96')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: checked })
        .selectedColor('#4C6FFF')
        .onChange((isOn: boolean) => {
          this.handleToggle(kind, isOn);
        })
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  uaButton(label: string, mode: string) {
    Button(label)
      .fontSize(12)
      .height(32)
      .layoutWeight(1)
      .backgroundColor(this.uaMode === mode ? '#3A5A9A' : '#17171F')
      .fontColor(this.uaMode === mode ? '#FFFFFF' : '#A0A0B8')
      .borderRadius(6)
      .onClick(() => {
        this.onUaModeChange(mode);
      })
  }

  @Builder
  dataActionRow(title: string, description: string, kind: string) {
    Row({ space: 10 }) {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(14)
          .fontColor('#E6E6F0')
        Text(description)
          .fontSize(11)
          .fontColor('#7C7C96')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Button(uiText('Clear', '清除'))
        .fontSize(12)
        .height(30)
        .backgroundColor('#2A1A1F')
        .fontColor('#E6A3A3')
        .onClick(() => {
          if (kind === 'history') {
            this.onClearHistory();
          } else if (kind === 'cache') {
            this.onClearCache();
          } else if (kind === 'cookies') {
            this.onClearCookies();
          }
        })
    }
    .width('100%')
    .padding({ top: 7, bottom: 7 })
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        Text(uiText('Settings', '设置'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor('#E6E6F0')
          .width('100%')

        Text(uiText('Appearance', '外观'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
        Row({ space: 8 }) {
          Button(uiText('Dark', '深色'))
            .fontSize(12)
            .height(32)
            .layoutWeight(1)
            .backgroundColor(this.themeMode === 'dark' ? '#3A5A9A' : '#17171F')
            .fontColor(this.themeMode === 'dark' ? '#FFFFFF' : '#A0A0B8')
            .onClick(() => {
              this.onThemeChange('dark');
            })
          Button(uiText('Light', '浅色'))
            .fontSize(12)
            .height(32)
            .layoutWeight(1)
            .backgroundColor(this.themeMode === 'light' ? this.accentColor : '#17171F')
            .fontColor(this.themeMode === 'light' ? '#17171F' : '#A0A0B8')
            .onClick(() => {
              this.onThemeChange('light');
            })
        }
        .width('100%')
        Text('Light changes the browser chrome and panels. Web pages keep their own colors.')
          .fontSize(10)
          .fontColor('#7C7C96')
          .width('100%')
        Text('Theme accent color (hex, for example #E7C59A)')
          .fontSize(11)
          .fontColor('#8A8AA3')
          .width('100%')
        Row({ space: 8 }) {
          TextInput({ text: this.accentDraft, placeholder: '#E7C59A' })
            .fontSize(12)
            .height(34)
            .layoutWeight(1)
            .backgroundColor('#1C1C26')
            .fontColor('#E6E6F0')
            .onChange((value: string) => {
              this.accentDraft = value;
            })
            .onSubmit(() => {
              this.onAccentChange(this.accentDraft);
            })
          Button(uiText('Apply', '应用'))
            .fontSize(12)
            .height(34)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onAccentChange(this.accentDraft);
            })
        }
        .width('100%')
        Row({ space: 6 }) {
          Button('#E7C59A').fontSize(10).height(26).backgroundColor('#E7C59A').fontColor('#17171F').onClick(() => {
            this.accentDraft = '#E7C59A';
            this.onAccentChange('#E7C59A');
          })
          Button('#8AB4F8').fontSize(10).height(26).backgroundColor('#8AB4F8').fontColor('#17171F').onClick(() => {
            this.accentDraft = '#8AB4F8';
            this.onAccentChange('#8AB4F8');
          })
          Button('#F4A6C6').fontSize(10).height(26).backgroundColor('#F4A6C6').fontColor('#17171F').onClick(() => {
            this.accentDraft = '#F4A6C6';
            this.onAccentChange('#F4A6C6');
          })
          Button('#9AD6B2').fontSize(10).height(26).backgroundColor('#9AD6B2').fontColor('#17171F').onClick(() => {
            this.accentDraft = '#9AD6B2';
            this.onAccentChange('#9AD6B2');
          })
        }
        .width('100%')

        Text(uiText('Content', '内容'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
        this.toggleRow(uiText('Enable JavaScript', '启用 JavaScript'), 'Show static content only when off', this.javascriptEnabled, 'javascript')
        this.toggleRow(uiText('Load images', '加载图片'), 'Save data when off', this.imagesEnabled, 'images')
        this.toggleRow(uiText('Allow pop-up windows', '允许弹出窗口'), 'Open account sign-in pop-ups in a separate floating window (Google, Facebook, Apple, …)', this.popupWindowsEnabled, 'popups')

        Text(uiText('Privacy', '隐私'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        this.toggleRow(uiText('Send Do Not Track', '发送 Do Not Track'), 'Ask sites not to track you', this.doNotTrack, 'dnt')
        this.toggleRow(uiText('Private mode by default', '默认启用隐私模式'), 'New tabs do not save history or records', this.privateByDefault, 'private')

        Text(uiText('Browsing data', '浏览数据'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        this.dataActionRow(uiText('History', '历史记录'), 'Remove all recorded browsing history', 'history')
        this.dataActionRow(uiText('Cache', '缓存'), 'Remove cached pages, images and files', 'cache')
        this.dataActionRow(uiText('Cookies', 'Cookie'), 'Sign out of sites and remove their cookies', 'cookies')
        if (this.dataActionStatus.length > 0) {
          Text(this.dataActionStatus)
            .fontSize(11)
            .fontColor('#8FB7FF')
            .width('100%')
        }

        Text(uiText('Compatibility (browser identity)', '兼容性（浏览器身份）'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        Row({ space: 8 }) {
          this.uaButton(uiText('Standard (Gecko)', '标准（Gecko）'), 'standard')
          this.uaButton(uiText('Mobile', '移动端'), 'mobile')
        }
        .width('100%')
        Row({ space: 8 }) {
          this.uaButton(uiText('Desktop', '桌面端'), 'desktop')
          this.uaButton(uiText('Chrome-compatible', 'Chrome 兼容'), 'chrome')
        }
        .width('100%')
        Text('Some sites choose layouts from the user agent. Switch modes if a site renders or behaves incorrectly.')
          .fontSize(11)
          .fontColor('#7C7C96')
          .width('100%')

        Text(uiText('Search', '搜索'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        Row({ space: 8 }) {
          TextInput({ text: this.engineDraft, placeholder: 'Bing / Baidu / Google or https://…?q=%s' })
            .fontSize(13)
            .height(38)
            .backgroundColor('#1C1C26')
            .fontColor('#E6E6F0')
            .layoutWeight(1)
            .onChange((value: string) => {
              this.engineDraft = value;
            })
          Button(uiText('Save', '保存'))
            .fontSize(13)
            .height(38)
            .backgroundColor('#243043')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onChangeSearchEngine(this.engineDraft);
            })
        }
        .width('100%')

        Text(uiText('Local account', '本地账户'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        Row({ space: 8 }) {
          Text(this.accountName.length > 0 ? `Signed in: ${this.accountName}` : 'No local account')
            .fontSize(13)
            .fontColor('#C9C9DE')
            .layoutWeight(1)
          Button(uiText('Export', '导出'))
            .fontSize(12)
            .height(32)
            .backgroundColor('#1C1C26')
            .fontColor('#C9C9DE')
            .onClick(() => {
              this.onExportData();
            })
          Button(uiText('Import', '导入'))
            .fontSize(12)
            .height(32)
            .backgroundColor('#1C1C26')
            .fontColor('#C9C9DE')
            .onClick(() => {
              this.onImportData();
            })
        }
        .width('100%')

        Text(uiText('Engine', '引擎'))
          .fontSize(12)
          .fontColor('#8A8AA3')
          .width('100%')
          .margin({ top: 6 })
        Column({ space: 4 }) {
          Text(this.engineLabel.length > 0 ? this.engineLabel : 'Native bridge not initialized')
            .fontSize(12)
            .fontColor('#C9C9DE')
            .width('100%')
          Text('The Gecko embedding layer comes from Fenwing\'s OHOS port; the Zen shell calls the native engine through a NAPI bridge.')
            .fontSize(11)
            .fontColor('#7C7C96')
            .width('100%')
        }
        .width('100%')
        .padding(10)
        .backgroundColor('#15151F')
        .borderRadius(8)

        Button(uiText('Open Gecko diagnostics', '打开 Gecko 诊断'))
          .fontSize(13)
          .width('100%')
          .height(40)
          .margin({ top: 8 })
          .backgroundColor('#1C1C26')
          .fontColor('#CFE0FF')
          .onClick(() => {
            this.onOpenDiagnostics();
          })

        Button(uiText('Run DRM capability probe', '运行 DRM 能力探测'))
          .fontSize(13)
          .width('100%')
          .height(40)
          .margin({ top: 8 })
          .backgroundColor('#1C1C26')
          .fontColor('#CFE0FF')
          .onClick(() => {
            this.onRunDrmProbe();
          })
        if (this.drmProbeStatus.length > 0) {
          Text(this.drmProbeStatus)
            .fontSize(10)
            .fontColor('#C9C9DE')
            .width('100%')
            .padding(10)
            .backgroundColor('#15151F')
            .borderRadius(8)
            .margin({ top: 6 })
            .maxLines(30)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .width('100%')
      .padding(12)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
  }
}

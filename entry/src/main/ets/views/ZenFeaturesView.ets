/**
 * Zen's side features: a right-hand Split View / Glance preview, a CSS-based
 * Zen Mods editor, local Sync snapshots, and the AMO entry point.
 */
@Component
export struct ZenFeaturesView {
  @Prop currentUrl: string = '';
  @Prop paneMode: string = 'none';
  @Prop paneUrl: string = '';
  @Prop modCss: string = '';
  @Prop syncStatus: string = '';

  onOpenPane: (mode: string, url: string) => void = () => {
  };
  onClosePane: () => void = () => {
  };
  onApplyMods: (css: string) => void = () => {
  };
  onClearMods: () => void = () => {
  };
  onExportSync: () => void = () => {
  };
  onImportSync: () => void = () => {
  };
  onOpenExtensionStore: () => void = () => {
  };

  @State private urlDraft: string = '';
  @State private cssDraft: string = '';

  aboutToAppear(): void {
    this.urlDraft = this.currentUrl;
    this.cssDraft = this.modCss;
  }

  private targetUrl(): string {
    const draft: string = this.urlDraft.trim();
    return draft.length > 0 ? draft : this.currentUrl;
  }

  build() {
    Scroll() {
      Column({ space: 10 }) {
        Text('Zen features')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#F2ECDF')
          .width('100%')

        Text('Split View and Glance')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#CFE0FF')
          .width('100%')
        Text('Open a second URL in a right-hand ArkWeb pane. Split View is a persistent companion pane; Glance is a temporary preview. The main left pane stays on Gecko.')
          .fontSize(11)
          .fontColor('#8A8AA3')
          .width('100%')
        TextInput({ text: this.urlDraft, placeholder: 'URL for Split View or Glance' })
          .fontSize(13)
          .height(36)
          .backgroundColor('#1C1C26')
          .fontColor('#E6E6F0')
          .onChange((value: string) => {
            this.urlDraft = value;
          })
        Row({ space: 8 }) {
          Button('Open Split View')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onOpenPane('split', this.targetUrl());
            })
          Button('Open Glance')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onOpenPane('glance', this.targetUrl());
            })
          if (this.paneMode !== 'none') {
            Button('Close pane')
              .fontSize(11)
              .height(32)
              .backgroundColor('#2A2A3A')
              .fontColor('#E6E6F0')
              .onClick(() => {
                this.onClosePane();
              })
          }
        }
        .width('100%')
        if (this.paneMode !== 'none') {
          Text(`${this.paneMode === 'glance' ? 'Glance' : 'Split View'}: ${this.paneUrl}`)
            .fontSize(10)
            .fontColor('#9AA7BE')
            .width('100%')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }

        Divider().strokeWidth(1).color('#1FFFFFFF')

        Text('Zen Mods · custom page CSS')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#CFE0FF')
          .width('100%')
        Text('Saved mods are re-applied to each loaded Gecko page. Use ordinary CSS, for example:  body { background: #111820 !important; color: #dbe7ff !important; }  (The pane on the right is ArkWeb, not the Gecko page.)')
          .fontSize(10)
          .fontColor('#8A8AA3')
          .width('100%')
        TextArea({ text: this.cssDraft, placeholder: 'Zen Mods CSS' })
          .fontSize(12)
          .height(82)
          .backgroundColor('#1C1C26')
          .fontColor('#E6E6F0')
          .onChange((value: string) => {
            this.cssDraft = value;
          })
        Row({ space: 8 }) {
          Button('Apply to active page')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onApplyMods(this.cssDraft);
            })
          Button('Remove mods')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A2A3A')
            .fontColor('#E6E6F0')
            .onClick(() => {
              this.onClearMods();
            })
        }
        .width('100%')

        Divider().strokeWidth(1).color('#1FFFFFFF')

        Text('Zen Sync · local snapshots')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#CFE0FF')
          .width('100%')
        Text('Export or import this browser\'s settings, bookmarks, history, workspaces and Zen Mods through the system file picker. This is a local backup snapshot, not a Firefox Account cloud sync.')
          .fontSize(10)
          .fontColor('#8A8AA3')
          .width('100%')
        Row({ space: 8 }) {
          Button('Export snapshot')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onExportSync();
            })
          Button('Import snapshot')
            .fontSize(11)
            .height(32)
            .backgroundColor('#2A3550')
            .fontColor('#CFE0FF')
            .onClick(() => {
              this.onImportSync();
            })
        }
        .width('100%')
        if (this.syncStatus.length > 0) {
          Text(this.syncStatus)
            .fontSize(10)
            .fontColor('#9AA7BE')
            .width('100%')
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }

        Divider().strokeWidth(1).color('#1FFFFFFF')

        Text('Extension store')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor('#CFE0FF')
          .width('100%')
        Text('Open addons.mozilla.org in the active Gecko tab. Note: this Gecko OHOS embedding does not yet expose the desktop extension installer, so browsing the store is available but installing an extension may be rejected.')
          .fontSize(10)
          .fontColor('#8A8AA3')
          .width('100%')
        Button('Open addons.mozilla.org')
          .fontSize(11)
          .height(32)
          .backgroundColor('#2A3550')
          .fontColor('#CFE0FF')
          .onClick(() => {
            this.onOpenExtensionStore();
          })
      }
      .width('100%')
      .padding(14)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }
}

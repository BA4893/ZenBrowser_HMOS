/**
 * ZenSidebar - the port's vertical tab and workspace chrome.
 *
 * Upstream Zen's sidebar is part of Firefox's XUL browser window and cannot be
 * loaded by the OHOS Gecko embedder. This component re-creates the defining
 * interaction in ArkTS: zero-height workspace switching, vertical tabs with
 * per-workspace membership, and a compact mode that lets the page use the full
 * window and only reveals the sidebar when requested. In 0.1.36 the desktop
 * structure follows macOS Zen: a single sidebar surface owns the workspace
 * switcher, navigation/address toolbar, tab strip, and icon-only dock; the
 * web content starts directly beneath the native title bar with no top bar.
 */

import { TabChip } from '../model/BrowserModels';
import { WorkspaceModel, WorkspacePalette } from '../model/WorkspaceModels';
import { ZenToolbar } from './ZenToolbar';
import { uiText } from '../common/I18n';

export const ZEN_SIDEBAR_WIDTH: number = 280;

const COLOR_SIDEBAR: string = '#73181B24';
const COLOR_HOVER: string = '#1FFFFFFF';
const COLOR_ACTIVE: string = '#24FFFFFF';
const COLOR_TEXT: string = '#F6F1E7';
const COLOR_MUTED: string = '#A6A4AE';
const COLOR_LINE: string = '#1FFFFFFF';

@Component
export struct ZenSidebar {
  @Prop workspaces: Array<WorkspaceModel> = [];
  @Prop activeWorkspaceId: string = '';
  @Prop tabs: Array<TabChip> = [];
  @Prop activeTabId: string = '';
  @Prop privateMode: boolean = false;
  @Prop compactOverlay: boolean = false;
  @Prop activePanel: string = '';
  @Prop url: string = '';
  @Prop canGoBack: boolean = false;
  @Prop canGoForward: boolean = false;
  @Prop loading: boolean = false;
  @Prop findVisible: boolean = false;
  @Prop zoomLevel: number = 1;
  @Prop accentColor: string = '';
  @Prop addressFocusNonce: number = 0;
  @StorageProp('zenWindowVisible') private windowVisible: boolean = true;
  @StorageProp('zenAppForeground') private appForeground: boolean = true;
  @StorageProp('zenWindowActive') private windowActive: boolean = true;

  @State private switcherOpen: boolean = false;
  @State private addMode: boolean = false;
  @State private nameDraft: string = '';
  @State private nameError: string = '';
  @State private hoveredTabId: string = '';

  onSelectTab: (tabId: string) => void = () => {
  };
  onCloseTab: (tabId: string) => void = () => {
  };
  onNewTab: () => void = () => {
  };
  onSelectWorkspace: (workspaceId: string) => void = () => {
  };
  onCreateWorkspace: (name: string) => void = () => {
  };
  onOpenPanel: (panel: string) => void = () => {
  };
  onOpenDonate: () => void = () => {
  };
  onToggleCompact: () => void = () => {
  };
  onTogglePrivate: () => void = () => {
  };
  onCloseOverlay: () => void = () => {
  };
  onHoverChange: (hovering: boolean) => void = () => {
  };
  onNavigate: (input: string) => void = () => {
  };
  onInput: (text: string) => void = () => {
  };
  onBack: () => void = () => {
  };
  onForward: () => void = () => {
  };
  onReload: () => void = () => {
  };
  onStop: () => void = () => {
  };
  onBookmark: () => void = () => {
  };
  onToggleFind: () => void = () => {
  };
  onOpenInput: () => void = () => {
  };
  onZoomOut: () => void = () => {
  };
  onZoomIn: () => void = () => {
  };

  private currentName(): string {
    for (let index = 0; index < this.workspaces.length; index++) {
      if (this.workspaces[index].id === this.activeWorkspaceId) {
        return this.workspaces[index].name;
      }
    }
    return this.workspaces.length > 0 ? this.workspaces[0].name : 'Workspace';
  }

  private currentColor(): string {
    if (this.accentColor.length > 0) {
      return this.accentColor;
    }
    for (let index = 0; index < this.workspaces.length; index++) {
      if (this.workspaces[index].id === this.activeWorkspaceId) {
        return this.workspaces[index].color;
      }
    }
    return this.workspaces.length > 0 ? this.workspaces[0].color : '#8AB4F8';
  }

  private tabsForWorkspace(workspaceId: string): Array<TabChip> {
    const result: Array<TabChip> = [];
    for (let index = 0; index < this.tabs.length; index++) {
      if (this.tabs[index].workspaceId === workspaceId) {
        result.push(this.tabs[index]);
      }
    }
    return result;
  }

  private tabCount(workspaceId: string): number {
    let count: number = 0;
    for (let index = 0; index < this.tabs.length; index++) {
      if (this.tabs[index].workspaceId === workspaceId) {
        count += 1;
      }
    }
    return count;
  }

  private tabCountLabel(count: number): string {
    if (count === 0) {
      return uiText('No tabs', '无标签页');
    }
    if (count === 1) {
      return uiText('1 tab', '1 个标签页');
    }
    return uiText(`${count} tabs`, `${count} 个标签页`);
  }

  private isDefaultTitle(title: string): boolean {
    return title === 'New Tab' || title === '新标签页' || title === 'Zen Start Page' || title === 'Zen 起始页';
  }

  private titleOf(tab: TabChip): string {
    if (tab.title.length > 0 && !this.isDefaultTitle(tab.title)) {
      return tab.title;
    }
    if (tab.url.length > 0 && tab.url !== 'about:newtab') {
      return tab.url;
    }
    return uiText('New Tab', '新标签页');
  }

  private glyphOf(tab: TabChip): string {
    if (tab.title.length > 0 && !this.isDefaultTitle(tab.title)) {
      return WorkspacePalette.glyph(tab.title);
    }
    return 'Z';
  }

  private openSwitcher(): void {
    animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
      this.switcherOpen = true;
      this.addMode = false;
      this.nameDraft = '';
      this.nameError = '';
    });
  }

  private closeSwitcher(): void {
    animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
      this.switcherOpen = false;
      this.addMode = false;
      this.nameDraft = '';
      this.nameError = '';
    });
  }

  private submitNewWorkspace(): void {
    const name: string = this.nameDraft.trim();
    if (name.length === 0) {
      this.nameError = uiText('Enter a workspace name', '请输入工作区名称');
      return;
    }
    if (name.length > 24) {
      this.nameError = 'Use 24 characters or fewer';
      return;
    }
    for (let index = 0; index < this.workspaces.length; index++) {
      if (this.workspaces[index].name.toLowerCase() === name.toLowerCase()) {
        this.nameError = uiText('A workspace with that name already exists', '已存在同名工作区');
        return;
      }
    }
    this.onCreateWorkspace(name);
    this.closeSwitcher();
    if (this.compactOverlay) {
      this.onCloseOverlay();
    }
  }

  private selectTab(tabId: string): void {
    this.onSelectTab(tabId);
    if (this.compactOverlay) {
      this.onCloseOverlay();
    }
  }

  private newTab(): void {
    this.onNewTab();
    if (this.compactOverlay) {
      this.onCloseOverlay();
    }
  }

  private openPanel(panel: string): void {
    this.onOpenPanel(panel);
    if (this.compactOverlay) {
      this.onCloseOverlay();
    }
  }

  @Builder
  brandMark() {
    Stack() {
      Circle({ width: 26, height: 26 })
        .fill(Color.Transparent)
        .stroke(COLOR_TEXT)
        .strokeWidth(1.8)
      Circle({ width: 17, height: 17 })
        .fill(Color.Transparent)
        .stroke(COLOR_TEXT)
        .strokeWidth(1.4)
      Circle({ width: 8, height: 8 })
        .fill(Color.Transparent)
        .stroke(COLOR_TEXT)
        .strokeWidth(1.2)
    }
    .width(28)
    .height(28)
  }

  @Builder
  panelItem(icon: Resource, label: string, panel: string) {
    Button() {
      SymbolGlyph(icon)
        .fontSize(16)
        .fontColor([this.activePanel === panel ? '#F2EBD9' : '#C1BEB2'])
        .fontWeight(FontWeight.Medium)
    }
    .accessibilityText(label)
    .width(32)
    .height(30)
    .padding(0)
    .backgroundColor(this.activePanel === panel ? '#24FFFFFF' : Color.Transparent)
    .borderRadius(9)
    .onClick(() => {
      this.openPanel(panel);
    })
  }

  @Builder
  footerAction(icon: Resource, label: string, active: boolean, action: () => void) {
    Button() {
      SymbolGlyph(icon)
        .fontSize(16)
        .fontColor([active ? '#F2EBD9' : '#C1BEB2'])
        .fontWeight(FontWeight.Medium)
    }
    .accessibilityText(label)
    .width(32)
    .height(30)
    .padding(0)
    .backgroundColor(active ? '#24FFFFFF' : Color.Transparent)
    .borderRadius(9)
    .onClick(() => {
      action();
    })
  }

  @Builder
  donateAction() {
    Button() {
      SymbolGlyph($r('sys.symbol.heart'))
        .fontSize(16)
        .fontColor(['#FFAE84'])
        .fontWeight(FontWeight.Medium)
    }
    .accessibilityText(uiText('Donate to AppFactory', '支持 AppFactory'))
    .width(32)
    .height(30)
    .padding(0)
    .backgroundColor(Color.Transparent)
    .borderRadius(9)
    .onClick(() => {
      this.onOpenDonate();
      if (this.compactOverlay) {
        this.onCloseOverlay();
      }
    })
  }

  @Builder
  switcher() {
    Column() {
      Row() {
        Text(uiText('Workspaces', '工作区'))
          .fontSize(12)
          .fontColor(COLOR_MUTED)
          .letterSpacing(0.6)
        Blank()
        Text(uiText('Done', '完成'))
          .fontSize(12)
          .fontColor(COLOR_TEXT)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .onClick(() => {
            this.closeSwitcher();
          })
      }
      .width('100%')
      .padding({ left: 14, right: 10, top: 4, bottom: 8 })

      Scroll() {
        Column({ space: 4 }) {
          ForEach(this.workspaces, (workspace: WorkspaceModel) => {
            Row({ space: 10 }) {
              Text(WorkspacePalette.glyph(workspace.name))
                .fontSize(13)
                .fontWeight(FontWeight.Medium)
                .fontColor(workspace.color)
                .textAlign(TextAlign.Center)
                .width(30)
                .height(30)
                .backgroundColor(WorkspacePalette.withAlpha(workspace.color, '26'))
                .borderRadius(9)
              Column({ space: 2 }) {
                Text(workspace.name)
                  .fontSize(13)
                  .fontColor(COLOR_TEXT)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text(this.tabCountLabel(this.tabCount(workspace.id)))
                  .fontSize(10)
                  .fontColor(COLOR_MUTED)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              if (workspace.id === this.activeWorkspaceId) {
                SymbolGlyph($r('sys.symbol.checkmark'))
                  .fontSize(14)
                  .fontColor([workspace.color])
                  .fontWeight(FontWeight.Medium)
              }
            }
            .width('100%')
            .padding({ left: 8, right: 10, top: 8, bottom: 8 })
            .borderRadius(12)
            .backgroundColor(workspace.id === this.activeWorkspaceId ?
              WorkspacePalette.withAlpha(workspace.color, '30') : Color.Transparent)
            .border({
              width: 1,
              color: workspace.id === this.activeWorkspaceId ?
                WorkspacePalette.withAlpha(workspace.color, '66') : '#00000000'
            })
            .animation({ duration: 180, curve: Curve.EaseOut })
            .onClick(() => {
              this.closeSwitcher();
              this.onSelectWorkspace(workspace.id);
              if (this.compactOverlay) {
                this.onCloseOverlay();
              }
            })
          }, (workspace: WorkspaceModel) => `${workspace.id}|${workspace.name}|${workspace.id === this.activeWorkspaceId}|${this.tabCount(workspace.id)}`)
        }
        .width('100%')
        .padding({ left: 8, right: 8 })
      }
      .width('100%')
      .layoutWeight(1)
      .align(Alignment.TopStart)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Divider()
        .strokeWidth(1)
        .color(COLOR_LINE)
        .margin({ top: 8, bottom: 8 })

      if (this.addMode) {
        Column({ space: 8 }) {
          Text(uiText('New workspace', '新建工作区'))
            .fontSize(11)
            .fontColor(COLOR_MUTED)
            .width('100%')
          TextInput({ text: this.nameDraft, placeholder: uiText('Workspace name', '工作区名称') })
            .fontSize(13)
            .fontColor(COLOR_TEXT)
            .placeholderColor('#77776F')
            .backgroundColor('#262626')
            .borderRadius(8)
            .height(36)
            .onChange((value: string) => {
              this.nameDraft = value;
              this.nameError = '';
            })
            .onSubmit(() => {
              this.submitNewWorkspace();
            })
          if (this.nameError.length > 0) {
            Text(this.nameError)
              .fontSize(11)
              .fontColor('#E9899A')
              .width('100%')
          }
          Row({ space: 8 }) {
            Button(uiText('Cancel', '取消'))
              .fontSize(12)
              .height(32)
              .layoutWeight(1)
              .backgroundColor('#2B2B2B')
              .fontColor(COLOR_TEXT)
              .borderRadius(8)
              .onClick(() => {
                this.addMode = false;
                this.nameDraft = '';
                this.nameError = '';
              })
            Button(uiText('Create', '创建'))
              .fontSize(12)
              .height(32)
              .layoutWeight(1)
              .backgroundColor(COLOR_TEXT)
              .fontColor('#1B1B1B')
              .borderRadius(8)
              .onClick(() => {
                this.submitNewWorkspace();
              })
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
      } else {
        Row() {
          Button() {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.plus'))
                .fontSize(14)
                .fontColor(['#D7D5CA'])
                .fontWeight(FontWeight.Medium)
              Text(uiText('New workspace', '新建工作区'))
                .fontSize(12)
                .fontColor('#D7D5CA')
            }
          }
            .height(34)
            .backgroundColor('#18FFFFFF')
            .borderRadius(10)
            .width('100%')
            .onClick(() => {
              this.addMode = true;
              this.nameDraft = '';
              this.nameError = '';
            })
        }
        .width('100%')
        .padding({ left: 14, right: 14, bottom: 12 })
      }
    }
    .width('100%')
    .height('100%')
    .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.EaseOut })
      .combine(TransitionEffect.translate({ y: -6 }).animation({ duration: 180, curve: Curve.EaseOut })))
  }

  @Builder
  header() {
    Row({ space: 10 }) {
      this.brandMark()
      Text(this.currentName())
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.privateMode ? '#F1A4B3' : COLOR_TEXT)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      .layoutWeight(1)

      Row() {
        SymbolGlyph(this.switcherOpen ? $r('sys.symbol.chevron_up') : $r('sys.symbol.chevron_down'))
          .fontSize(16)
          .fontColor([COLOR_MUTED])
          .fontWeight(FontWeight.Medium)
      }
      .width(28)
      .height(28)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height(46)
    .padding({ left: 14, right: 10, top: 6, bottom: 4 })
    .onClick(() => {
      if (this.switcherOpen) {
        this.closeSwitcher();
      } else {
        this.openSwitcher();
      }
    })
  }

  build() {
    Column() {
      this.header()

      if (this.switcherOpen) {
        this.switcher()
      } else {
        ZenToolbar({
          url: this.url,
          canGoBack: this.canGoBack,
          canGoForward: this.canGoForward,
          loading: this.loading,
          privateMode: this.privateMode,
          accentColor: this.accentColor,
          addressFocusNonce: this.addressFocusNonce,
          onNavigate: (input: string) => {
            this.onNavigate(input);
          },
          onInput: (text: string) => {
            this.onInput(text);
          },
          onBack: () => {
            this.onBack();
          },
          onForward: () => {
            this.onForward();
          },
          onReload: () => {
            this.onReload();
          },
          onStop: () => {
            this.onStop();
          },
          onBookmark: () => {
            this.onBookmark();
          },
          onToggleCompact: () => {
            this.onToggleCompact();
          },
          onTogglePrivate: () => {
            this.onTogglePrivate();
          }
        })

        Scroll() {
          Column({ space: 3 }) {
            ForEach(this.tabsForWorkspace(this.activeWorkspaceId), (tab: TabChip) => {
              Row({ space: 8 }) {
                Text(this.glyphOf(tab))
                  .fontSize(10)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(tab.id === this.activeTabId ? this.currentColor() : '#A9A79D')
                  .textAlign(TextAlign.Center)
                  .width(22)
                  .height(22)
                  .backgroundColor(tab.id === this.activeTabId ?
                    WorkspacePalette.withAlpha(this.currentColor(), '26') : '#22FFFFFF')
                  .borderRadius(6)
                Text(this.titleOf(tab))
                  .fontSize(13)
                  .fontColor(tab.id === this.activeTabId ? '#201D18' : '#C4C1C8')
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .layoutWeight(1)
                if (tab.loading) {
                  LoadingProgress()
                    .width(16)
                    .height(16)
                    .color(tab.id === this.activeTabId ? '#6B6254' : '#C4C1C8')
                    .accessibilityText(uiText('Loading page', '页面加载中'))
                }
                SymbolGlyph($r('sys.symbol.xmark'))
                  .fontSize(13)
                  .fontColor([tab.id === this.activeTabId ? '#6B6254' : '#7C7A84'])
                  .fontWeight(FontWeight.Medium)
                  .width(24)
                  .height(24)
                  .accessibilityText('Close tab')
                  .onClick(() => {
                    this.onCloseTab(tab.id);
                  })
              }
              .width('100%')
              .height(38)
              .padding({ left: 8, right: 4 })
              .borderRadius(11)
              .backgroundColor(tab.id === this.activeTabId
                ? '#F2ECDF'
                : (tab.id === this.hoveredTabId ? COLOR_HOVER : Color.Transparent))
              .animation({ duration: 180, curve: Curve.EaseOut })
              .onHover((isHover: boolean) => {
                if (isHover) {
                  this.hoveredTabId = tab.id;
                } else if (this.hoveredTabId === tab.id) {
                  this.hoveredTabId = '';
                }
              })
              .onClick(() => {
                this.selectTab(tab.id);
              })
            }, (tab: TabChip) => `${tab.id}|${tab.title}|${tab.url}|${tab.id === this.activeTabId}|${tab.loading}`)

            Row({ space: 8 }) {
              SymbolGlyph($r('sys.symbol.plus'))
                .fontSize(18)
                .fontColor(['#B9B5A9'])
                .fontWeight(FontWeight.Medium)
                .width(22)
              Text(uiText('New Tab', '新标签页'))
                .fontSize(13)
                .fontColor('#C4C1C8')
                .layoutWeight(1)
            }
            .width('100%')
            .height(36)
            .padding({ left: 8, right: 8 })
            .borderRadius(11)
            .onClick(() => {
              this.newTab();
            })
          }
          .width('100%')
          .padding({ left: 8, right: 8, top: 2, bottom: 8 })
        }
        .width('100%')
        .layoutWeight(1)
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)

        Column() {
          Divider()
            .strokeWidth(1)
            .color(COLOR_LINE)
            .margin({ bottom: 2 })

          Row({ space: 1 }) {
            this.panelItem($r('sys.symbol.bookmark'), uiText('Bookmarks', '书签'), 'bookmarks')
            this.panelItem($r('sys.symbol.clock'), uiText('History', '历史'), 'history')
            this.panelItem($r('sys.symbol.download'), uiText('Downloads', '下载'), 'downloads')
            this.panelItem($r('sys.symbol.star'), uiText('Zen features', 'Zen 功能'), 'zen')
            this.panelItem($r('sys.symbol.gearshape'), uiText('Settings', '设置'), 'settings')
            this.donateAction()
            Blank()
            this.footerAction($r('sys.symbol.magnifyingglass'),
              this.findVisible ? uiText('Close find in page', '关闭页面内查找') : uiText('Find in page', '页面内查找'), this.findVisible, () => {
                this.onToggleFind();
              })
            this.footerAction($r('sys.symbol.keyboard'), uiText('Webpage input', '网页输入'), false, () => {
              this.onOpenInput();
            })
          }
          .width('100%')
          .padding({ left: 5, right: 5 })

          Row({ space: 4 }) {
            Blank()
            Button() {
              SymbolGlyph($r('sys.symbol.minus'))
                .fontSize(13)
                .fontColor(['#C1BEB2'])
                .fontWeight(FontWeight.Medium)
            }
            .accessibilityText(uiText('Zoom out', '缩小'))
            .width(26)
            .height(24)
            .padding(0)
            .backgroundColor(Color.Transparent)
            .borderRadius(7)
            .onClick(() => {
              this.onZoomOut();
            })
            Text(`${Math.round(this.zoomLevel * 100)}%`)
              .fontSize(10)
              .fontColor(COLOR_MUTED)
              .width(38)
              .textAlign(TextAlign.Center)
            Button() {
              SymbolGlyph($r('sys.symbol.plus'))
                .fontSize(13)
                .fontColor(['#C1BEB2'])
                .fontWeight(FontWeight.Medium)
            }
            .accessibilityText(uiText('Zoom in', '放大'))
            .width(26)
            .height(24)
            .padding(0)
            .backgroundColor(Color.Transparent)
            .borderRadius(7)
            .onClick(() => {
              this.onZoomIn();
            })
            Blank()
          }
          .width('100%')
          .height(28)
          .padding({ bottom: 6 })
        }
        .width('100%')
      }
    }
    .width(ZEN_SIDEBAR_WIDTH)
    .height('100%')
    .backgroundColor(COLOR_SIDEBAR)
    .backdropBlur(this.windowVisible && this.appForeground && this.windowActive ? 30 : 0)
    .border({ width: { right: 1 }, color: '#24FFFFFF' })
    .borderRadius({ topRight: 20, bottomRight: 20 })
    .clip(true)
    .shadow({ radius: 28, color: '#55000000', offsetX: 6, offsetY: 4 })
    .onHover((isHover: boolean) => {
      if (isHover) {
        this.onHoverChange(true);
      } else if (!this.switcherOpen && !this.addMode) {
        this.onHoverChange(false);
      }
    })
  }
}

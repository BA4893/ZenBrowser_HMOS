/**
 * BrowserPage - browser shell MVP (US4).
 *
 * Layout: address bar -> content area -> tab strip -> optional data panel.
 *
 * Engine integration: GeckoService is still an M0 bridge, so navigation shows
 * an explicit placeholder and surfaces the UNSUPPORTED reason. The shell is
 * fully usable for tabs, bookmarks, history, downloads, settings and private
 * mode, and writing history is hard-gated on private mode (T048).
 */

import { common, wantConstant } from '@kit.AbilityKit';
import { picker, fileIo as p1fs, fileUri } from '@kit.CoreFileKit';
import { window as p1window } from '@kit.ArkUI';
import { router } from '@kit.ArkUI';
import { webview } from '@kit.ArkWeb';
import { drm } from '@kit.DrmKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { KeyCode } from '@kit.InputKit';
import { image } from '@kit.ImageKit';
import { GeckoViewBoot } from 'gecko';
import { SavedSession, SavedTab, SessionStore } from '../service/SessionStore';
import { ZenSidebar, ZEN_SIDEBAR_WIDTH } from '../components/ZenSidebar';
import { GeckoSurface } from '../components/GeckoSurface';
import { ZenPreviewPane } from '../components/ZenPreviewPane';
import { BookmarksView } from '../views/BookmarksView';
import { HistoryView } from '../views/HistoryView';
import { DownloadsView } from '../views/DownloadsView';
import { SettingsView } from '../views/SettingsView';
import { ZenFeaturesView } from '../views/ZenFeaturesView';
import { GeckoService } from '../service/GeckoService';
import { SettingsRepository } from '../data/SettingsRepository';
import { BrowserDatabase } from '../data/BrowserDatabase';
import { LocalAccountService } from '../service/LocalAccountService';
import { TabViewModel } from '../viewmodel/TabViewModel';
import {
  Bookmark,
  DownloadRecord,
  DownloadState,
  HistoryEntry,
  LoadingState,
  TabChip,
  TabModel
} from '../model/BrowserModels';
import { WorkspaceModel, WorkspacePalette } from '../model/WorkspaceModels';
import { SavedWorkspaceState, WorkspaceStore } from '../service/WorkspaceStore';
import { EngineAvailability, SessionConfig } from '../common/GeckoTypes';
import { GeckoError, toGeckoError } from '../common/GeckoErrors';

const DOMAIN: number = 0x3205;
const TAG: string = 'BrowserPage';
const PROFILE_ID: string = 'default';
const PANEL_NONE: string = 'none';
const PANEL_BOOKMARKS: string = 'bookmarks';
const PANEL_HISTORY: string = 'history';
const PANEL_DOWNLOADS: string = 'downloads';
const PANEL_SETTINGS: string = 'settings';
const PANEL_ZEN: string = 'zen';

@Entry
@Component
struct BrowserPage {
  private lastNewTabUrl: string = '';
  private lastNewTabAt: number = 0;
  @State inputVisible: boolean = false;
  @State inputTextValue: string = '';
  @State private tabs: Array<TabChip> = [];
  @State private activeTabId: string = '';
  @State private currentUrl: string = '';
  @StorageProp('geckoUrl') @Watch('onGeckoUrlChanged') geckoUrl: string = '';
  @StorageProp('geckoSession') geckoSession: string = '';
  @StorageProp('geckoPageLoad') @Watch('onGeckoPageLoadChanged') geckoPageLoad: string = '';
  @StorageProp('geckoTitleEvent') @Watch('onGeckoTitleChanged') geckoTitleEvent: string = '';
  @State private canGoBack: boolean = false;
  @State private canGoForward: boolean = false;
  @StorageProp('geckoDownload') @Watch('onDownloadEvent') geckoDownload: string = '';
  @StorageProp('geckoFilePicker') @Watch('onFilePickerEvent') geckoFilePicker: string = '';
  @StorageProp('geckoFullscreen') @Watch('onFullscreenChanged') geckoFullscreen: boolean = false;
  @State private downloadText: string = '';
  @State private downloadVisible: boolean = false;
  @State private zoomLevel: number = 1.0;
  private zoomApplyTimer: number = -1;
  @State private findVisible: boolean = false;
  @State private findQuery: string = '';
  @State private findMatchCase: boolean = false;
  @State private fullscreenUi: boolean = false;
  @State private browserFullscreen: boolean = false;
  private fullscreenPreviousMaximized: boolean = false;
  private lastFullscreenKeyAt: number = 0;
  @State private fullscreenNoticeVisible: boolean = false;
  private fullscreenNoticeTimer: number = -1;
  private transparentCursor: image.PixelMap | undefined = undefined;
  private cursorHidden: boolean = false;
  @StorageProp('geckoProgress') @Watch('onGeckoProgressChanged') geckoProgress: number = 0;
  private progressHideTimer: number = -1;
  @State private progressDisplay: number = 0;
  private progressPending: number = 0;
  @State private progressBarVisible: boolean = false;
  private progressStallTimer: number = -1;
  private progressCooldownUntil: number = 0;
  private progressTickTimer: number = -1;
  private progressLastStopAt: number = 0;
  @StorageProp('geckoMenuSeq') @Watch('onMenuEvent') geckoMenuSeq: number = 0;
  @StorageProp('geckoMenu') geckoMenuRaw: string = '';
  @State private menuVisible: boolean = false;
  @State private menuId: number = 0;
  @State private menuRows: Array<MenuRow> = [];
  @State private menuX: number = 0;
  @State private menuY: number = 0;
  @State private contentWidth: number = 0;
  @State private suggestions: Array<string> = [];
  @State private uaMode: string = 'standard';
  @State private scrollBarVisible: boolean = false;
  @State private scrollY: number = 0;
  @State private scrollMax: number = 0;
  private scrollHideTimer: number = -1;
  private scrollPanLast: number = 0;
  @State private showSuggestions: boolean = false;
  private lastHistoryUrl: string = '';
  @State private contentHeight: number = 0;
  private menuTree: Array<MenuItem> = new Array<MenuItem>();
  private expandedMenuIds: Array<number> = new Array<number>();
  private downloadHideTimer: number = -1;
  private pendingDownloads: Map<number, DownloadEvent> = new Map<number, DownloadEvent>();
  // Per-tab URL stacks used for back/forward (the port's session-history NAPI
  // is not available at runtime, so the shell tracks navigation itself).
  private tabHistory: Map<string, Array<string>> = new Map();
  private tabHistoryIndex: Map<string, number> = new Map();
  private suppressHistoryPush: boolean = false;
  // ArkTS tabId <-> engine browserIndex (the port's sessionId). Engine browser 0
  // is created by geckoview.js at startup; new tabs start at 1.
  private engineIndexByTab: Map<string, number> = new Map();
  private tabByEngineIndex: Map<number, string> = new Map();
  private nextEngineIndex: number = 1;
  private popupOpenerByEngine: Map<number, string> = new Map<number, string>();
  private popupTabIds: Set<string> = new Set<string>();
  private popupEngineIndex: number = -1;
  private popupTabId: string = '';
  private popupOpenerEngineIndex: number = -1;
  private popupWindow: p1window.Window | undefined = undefined;
  private popupWindowOpen: boolean = false;
  private popupFinalizeInProgress: boolean = false;
  @State private popupSurfaceGeneration: number = 0;
  private arkLoginWindow: p1window.Window | undefined = undefined;
  private arkLoginWindowOpen: boolean = false;
  private arkLoginWindowId: string = '';
  private arkLoginPendingTimer: number = -1;
  // Saved multi-tab session is applied to Gecko only after the chrome window
  // has actually created its TabManager (first real title). Creating sessions
  // or loading URLs during bridge.initialize races chrome startup and was
  // silently dropped, leaving restored tabs blank on relaunch.
  private pendingRestore: SavedSession | undefined = undefined;
  private pendingRestoreIds: Array<string> = new Array<string>();
  private pendingRestoreActive: number = 0;
  private pendingRestoreTimer: number = -1;
  private restoreApplied: boolean = false;
  @StorageProp('engineUnclean') engineUnclean: boolean = false;
  @StorageProp('skipResume') skipResume: boolean = false;
  @StorageProp('debugCtxMenu') debugCtxMenu: boolean = false;
  @State private showRecoveryBanner: boolean = false;
  @State private recoveredCount: number = 0;
  @State private recoveredLastUrl: string = '';
  @State private loadError: string = '';
  private loadWatchdog: number = -1;
  private loadSettled: boolean = true;
  private saveTimer: number = -1;
  private store: SessionStore = SessionStore.instance();
  private workspaceStore: WorkspaceStore = WorkspaceStore.instance();
  private workspaceActiveTab: Map<string, string> = new Map();
  private workspaceSequence: number = 0;
  private sidebarAutoCloseTimer: number = -1;
  private sidebarHovering: boolean = false;
  @StorageProp('zenNewTabUrl') zenNewTabUrl: string = '';
  @State private workspaces: Array<WorkspaceModel> = [];
  @State private activeWorkspaceId: string = '';
  @State private compactMode: boolean = false;
  @State private sidebarOverlayOpen: boolean = false;
  @State private currentTitle: string = 'New Tab';
  @State private loading: boolean = false;
  @State private privateMode: boolean = false;
  @State private activePanel: string = PANEL_NONE;

  @State private bookmarks: Array<Bookmark> = [];
  @State private historyEntries: Array<HistoryEntry> = [];
  @State private downloadRecords: Array<DownloadRecord> = [];

  @State private javascriptEnabled: boolean = true;
  @State private imagesEnabled: boolean = true;
  @State private doNotTrack: boolean = true;
  @State private privateByDefault: boolean = false;
  @State private popupWindowsEnabled: boolean = true;
  @State private searchEngine: string = 'Bing';
  @State private dataActionStatus: string = '';
  @State private drmProbeStatus: string = '';
  @State private zenPaneMode: string = 'none';
  @State private zenPaneUrl: string = '';
  @State private zenModsCss: string = '';
  @State private themeMode: string = 'dark';
  @State private accentColor: string = '#E7C59A';
  @State private addressFocusNonce: number = 0;

  @State private accountName: string = '';
  @State private engineLabel: string = 'Initializing native bridge…';
  @State @Watch('onStatusMessageChanged') private statusMessage: string = '';
  private statusHideTimer: number = -1;
  @State private engineRenderReady: boolean = false;
  @StorageProp('zenWindowVisible') private windowVisible: boolean = true;
  @StorageProp('zenAppForeground') private appForeground: boolean = true;
  @StorageProp('zenWindowActive') private windowActive: boolean = true;
  @StorageProp('zenTitleButtonTop') private titleButtonTop: number = 0;
  @StorageProp('zenTitleButtonHeight') private titleButtonHeight: number = 0;

  private viewModel: TabViewModel = new TabViewModel();
  private settings: SettingsRepository = new SettingsRepository();
  private database: BrowserDatabase = new BrowserDatabase();
  private accountService: LocalAccountService = new LocalAccountService();
  private gecko: GeckoService = GeckoService.getInstance();
  private contextRef: common.UIAbilityContext | undefined = undefined;

  aboutToAppear(): void {
    this.viewModel.onChange = () => {
      this.syncTabs();
    };
    this.bootstrap();
    this.prepareTransparentCursor();
  }

  aboutToDisappear(): void {
    this.clearSidebarAutoCloseTimer();
    this.restoreFullscreenCursor();
    this.clearFullscreenNoticeTimer();
    if (this.zoomApplyTimer >= 0) {
      clearTimeout(this.zoomApplyTimer);
      this.zoomApplyTimer = -1;
    }
    this.gecko.release();
  }

  // -------------------- Zen workspaces / compact sidebar --------------------

  /**
   * The Gecko engine renders a local start page (file://.../zen-newtab.html) so
   * about:newtab stays fast and fully offline. These two helpers keep that
   * implementation detail out of the tab/session model.
   */
  private resolveEngineUrl(url: string): string {
    if (url === 'about:newtab' || url === 'about:home') {
      return this.zenNewTabUrl.length > 0 ? this.zenNewTabUrl : 'https://example.org/';
    }
    return url;
  }

  private normalizeEngineUrl(url: string): string {
    if (url === 'about:newtab' || url === 'about:home') {
      return 'about:newtab';
    }
    if (this.zenNewTabUrl.length > 0 && url === this.zenNewTabUrl) {
      return 'about:newtab';
    }
    if (url.endsWith('/zen-newtab.html')) {
      return 'about:newtab';
    }
    return url;
  }

  private hasWorkspace(workspaceId: string): boolean {
    for (let index = 0; index < this.workspaces.length; index++) {
      if (this.workspaces[index].id === workspaceId) {
        return true;
      }
    }
    return false;
  }

  private loadWorkspaces(): void {
    let changed: boolean = false;
    const state: SavedWorkspaceState | undefined = this.workspaceStore.load();
    if (state !== undefined) {
      this.workspaces = state.workspaces;
      this.activeWorkspaceId = state.activeWorkspaceId;
    }
    if (this.workspaces.length === 0) {
      const initial: Array<WorkspaceModel> = [];
      initial.push(WorkspaceModel.create(`ws_${Date.now()}`, 'Personal', WorkspacePalette.colorAt(0)));
      this.workspaces = initial;
      this.activeWorkspaceId = initial[0].id;
      changed = true;
    }
    // Migrate the default workspace name saved by earlier Chinese builds.
    let renamedDefault: boolean = false;
    const migrated: Array<WorkspaceModel> = [];
    for (let index = 0; index < this.workspaces.length; index++) {
      const item: WorkspaceModel = this.workspaces[index];
      if (item.name === '个人') {
        migrated.push(WorkspaceModel.create(item.id, 'Personal', item.color));
        renamedDefault = true;
      } else {
        migrated.push(item);
      }
    }
    if (renamedDefault) {
      this.workspaces = migrated;
      changed = true;
    }
    if (!this.hasWorkspace(this.activeWorkspaceId)) {
      this.activeWorkspaceId = this.workspaces[0].id;
      changed = true;
    }
    if (changed) {
      this.persistWorkspaces();
    }
  }

  private persistWorkspaces(): void {
    this.workspaceStore.save(this.workspaces, this.activeWorkspaceId);
  }

  private clearSidebarAutoCloseTimer(): void {
    if (this.sidebarAutoCloseTimer >= 0) {
      clearTimeout(this.sidebarAutoCloseTimer);
      this.sidebarAutoCloseTimer = -1;
    }
  }

  private openSidebarOverlay(): void {
    if (!this.compactMode || this.fullscreenUi) {
      return;
    }
    this.clearSidebarAutoCloseTimer();
    animateTo({ duration: 220, curve: Curve.EaseOut }, () => {
      this.sidebarOverlayOpen = true;
    });
  }

  private closeSidebarOverlay(): void {
    this.clearSidebarAutoCloseTimer();
    animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
      this.sidebarOverlayOpen = false;
      this.sidebarHovering = false;
    });
  }

  private onSidebarHoverChange(hovering: boolean): void {
    if (!this.compactMode) {
      return;
    }
    if (hovering) {
      this.sidebarHovering = true;
      this.clearSidebarAutoCloseTimer();
      return;
    }
    this.sidebarHovering = false;
    this.clearSidebarAutoCloseTimer();
    // Give the pointer time to move from the edge strip into the overlay.
    this.sidebarAutoCloseTimer = setTimeout(() => {
      this.sidebarAutoCloseTimer = -1;
      if (this.compactMode && this.sidebarOverlayOpen && !this.sidebarHovering) {
        animateTo({ duration: 200, curve: Curve.EaseOut }, () => {
          this.sidebarOverlayOpen = false;
        });
      }
    }, 450);
  }

  private toggleCompactMode(): void {
    if (this.fullscreenUi) {
      return;
    }
    animateTo({ duration: 280, curve: Curve.EaseOut }, () => {
      this.compactMode = !this.compactMode;
      this.sidebarOverlayOpen = false;
      this.sidebarHovering = false;
      this.showSuggestions = false;
    });
    this.clearSidebarAutoCloseTimer();
    this.settings.setZenCompact(this.compactMode).catch((error: Object) => {
      hilog.warn(DOMAIN, TAG, 'compact mode persist failed');
    });
    this.statusMessage = this.compactMode ?
      'Compact mode on. Move the pointer to the left edge of the window, or tap the Zen mark in the top-left corner, to bring the sidebar back.' :
      'Compact mode off.';
  }

  /**
   * Creates the engine session for a tab that was created by the view model
   * (for example when closing the last tab of a workspace auto-created one),
   * or simply switches to the already-bound browser of the active tab.
   */
  private ensureActiveEngine(): void {
    const active: TabModel | undefined = this.viewModel.getActiveTab();
    if (active === undefined) {
      return;
    }
    const engineIndex: number | undefined = this.engineIndexOfTab(active.id);
    if (engineIndex === undefined) {
      const createdIndex: number = this.nextEngineIndex++;
      this.bindEngineSession(active.id, createdIndex);
      try {
        GeckoViewBoot.createSession(createdIndex, this.resolveEngineUrl(active.url));
        GeckoViewBoot.switchToSession(createdIndex);
        this.pushHistory(active.id, active.url);
        this.repaintSoon();
        if (this.engineRenderReady) {
          this.startLoadWatchdog();
        }
      } catch (error) {
        this.engineIndexByTab.delete(active.id);
        this.tabByEngineIndex.delete(createdIndex);
        hilog.warn(DOMAIN, TAG, 'new engine session failed: %{public}s', JSON.stringify(error));
      }
      return;
    }
    try {
      GeckoViewBoot.switchToSession(engineIndex);
      this.repaintSoon();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'switch engine session failed: %{public}s', JSON.stringify(error));
    }
  }

  private selectTabById(tabId: string): void {
    this.viewModel.activateTab(tabId);
    const active: TabModel | undefined = this.viewModel.getActiveTab();
    if (active !== undefined) {
      this.workspaceActiveTab.set(active.workspaceId, active.id);
    }
    this.ensureActiveEngine();
    this.dismissKeyboard();
    this.syncTabs();
  }

  private openNewTabInWorkspace(workspaceId: string): void {
    const targetWorkspace: string = workspaceId.length > 0 ? workspaceId : this.activeWorkspaceId;
    const created: TabModel = this.viewModel.createTab(TabViewModel.newTabUrl(), targetWorkspace);
    this.workspaceActiveTab.set(targetWorkspace, created.id);
    this.activeWorkspaceId = targetWorkspace;
    this.ensureActiveEngine();
    this.viewModel.markLoaded(created.id, 'Zen Start Page');
    this.dismissKeyboard();
    this.syncTabs();
  }

  private closeBrowserTab(tabId: string): void {
    const engineIndex: number | undefined = this.engineIndexOfTab(tabId);
    this.viewModel.closeTab(tabId);
    if (engineIndex !== undefined) {
      try {
        GeckoViewBoot.closeSession(engineIndex);
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'close engine session failed: %{public}s', JSON.stringify(error));
      }
      this.engineIndexByTab.delete(tabId);
      this.tabByEngineIndex.delete(engineIndex);
    }
    this.tabHistory.delete(tabId);
    this.tabHistoryIndex.delete(tabId);
    this.dismissKeyboard();
    this.ensureActiveEngine();
    this.syncTabs();
  }

  private switchWorkspace(workspaceId: string): void {
    if (workspaceId.length === 0 || !this.hasWorkspace(workspaceId) ||
      workspaceId === this.activeWorkspaceId) {
      return;
    }
    const current: TabModel | undefined = this.viewModel.getActiveTab();
    if (current !== undefined) {
      this.workspaceActiveTab.set(current.workspaceId, current.id);
    }
    this.activeWorkspaceId = workspaceId;
    this.viewModel.setActiveWorkspaceId(workspaceId);
    const candidates: Array<TabModel> = this.viewModel.getTabsInWorkspace(workspaceId);
    if (candidates.length === 0) {
      this.persistWorkspaces();
      this.openNewTabInWorkspace(workspaceId);
      return;
    }
    let target: TabModel = candidates[candidates.length - 1];
    const remembered: string | undefined = this.workspaceActiveTab.get(workspaceId);
    if (remembered !== undefined) {
      for (let index = 0; index < candidates.length; index++) {
        if (candidates[index].id === remembered) {
          target = candidates[index];
        }
      }
    }
    this.viewModel.activateTab(target.id);
    this.activeWorkspaceId = workspaceId;
    this.ensureActiveEngine();
    this.workspaceActiveTab.set(workspaceId, target.id);
    this.dismissKeyboard();
    this.persistWorkspaces();
    this.syncTabs();
  }

  private createWorkspace(name: string): void {
    const trimmed: string = name.trim();
    if (trimmed.length === 0) {
      return;
    }
    this.workspaceSequence += 1;
    const workspaceId: string = `ws_${Date.now()}_${this.workspaceSequence}`;
    const workspace: WorkspaceModel = WorkspaceModel.create(workspaceId, trimmed,
      WorkspacePalette.colorAt(this.workspaces.length));
    const current: TabModel | undefined = this.viewModel.getActiveTab();
    if (current !== undefined) {
      this.workspaceActiveTab.set(current.workspaceId, current.id);
    }
    const next: Array<WorkspaceModel> = this.workspaces.slice();
    next.push(workspace);
    this.workspaces = next;
    this.activeWorkspaceId = workspaceId;
    this.viewModel.setActiveWorkspaceId(workspaceId);
    this.persistWorkspaces();
    this.openNewTabInWorkspace(workspaceId);
  }

  private recoveryBannerText(): string {
    const noun: string = this.recoveredCount === 1 ? 'tab' : 'tabs';
    const lastUrl: string = this.recoveredLastUrl.length > 40 ?
      this.recoveredLastUrl.substring(0, 40) + '…' : this.recoveredLastUrl;
    const suffix: string = lastUrl.length > 0 ? ` (last: ${lastUrl})` : '';
    return `Recovered ${this.recoveredCount} ${noun} after an unexpected exit${suffix}`;
  }

  // -------------------- P1: downloads / picker / fullscreen / find / zoom ----
  private onDownloadEvent(): void {
    if (this.geckoDownload.length === 0) {
      return;
    }
    try {
      const event: DownloadEvent = JSON.parse(this.geckoDownload) as DownloadEvent;
      const tracked: DownloadEvent = this.trackDownloadEvent(event);
      let text: string = '';
      if (event.type === 'start') {
        text = `Download started: ${tracked.filename !== undefined ? tracked.filename : tracked.url}`;
      } else if (event.type === 'progress') {
        const total: number = tracked.totalBytes !== undefined ? tracked.totalBytes : 0;
        const got: number = tracked.receivedBytes !== undefined ? tracked.receivedBytes : 0;
        const pct: number = total > 0 ? Math.round(got * 100 / total) : 0;
        text = `Downloading: ${pct}%`;
      } else if (event.type === 'complete') {
        text = `Download complete: ${tracked.path}`;
        this.recordDownload(tracked, DownloadState.COMPLETED);
        this.pendingDownloads.delete(event.id);
      } else if (event.type === 'failed') {
        text = `Download failed: ${tracked.errorCode !== undefined ? tracked.errorCode : 'unknown'}`;
        this.recordDownload(tracked, DownloadState.FAILED);
        this.pendingDownloads.delete(event.id);
      } else {
        return;
      }
      hilog.info(DOMAIN, TAG, 'download event: %{public}s', text);
      this.downloadText = text;
      this.downloadVisible = true;
      if (this.downloadHideTimer >= 0) {
        clearTimeout(this.downloadHideTimer);
      }
      if (event.type === 'complete' || event.type === 'failed') {
        this.downloadHideTimer = setTimeout(() => {
          this.downloadVisible = false;
        }, 5000);
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'download event parse failed: %{public}s', JSON.stringify(error));
    }
  }

  /** Merges start/progress/complete events by id: the native complete event
   *  only carries id+path, so filename/size must be remembered from start
   *  and progress to show a useful record in the downloads panel. */
  private trackDownloadEvent(event: DownloadEvent): DownloadEvent {
    let tracked: DownloadEvent | undefined = this.pendingDownloads.get(event.id);
    if (tracked === undefined) {
      tracked = event;
      this.pendingDownloads.set(event.id, tracked);
    } else {
      if (event.type !== undefined) { tracked.type = event.type; }
      if (event.url !== undefined) { tracked.url = event.url; }
      if (event.filename !== undefined) { tracked.filename = event.filename; }
      if (event.totalBytes !== undefined) { tracked.totalBytes = event.totalBytes; }
      if (event.receivedBytes !== undefined) { tracked.receivedBytes = event.receivedBytes; }
      if (event.path !== undefined) { tracked.path = event.path; }
      if (event.errorCode !== undefined) { tracked.errorCode = event.errorCode; }
    }
    return tracked;
  }

  private recordDownload(event: DownloadEvent, state: DownloadState): void {
    if (this.privateMode || this.viewModel.isPrivateMode()) {
      return;
    }
    try {
      const record = new DownloadRecord();
      record.id = `dl_${event.id}_${Date.now()}`;
      record.profileId = PROFILE_ID;
      record.url = event.url !== undefined ? event.url : '';
      record.fileName = event.filename !== undefined ? event.filename : '';
      record.totalBytes = event.totalBytes !== undefined ? event.totalBytes : 0;
      record.receivedBytes = event.receivedBytes !== undefined ? event.receivedBytes : record.totalBytes;
      record.state = state;
      record.localPath = event.path !== undefined ? event.path : '';
      record.createdAt = Date.now();
      this.database.upsertDownload(record).then(() => {
        this.refreshPanels();
      }).catch((error: Object) => {
        hilog.warn(DOMAIN, TAG, 'download record failed');
      });
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'recordDownload failed: %{public}s', JSON.stringify(error));
    }
  }

  private onFilePickerEvent(): void {
    if (this.geckoFilePicker.length === 0) {
      return;
    }
    try {
      hilog.info(DOMAIN, TAG, 'file picker request: %{public}s', this.geckoFilePicker);
      const wrapper: PickerEvent = JSON.parse(this.geckoFilePicker) as PickerEvent;
      const req: PickerRequest = JSON.parse(wrapper.req) as PickerRequest;
      this.openFilePicker(wrapper.id, req);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'file picker parse failed: %{public}s', JSON.stringify(error));
    }
  }

  private async openFilePicker(callbackId: number, req: PickerRequest): Promise<void> {
    if (this.contextRef === undefined) {
      GeckoViewBoot.resolveFilePicker(callbackId, 1, '');
      return;
    }
    try {
      hilog.info(DOMAIN, TAG, 'opening system picker mode=%{public}s', req.mode);
      const documentPicker = new picker.DocumentViewPicker(this.contextRef);
      const options = new picker.DocumentSelectOptions();
      options.maxSelectNumber = req.mode === 'multiple' ? 10 : 1;
      if (req.suffixes !== undefined && req.suffixes.length > 0) {
        options.fileSuffixFilters = req.suffixes;
      }
      const uris: Array<string> = await documentPicker.select(options);
      hilog.info(DOMAIN, TAG, 'picker returned %{public}d uris', uris === undefined ? 0 : uris.length);
      if (uris === undefined || uris.length === 0) {
        GeckoViewBoot.resolveFilePicker(callbackId, 1, '');
        return;
      }
      const paths: Array<string> = new Array<string>();
      for (let i = 0; i < uris.length; i++) {
        // Picker grants a file://docs/... URI; copy it into the sandbox so
        // Gecko can InitWithNativePath on a real absolute path.
        const srcFd = p1fs.openSync(uris[i], p1fs.OpenMode.READ_ONLY);
        const base: string = uris[i].substring(uris[i].lastIndexOf('/') + 1);
        const dst: string = `${this.contextRef.cacheDir}/picked_${Date.now()}_${i}_${base}`;
        p1fs.copyFileSync(srcFd.fd, dst);
        p1fs.closeSync(srcFd);
        paths.push(dst);
      }
      if (req.mode === 'multiple') {
        GeckoViewBoot.resolveFilePicker(callbackId, 0, JSON.stringify(paths));
      } else {
        GeckoViewBoot.resolveFilePicker(callbackId, 0, paths[0]);
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'openFilePicker failed/cancelled: %{public}s', JSON.stringify(error));
      GeckoViewBoot.resolveFilePicker(callbackId, 1, '');
    }
  }

  private onFullscreenChanged(): void {
    this.syncFullscreenState();
  }

  /**
   * One fullscreen state for two inputs: a web page's Fullscreen API request
   * (geckoFullscreen) and the browser's own F11 toggle (browserFullscreen).
   * Window chrome is hidden whenever either source is active.
   */
  private syncFullscreenState(): void {
    const next: boolean = this.geckoFullscreen || this.browserFullscreen;
    if (next === this.fullscreenUi) {
      return;
    }
    this.fullscreenUi = next;
    if (next) {
      this.clearSidebarAutoCloseTimer();
      this.sidebarOverlayOpen = false;
      this.sidebarHovering = false;
      this.showSuggestions = false;
      this.activePanel = PANEL_NONE;
      this.findVisible = false;
      this.inputVisible = false;
      if (this.menuVisible) {
        this.closeMenu(true);
      }
      this.showFullscreenNotice();
    } else {
      this.clearFullscreenNoticeTimer();
      this.fullscreenNoticeVisible = false;
      this.restoreFullscreenCursor();
    }
    this.applyFullscreenWindow(next);
  }

  private clearFullscreenNoticeTimer(): void {
    if (this.fullscreenNoticeTimer >= 0) {
      clearTimeout(this.fullscreenNoticeTimer);
      this.fullscreenNoticeTimer = -1;
    }
  }

  private async prepareTransparentCursor(): Promise<void> {
    try {
      const pixels: ArrayBuffer = new ArrayBuffer(16 * 16 * 4);
      const options: image.InitializationOptions = {
        editable: true,
        pixelFormat: image.PixelMapFormat.RGBA_8888,
        size: { width: 16, height: 16 }
      };
      this.transparentCursor = await image.createPixelMap(pixels, options);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'transparent cursor creation failed');
    }
  }

  private hideFullscreenCursor(): void {
    if (!this.fullscreenUi || this.cursorHidden || this.transparentCursor === undefined) {
      return;
    }
    try {
      this.getUIContext().getCursorController().setCustomCursor(this.transparentCursor, 0, 0);
      this.cursorHidden = true;
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'cursor hide failed: %{public}s', JSON.stringify(error));
    }
  }

  private restoreFullscreenCursor(): void {
    if (!this.cursorHidden) {
      return;
    }
    this.cursorHidden = false;
    try {
      this.getUIContext().getCursorController().restoreDefault();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'cursor restore failed: %{public}s', JSON.stringify(error));
    }
  }

  /** Show the exit hint briefly; mouse movement during fullscreen re-arms it. */
  private showFullscreenNotice(): void {
    if (!this.fullscreenUi) {
      return;
    }
    this.restoreFullscreenCursor();
    if (!this.fullscreenNoticeVisible) {
      this.fullscreenNoticeVisible = true;
    }
    this.clearFullscreenNoticeTimer();
    this.fullscreenNoticeTimer = setTimeout(() => {
      this.fullscreenNoticeTimer = -1;
      this.fullscreenNoticeVisible = false;
      this.hideFullscreenCursor();
    }, 2600);
  }

  /**
   * Hide the framework title bar/frame but, outside fullscreen, keep the native
   * maximize/minimize/close buttons on the right. No in-app window bar is added;
   * the title-button rectangle is published only to reserve layout space.
   */
  private applyBorderlessWindowChrome(win: p1window.Window, showTitleButtons: boolean): void {
    try {
      win.setWindowDecorVisible(false);
      win.setWindowTitleButtonVisible(showTitleButtons, showTitleButtons, showTitleButtons);
      if (showTitleButtons) {
        const rect = win.getTitleButtonRect();
        AppStorage.setOrCreate('zenTitleButtonTop', rect.top);
        AppStorage.setOrCreate('zenTitleButtonHeight', rect.height);
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'borderless window chrome failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * On 2in1 devices, layout fullscreen alone does not hide the title bar or
   * dock. Use the immersive maximize presentation and remember whether the
   * window was maximized before entering so exiting restores the prior state.
   */
  private applyFullscreenWindow(fullscreen: boolean): void {
    if (this.contextRef === undefined) {
      return;
    }
    try {
      p1window.getLastWindow(this.contextRef).then((win: p1window.Window) => {
        try {
          if (fullscreen) {
            try {
              const status: p1window.WindowStatusType = win.getWindowStatus();
              this.fullscreenPreviousMaximized = status === p1window.WindowStatusType.MAXIMIZE;
            } catch (statusError) {
              this.fullscreenPreviousMaximized = false;
            }
            this.applyBorderlessWindowChrome(win, false);
            win.setWindowLayoutFullScreen(true).catch((error: Object) => {
              hilog.warn(DOMAIN, TAG, 'setWindowLayoutFullScreen(true) failed');
            });
            win.setWindowSystemBarEnable([]).catch((error: Object) => {
              hilog.warn(DOMAIN, TAG, 'setWindowSystemBarEnable([]) failed');
            });
            win.maximize(p1window.MaximizePresentation.ENTER_IMMERSIVE_DISABLE_TITLE_AND_DOCK_HOVER)
              .catch((error: Object) => {
                hilog.warn(DOMAIN, TAG, 'fullscreen maximize failed: %{public}s', JSON.stringify(error));
              });
          } else {
            this.applyBorderlessWindowChrome(win, true);
            win.setWindowLayoutFullScreen(true).catch((error: Object) => {
              hilog.warn(DOMAIN, TAG, 'restore full-screen layout failed');
            });
            win.setWindowSystemBarEnable(['status', 'navigation']).catch((error: Object) => {
              hilog.warn(DOMAIN, TAG, 'setWindowSystemBarEnable failed');
            });
            win.setWindowSystemBarProperties({
              statusBarColor: '#00000000',
              navigationBarColor: '#00000000',
              statusBarContentColor: '#FFFFFF',
              navigationBarContentColor: '#FFFFFF'
            }).catch((error: Object) => {
              hilog.warn(DOMAIN, TAG, 'restore transparent system bars failed');
            });
            win.recover().then(() => {
              this.applyBorderlessWindowChrome(win, true);
              if (this.fullscreenPreviousMaximized) {
                win.maximize(p1window.MaximizePresentation.EXIT_IMMERSIVE).then(() => {
                  this.applyBorderlessWindowChrome(win, true);
                }).catch((error: Object) => {
                  hilog.warn(DOMAIN, TAG, 'restore maximize failed');
                });
              }
            }).catch((recoverError: Object) => {
              // The window may already be floating. Restore a previous
              // maximized state if one was recorded before fullscreen entry.
              if (this.fullscreenPreviousMaximized) {
                win.maximize(p1window.MaximizePresentation.EXIT_IMMERSIVE).then(() => {
                  this.applyBorderlessWindowChrome(win, true);
                }).catch((error: Object) => {
                  hilog.warn(DOMAIN, TAG, 'restore maximize failed');
                });
              }
            });
          }
        } catch (windowError) {
          hilog.warn(DOMAIN, TAG, 'fullscreen window call failed: %{public}s', JSON.stringify(windowError));
        }
      }).catch((error: Object) => {
        hilog.warn(DOMAIN, TAG, 'fullscreen apply failed');
      });
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'fullscreen failed: %{public}s', JSON.stringify(error));
    }
  }

  private toggleFullscreenFromKey(): void {
    const now: number = Date.now();
    const elapsed: number = now - this.lastFullscreenKeyAt;
    // Update on every F11-down event so auto-repeat does not bounce in and out.
    this.lastFullscreenKeyAt = now;
    if (elapsed < 300) {
      return;
    }
    if (this.fullscreenUi) {
      this.exitFullscreen();
      return;
    }
    this.browserFullscreen = true;
    this.syncFullscreenState();
  }

  private exitFullscreen(): void {
    this.browserFullscreen = false;
    if (this.geckoFullscreen) {
      try {
        GeckoViewBoot.exitFullscreen();
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'exit content fullscreen failed: %{public}s', JSON.stringify(error));
      }
    }
    // If web content was fullscreen, the Gecko callback finishes the exit.
    this.syncFullscreenState();
  }

  private isDrmSiteUrl(url: string): boolean {
    const lower: string = url.toLowerCase();
    const domains: Array<string> = ['netflix.com', 'disneyplus.com', 'primevideo.com', 'amazon.com',
      'max.com', 'hbomax.com', 'tv.apple.com', 'music.apple.com', 'spotify.com', 'hulu.com'];
    for (let index = 0; index < domains.length; index++) {
      if (lower.indexOf(domains[index]) >= 0) {
        return true;
      }
    }
    return false;
  }

  /** Opens the AppFactory Buy Me a Coffee page in a dedicated ArkWeb view. */
  private openAppFactoryDonate(): void {
    this.activePanel = PANEL_NONE;
    const options: router.RouterOptions = { url: 'pages/DonatePage' };
    try {
      this.getUIContext().getRouter().pushUrl(options);
    } catch (error) {
      this.statusMessage = 'Could not open the AppFactory support page.';
    }
  }

  private openWidevinePlayer(): void {
    this.activePanel = PANEL_NONE;
    const options: router.RouterOptions = { url: 'pages/WidevinePlayerPage' };
    try {
      this.getUIContext().getRouter().pushUrl(options);
    } catch (error) {
      this.statusMessage = 'Could not open the native Widevine player.';
    }
  }

  private runShortcut(command: string): void {
    if (command === 'newTab') {
      this.openNewTabInWorkspace(this.activeWorkspaceId);
    } else if (command === 'closeTab') {
      if (this.activeTabId.length > 0) {
        this.closeBrowserTab(this.activeTabId);
      }
    } else if (command === 'reload') {
      this.reload();
    } else if (command === 'find') {
      this.findVisible = !this.findVisible;
    } else if (command === 'bookmark') {
      this.addCurrentBookmark();
    } else if (command === 'focusAddress') {
      this.focusAddressBar();
    }
  }

  private cycleTab(step: number): void {
    const ids: Array<string> = new Array<string>();
    for (let index = 0; index < this.tabs.length; index++) {
      if (this.tabs[index].workspaceId === this.activeWorkspaceId) {
        ids.push(this.tabs[index].id);
      }
    }
    if (ids.length < 2) {
      return;
    }
    let current: number = ids.indexOf(this.activeTabId);
    if (current < 0) {
      current = 0;
    }
    const next: number = (current + step + ids.length) % ids.length;
    this.selectTabById(ids[next]);
  }

  private focusAddressBar(): void {
    if (this.fullscreenUi) {
      this.exitFullscreen();
    }
    if (this.compactMode) {
      this.openSidebarOverlay();
    }
    setTimeout(() => {
      this.addressFocusNonce += 1;
    }, (this.compactMode || this.fullscreenUi) ? 260 : 40);
  }

  private handleGlobalKeyEvent(event: KeyEvent): boolean {
    if (event.keyCode === KeyCode.KEYCODE_F11) {
      if (event.type === KeyType.Down) {
        this.toggleFullscreenFromKey();
      }
      return true;
    }
    if (event.type !== KeyType.Down) {
      return false;
    }
    let ctrl: boolean = false;
    let shift: boolean = false;
    try {
      if (event.getModifierKeyState !== undefined) {
        ctrl = event.getModifierKeyState(['Ctrl']);
        shift = event.getModifierKeyState(['Shift']);
      }
    } catch (error) {
    }
    if (!ctrl) {
      return false;
    }
    if (event.keyCode === KeyCode.KEYCODE_T) {
      this.runShortcut('newTab');
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_L) {
      this.runShortcut('focusAddress');
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_W) {
      this.runShortcut('closeTab');
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_R) {
      this.reload();
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_F) {
      this.runShortcut('find');
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_D) {
      this.runShortcut('bookmark');
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_H) {
      this.openPanel(PANEL_HISTORY);
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_J) {
      this.openPanel(PANEL_DOWNLOADS);
      return true;
    }
    if (event.keyCode === KeyCode.KEYCODE_TAB) {
      this.cycleTab(shift ? -1 : 1);
      return true;
    }
    return false;
  }

  private glassActive(): boolean {
    return this.windowVisible && this.appForeground && this.windowActive;
  }

  private onStatusMessageChanged(): void {
    if (this.statusHideTimer >= 0) {
      clearTimeout(this.statusHideTimer);
      this.statusHideTimer = -1;
    }
    if (this.statusMessage.length > 0) {
      this.statusHideTimer = setTimeout(() => {
        this.statusMessage = '';
        this.statusHideTimer = -1;
      }, 3000);
    }
  }

  private applyUserAgent(): void {
    const overrideMode: string = AppStorage.get<string>('uaOverride') ?? '';
    let mode: string = overrideMode.length > 0 ? overrideMode : this.uaMode;
    if (mode === 'harmony') {
      mode = 'desktop';
    } else if (mode === 'windows') {
      mode = 'desktop';
    }
    let ua: string = '';
    if (mode === 'chrome') {
      ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';
    } else if (mode === 'mobile') {
      ua = 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
    } else {
      // Desktop UA by default so sites such as bilibili serve the PC layout
      // (their mobile UA branch redirects search to m.bilibili.com).
      ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:142.0) Gecko/20100101 Firefox/142.0';
    }
    try {
      GeckoViewBoot.setCharPref('general.useragent.override', ua);
      hilog.info(DOMAIN, TAG, 'ua applied mode=%{public}s', this.uaMode);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'ua apply failed');
    }
  }

  private setUaMode(mode: string): void {
    this.uaMode = mode;
    this.settings.setUserAgentMode(mode).catch((error: Object) => {
      hilog.warn(DOMAIN, TAG, 'ua persist failed');
    });
    this.applyUserAgent();
  }

  private onMenuEvent(): void {
    if (this.geckoMenuRaw.length === 0) {
      return;
    }
    try {
      const payload: MenuPayload = JSON.parse(this.geckoMenuRaw) as MenuPayload;
      if (payload === undefined || payload.items === undefined || payload.items.length === 0) {
        return;
      }
      this.menuTree = this.localizeMenuItems(payload.items);
      this.expandedMenuIds = new Array<number>();
      this.rebuildMenuRows();
      if (this.menuRows.length === 0) {
        return;
      }
      this.menuId = payload.menuId;
      const ax: number = payload.anchor !== undefined ? payload.anchor.x : 0;
      const ay: number = payload.anchor !== undefined ? payload.anchor.y : 0;
      const ah: number = payload.anchor !== undefined ? payload.anchor.h : 0;
      // Port delivers anchor in device px (CSS px * 3 in this chrome doc);
      // ArkUI positions are vp, and CSS px ~= vp here, so divide by 3.
      let x: number = Math.max(8, Math.floor(ax / 3));
      let y: number = Math.max(8, Math.floor((ay + ah) / 3));
      const menuWidth: number = 260;
      const menuHeight: number = Math.min(420, this.menuRows.length * 36 + 12);
      if (this.contentWidth > 0 && x + menuWidth > this.contentWidth - 8) {
        x = Math.max(8, this.contentWidth - menuWidth - 8);
      }
      if (this.contentHeight > 0 && y + menuHeight > this.contentHeight - 8) {
        y = Math.max(8, y - menuHeight - 8);
      }
      this.menuX = x;
      this.menuY = y;
      this.menuVisible = true;
      hilog.info(DOMAIN, TAG, 'menu shown id=%{public}d rows=%{public}d', this.menuId, this.menuRows.length);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'menu parse failed: %{public}s', JSON.stringify(error));
    }
  }

  private flattenMenu(items: Array<MenuItem>, depth: number, out: Array<MenuRow>): void {
    for (let i = 0; i < items.length; i++) {
      const item: MenuItem = items[i];
      if (item.hidden) {
        continue;
      }
      const row = new MenuRow();
      row.kind = item.kind;
      row.id = item.id;
      row.label = item.label;
      row.accel = item.accel;
      row.disabled = item.disabled;
      row.checked = item.checked;
      row.depth = depth;
      row.hasChildren = item.items !== undefined && item.items.length > 0;
      row.expanded = this.expandedMenuIds.indexOf(item.id) >= 0;
      out.push(row);
      if (row.hasChildren && row.expanded && depth < 3) {
        this.flattenMenu(item.items as Array<MenuItem>, depth + 1, out);
      }
    }
  }

  /**
   * The OHOS Gecko embedder builds its page context menu in geckoview.js with
   * hard-coded Chinese labels. Keep those strings out of the English shell by
   * translating labels before the overlay renders them; commands are still
   * resolved by the engine item id, so only presentation changes.
   */
  private localizedMenuLabel(label: string): string {
    switch (label) {
      case '在新标签页打开链接':
        return 'Open link in new tab';
      case '复制链接地址':
        return 'Copy link address';
      case '保存图片':
        return 'Save image';
      case '复制图片地址':
        return 'Copy image address';
      case '复制选中文本':
        return 'Copy selected text';
      case '刷新页面':
        return 'Reload page';
      case '后退':
        return 'Back';
      case '前进':
        return 'Forward';
      case '更多':
        return 'More';
      case '复制页面地址':
        return 'Copy page address';
      case '复制页面标题':
        return 'Copy page title';
      case '新标签页':
        return 'New Tab';
      case '确定':
        return 'OK';
      default:
        return label;
    }
  }

  private localizeMenuItems(items: Array<MenuItem>): Array<MenuItem> {
    for (let index = 0; index < items.length; index++) {
      const item: MenuItem = items[index];
      item.label = this.localizedMenuLabel(item.label);
      if (item.items !== undefined && item.items.length > 0) {
        item.items = this.localizeMenuItems(item.items as Array<MenuItem>);
      }
    }
    return items;
  }

  private rebuildMenuRows(): void {
    const rows: Array<MenuRow> = new Array<MenuRow>();
    this.flattenMenu(this.menuTree, 0, rows);
    this.menuRows = rows;
  }

  /** Expands/collapses a submenu row (port renders submenus flat). */
  private toggleMenuRow(row: MenuRow): void {
    const index: number = this.expandedMenuIds.indexOf(row.id);
    if (index >= 0) {
      this.expandedMenuIds.splice(index, 1);
    } else {
      this.expandedMenuIds.push(row.id);
    }
    this.rebuildMenuRows();
  }

  private tapMenuRow(row: MenuRow): void {
    if (row.disabled || row.kind === 'separator' || row.id === 0) {
      return;
    }
    if (row.hasChildren) {
      this.toggleMenuRow(row);
      return;
    }
    GeckoViewBoot.resolveMenuCommand(this.menuId, row.id, 0);
    this.menuVisible = false;
  }

  private closeMenu(sendToGecko: boolean): void {
    if (sendToGecko) {
      GeckoViewBoot.closeNativeMenu(this.menuId);
    }
    this.menuVisible = false;
  }

  private zoomBy(delta: number): void {
    this.setZoomLevel(this.zoomLevel + delta);
  }

  private setZoomLevel(zoom: number): void {
    const clamped: number = Math.min(3.0, Math.max(0.5, zoom));
    if (Math.abs(clamped - this.zoomLevel) < 0.0005) {
      return;
    }
    this.zoomLevel = clamped;
    if (this.zoomApplyTimer < 0) {
      // Pinch updates can arrive faster than Gecko can re-layout. Apply only
      // the latest level once per frame; the trailing timer guarantees the
      // final pinch value is committed.
      this.zoomApplyTimer = setTimeout(() => {
        this.zoomApplyTimer = -1;
        try {
          GeckoViewBoot.setFullZoom(this.zoomLevel);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'setFullZoom failed: %{public}s', JSON.stringify(error));
        }
      }, 16);
    }
  }

  private findNext(backward: boolean): void {
    if (this.findQuery.length === 0) {
      return;
    }
    GeckoViewBoot.findInPage(this.findQuery, backward, this.findMatchCase);
  }

  private async bootstrap(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    this.contextRef = context;

    try {
      await this.database.init(context);
    } catch (error) {
      this.statusMessage = `Database initialization failed: ${JSON.stringify(error)}`;
      hilog.error(DOMAIN, TAG, 'database init failed');
    }

    try {
      this.settings.init(context);
      this.javascriptEnabled = this.settings.isJavascriptEnabled();
      this.imagesEnabled = this.settings.areImagesEnabled();
      this.doNotTrack = this.settings.isDoNotTrackEnabled();
      this.privateByDefault = this.settings.isPrivateByDefault();
      this.popupWindowsEnabled = this.settings.isPopupWindowsEnabled();
      this.searchEngine = this.settings.getSearchEngine();
      this.compactMode = this.settings.isZenCompact();
      this.zenModsCss = this.settings.getZenModsCss();
      this.themeMode = this.settings.getTheme() === 'light' ? 'light' : 'dark';
      this.accentColor = this.settings.getAccentColor();
      this.uaMode = this.settings.getUserAgentMode();
      if (this.uaMode === 'harmony') {
        this.uaMode = 'standard';
        this.settings.setUserAgentMode('standard');
      } else if (this.uaMode === 'windows') {
        this.uaMode = 'desktop';
        this.settings.setUserAgentMode('desktop');
      }
    } catch (error) {
      this.statusMessage = `Failed to read settings: ${JSON.stringify(error)}`;
    }

    this.workspaceStore.configure(context.filesDir);
    this.loadWorkspaces();

    try {
      this.accountService.init(context);
      const account = this.accountService.getAccount();
      if (account !== undefined) {
        this.accountName = account.displayName;
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'account store unavailable');
    }

    const bridgeReady: boolean = await this.gecko.initialize();
    const version = this.gecko.getVersionSummary();
    if (bridgeReady) {
      this.engineLabel = `${version.engine} ${version.buildId} · ${version.abi} · js=${version.jsEngine} · availability=${version.availability}`;
      this.engineRenderReady = bridgeReady || version.availability === EngineAvailability.READY;
    } else {
      this.engineLabel = 'Native bridge unavailable (HSP/NAPI not loaded)';
      this.engineRenderReady = false;
    }

    this.viewModel.configure(PROFILE_ID, this.privateByDefault);
    this.viewModel.setActiveWorkspaceId(this.activeWorkspaceId);
    this.privateMode = this.privateByDefault;
    // Zen workspaces persist their tabs across launches. The restore path below
    // waits for the Gecko chrome TabManager before creating sessions. Launch
    // with `--ps noresume 1` to start from a single clean tab instead.
    const saved: SavedSession | undefined = (this.skipResume || this.privateMode) ? undefined :
      this.store.load();
    if (saved !== undefined && saved.tabs.length > 0) {
      this.restoreSession(saved);
      if (this.engineUnclean) {
        this.recoveredCount = saved.tabs.length;
        const lastIdx: number = Math.min(Math.max(saved.activeIndex, 0), saved.tabs.length - 1);
        this.recoveredLastUrl = saved.tabs[lastIdx].url;
        this.showRecoveryBanner = true;
        setTimeout(() => {
          this.showRecoveryBanner = false;
        }, 8000);
        hilog.warn(DOMAIN, TAG, 'unclean exit detected, restored %{public}d tabs, last=%{public}s',
          saved.tabs.length, this.recoveredLastUrl);
      } else {
        hilog.info(DOMAIN, TAG, 'session restored (%{public}d tabs)', saved.tabs.length);
      }
    } else {
      const firstTab = this.viewModel.createTab(TabViewModel.newTabUrl(), this.activeWorkspaceId);
      // Engine browser 0 is created by geckoview.js at startup with the staged
      // Zen start page (see EntryAbility.stageZenStartPage).
      this.bindEngineSession(firstTab.id, 0);
      this.pushHistory(firstTab.id, TabViewModel.newTabUrl());
      this.viewModel.markLoaded(firstTab.id, 'Zen Start Page');
      this.workspaceActiveTab.set(this.activeWorkspaceId, firstTab.id);
    }
    if (this.engineRenderReady) {
      if (this.pendingRestore === undefined) {
        this.startLoadWatchdog();
      } else {
        hilog.info(DOMAIN, TAG, 'waiting for chrome-ready before restoring %{public}d engine tab(s)', this.pendingRestore.tabs.length);
      }
    }
    setTimeout(() => {
      this.applyUserAgent();
    }, 2000);
    setTimeout(() => {
      this.applyPopupPrefs();
    }, 2200);
    if (this.debugCtxMenu) {
      setTimeout(() => {
        const size = GeckoViewBoot.surfaceSize();
        const cx: number = Math.round(size.width / 2);
        const cy: number = Math.round(size.height / 2);
        hilog.info(DOMAIN, TAG, 'ctxmenu probe at %{public}d,%{public}d', cx, cy);
        GeckoViewBoot.mouseDown(cx, cy, 2);
        setTimeout(() => {
          GeckoViewBoot.mouseUp(cx, cy, 2);
        }, 80);
      }, 4000);
    }
    await this.refreshPanels();
  }

  /**
   * Apply popup permission to the running Gecko. The new-tab location pref is
   * essential: GeckoView's default (1 = current window) skips the port's
   * OPEN_NEWTAB popup path and leaves window.open stuck in Gecko.
   */
  private applyPopupPrefs(): void {
    try {
      GeckoViewBoot.setBoolPref('dom.disable_open_during_load', !this.popupWindowsEnabled);
      GeckoViewBoot.setIntPref('browser.link.open_newwindow', 3);
      hilog.info(DOMAIN, TAG, 'popup prefs: allow=%{public}s layout=new-tab',
        this.popupWindowsEnabled ? 'yes' : 'no');
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'popup prefs failed: %{public}s', JSON.stringify(error));
    }
  }

  private bindEngineSession(tabId: string, engineIndex: number): void {
    this.engineIndexByTab.set(tabId, engineIndex);
    this.tabByEngineIndex.set(engineIndex, tabId);
  }

  private engineIndexOfTab(tabId: string): number | undefined {
    return this.engineIndexByTab.get(tabId);
  }

  private activeEngineIndex(): number | undefined {
    return this.engineIndexOfTab(this.viewModel.getActiveTabId());
  }

  /** Force a repaint after docShellIsActive switch (port needs the toggle). */
  private repaintSoon(): void {
    setTimeout(() => {
      GeckoViewBoot.forceRepaint();
    }, 150);
  }

  /** Background tabs (e.g. a still-playing Bilibili tab) also emit URL events.
   *  Only the active engine session may drive the address bar/active tab URL. */
  private isGeckoEventForActiveSession(): boolean {
    const activeIndex: number | undefined = this.activeEngineIndex();
    if (activeIndex === undefined || this.geckoSession.length === 0) {
      return true;
    }
    if (this.geckoSession === String(activeIndex)) {
      return true;
    }
    // Some lifecycle events use synthetic ids such as "auto-1"; only reject a
    // plain numeric mismatch so genuine active events are never lost.
    const plain: RegExp = /^[0-9]+$/;
    return !plain.test(this.geckoSession);
  }

  /** Engine URL change keeps the address bar and the active tab's URL in sync. */
  private onGeckoUrlChanged(): void {
    if (this.geckoUrl.length === 0) {
      return;
    }
    const normalizedUrl: string = this.normalizeEngineUrl(this.geckoUrl);
    const activeTabId: string = this.viewModel.getActiveTabId();
    let targetTabId: string = activeTabId;
    const plain: RegExp = /^[0-9]+$/;
    if (plain.test(this.geckoSession)) {
      const mapped: string | undefined = this.tabByEngineIndex.get(Number(this.geckoSession));
      if (mapped !== undefined) {
        targetTabId = mapped;
      }
    }
    const isActive: boolean = targetTabId === activeTabId && this.isGeckoEventForActiveSession();
    if (isActive) {
      this.currentUrl = normalizedUrl;
      this.stopLoadWatchdog();
    }
    // Update the owning tab model even when it is in the background, otherwise
    // its saved URL would go stale and restoring would lose what that tab showed.
    if (targetTabId.length > 0) {
      this.viewModel.setUrl(targetTabId, normalizedUrl);
    }
    hilog.info(DOMAIN, TAG, 'engine url -> %{public}s (session=%{public}s active=%{public}s)',
      this.geckoUrl, this.geckoSession, isActive ? 'yes' : 'no');
    if (isActive) {
      setTimeout(() => {
        this.refreshHistoryState();
      }, 600);
    }
  }

  /** Real page title from the engine keeps the tab chip and header in sync. */
  private onGeckoTitleChanged(): void {
    if (this.geckoTitleEvent.length === 0) {
      return;
    }
    try {
      const event: TitleEvent = JSON.parse(this.geckoTitleEvent) as TitleEvent;
      if (event.session === '__scroll__') {
        try {
          const info: ScrollInfo = JSON.parse(event.url) as ScrollInfo;
          this.scrollY = info.y;
          this.scrollMax = info.max;
          this.scrollBarVisible = info.max > 0;
          if (this.scrollHideTimer >= 0) {
            clearTimeout(this.scrollHideTimer);
          }
          this.scrollHideTimer = setTimeout(() => {
            this.scrollBarVisible = false;
            this.scrollHideTimer = -1;
          }, 3000);
        } catch (error) {
        }
        return;
      }
      if (event.session === '__opentab__') {
        this.openUrlInNewTab(event.url);
        return;
      }
      if (event.session === '__popup__') {
        this.adoptWebPopup(event.url);
        return;
      }
      if (event.session === '__popupclose__') {
        this.closeWebPopup(event.url);
        return;
      }
      if (event.session === '__arkpopup__') {
        this.openArkPopup(event.url);
        return;
      }
      if (event.session === '__arkpopupnav__') {
        this.navigateArkPopup(event.url);
        return;
      }
      if (event.title.length === 0) {
        return;
      }
      if (this.pendingRestore !== undefined && !this.restoreApplied && event.session !== '__scroll__') {
        this.applyPendingRestore();
      }
      // Resolve the tab that owns this engine session, falling back to active.
      let tabId: string = this.viewModel.getActiveTabId();
      const engineIndex: number = Number(event.session);
      if (!Number.isNaN(engineIndex)) {
        const mapped: string | undefined = this.tabByEngineIndex.get(engineIndex);
        if (mapped !== undefined) {
          tabId = mapped;
        }
      }
      if (tabId === this.viewModel.getActiveTabId()) {
        this.currentTitle = event.title;
        this.stopLoadWatchdog();
      }
      if (tabId.length > 0) {
        this.viewModel.setTitle(tabId, event.title);
        hilog.info(DOMAIN, TAG, 'title applied tab=%{public}s title=%{public}s seq=%{public}d',
          tabId, event.title, event.seq);
        this.syncTabs();
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'title event parse failed: %{public}s', JSON.stringify(error));
    }
  }

  /** Creates a tab + engine session for a URL requested by the chrome menu. */
  private openUrlInNewTab(url: string): void {
    if (url.startsWith('//')) {
      url = 'https:' + url;
    }
    const nowTs: number = Date.now();
    if (url === this.lastNewTabUrl && nowTs - this.lastNewTabAt < 800) {
      hilog.info(0x3000, "Fenwing", "LOG: dedupe new tab %{public}s", url);
      return;
    }
    this.lastNewTabUrl = url;
    this.lastNewTabAt = nowTs;
    if (url.length === 0) {
      return;
    }
    const created = this.viewModel.createTab(url);
    const engineIndex: number = this.nextEngineIndex++;
    this.bindEngineSession(created.id, engineIndex);
    this.viewModel.activateTab(created.id);
    hilog.info(0x3000, "Fenwing", "LOG: createSession(url=%{public}s)", url); GeckoViewBoot.createSession(engineIndex, url);
    GeckoViewBoot.switchToSession(engineIndex);
    this.viewModel.navigate(created.id, url);
    this.pushHistory(created.id, url);
    this.startLoadWatchdog();
    this.repaintSoon();
    this.syncTabs();
    hilog.info(DOMAIN, TAG, 'openUrlInNewTab %{public}s idx=%{public}d', url, engineIndex);
  }

  /**
   * A web window.open() request created a real Gecko <browser> with the opener
   * attached. Open a separate decorated OS subwindow to render that session;
   * the main Gecko render surface is rebound to the popup XComponent while it
   * is open and recreated after the subwindow is destroyed.
   */
  private adoptWebPopup(payload: string): void {
    try {
      const popup: WebPopupInfo = JSON.parse(payload) as WebPopupInfo;
      const engineIndex: number = popup.id;
      if (!Number.isFinite(engineIndex) || this.tabByEngineIndex.has(engineIndex)) {
        return;
      }
      if (this.popupWindowOpen || this.popupWindow !== undefined || this.popupEngineIndex >= 0) {
        hilog.warn(DOMAIN, TAG, 'ignoring nested popup while a floating window is open');
        return;
      }
      const popupUrl: string = popup.url.length > 0 ? popup.url : 'about:blank';
      const openerTabId: string = this.viewModel.getActiveTabId();
      const openerEngine: number | undefined = this.activeEngineIndex();
      const created: TabModel = this.viewModel.createTab(popupUrl, this.activeWorkspaceId, false);
      this.bindEngineSession(created.id, engineIndex);
      this.popupTabIds.add(created.id);
      this.popupOpenerByEngine.set(engineIndex, openerTabId);
      this.popupEngineIndex = engineIndex;
      this.popupTabId = created.id;
      this.popupOpenerEngineIndex = openerEngine === undefined ? -1 : openerEngine;
      this.viewModel.navigate(created.id, popupUrl);
      this.syncTabs();
      this.openFloatingPopupWindow(engineIndex);
      hilog.info(DOMAIN, TAG, 'adoptWebPopup tab=%{public}s engine=%{public}d url=%{public}s',
        created.id, engineIndex, popupUrl);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'adoptWebPopup failed: %{public}s', JSON.stringify(error));
    }
  }

  /** Creates the real floating OS window from a decorated Window subwindow. */
  private async openFloatingPopupWindow(engineIndex: number): Promise<void> {
    let createdWindow: p1window.Window | undefined = undefined;
    try {
      if (this.contextRef === undefined) {
        throw new Error('no UIAbility context for popup window');
      }
      const mainWin: p1window.Window = await p1window.getLastWindow(this.contextRef);
      const rect: p1window.Rect = mainWin.getWindowProperties().windowRect;
      const popupWidth: number = Math.max(360, Math.min(640, rect.width - 80));
      const popupHeight: number = Math.max(440, Math.min(820, rect.height - 80));
      const options: p1window.SubWindowOptions = {
        title: 'Sign in',
        decorEnabled: true,
        isModal: false,
        windowRect: {
          left: rect.left + Math.round((rect.width - popupWidth) / 2),
          top: rect.top + Math.round((rect.height - popupHeight) / 2),
          width: popupWidth,
          height: popupHeight
        }
      };
      createdWindow = await mainWin.createSubWindowWithOptions('zen-web-popup', options);
      this.popupWindow = createdWindow;
      this.popupWindowOpen = true;
      createdWindow.on('windowEvent', (event: p1window.WindowEventType) => {
        if (event === p1window.WindowEventType.WINDOW_DESTROYED) {
          this.finalizeWebPopupWindow();
        }
      });
      await createdWindow.setUIContent('pages/GeckoPopupPage');
      await createdWindow.showWindow();
      // Give GeckoPopupPage's XComponent time to take the process-global
      // native window pointer before switching the browsing session to it.
      setTimeout(() => {
        if (this.popupWindowOpen && this.popupEngineIndex === engineIndex) {
          try {
            GeckoViewBoot.switchToSession(engineIndex);
            GeckoViewBoot.forceRepaint();
          } catch (error) {
            hilog.warn(DOMAIN, TAG, 'popup switchToSession failed: %{public}s', JSON.stringify(error));
          }
        }
      }, 250);
      hilog.info(DOMAIN, TAG, 'floating popup window opened engine=%{public}d', engineIndex);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'floating popup window failed: %{public}s', JSON.stringify(error));
      this.popupWindow = undefined;
      if (createdWindow !== undefined) {
        try {
          await createdWindow.destroyWindow();
        } catch (destroyError) {
        }
      }
      this.finalizeWebPopupWindow();
    }
  }

  /** Popup page called window.close(): destroy its OS window first. */
  private closeWebPopup(payload: string): void {
    try {
      const popup: WebPopupInfo = JSON.parse(payload) as WebPopupInfo;
      if (popup.id !== this.popupEngineIndex) {
        return;
      }
      const win: p1window.Window | undefined = this.popupWindow;
      if (win !== undefined) {
        win.destroyWindow().then(() => {
          setTimeout(() => {
            this.finalizeWebPopupWindow();
          }, 80);
        }).catch((error: Object) => {
          hilog.warn(DOMAIN, TAG, 'popup destroyWindow failed: %{public}s', JSON.stringify(error));
          this.finalizeWebPopupWindow();
        });
      } else {
        this.finalizeWebPopupWindow();
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'closeWebPopup failed: %{public}s', JSON.stringify(error));
    }
  }

  /** Restore opener session and rebuild the main surface after popup destroy. */
  private finalizeWebPopupWindow(): void {
    if (this.popupFinalizeInProgress) {
      return;
    }
    if (this.popupEngineIndex < 0 && this.popupTabId.length === 0) {
      return;
    }
    this.popupFinalizeInProgress = true;
    try {
      const popupEngine: number = this.popupEngineIndex;
      const popupTab: string = this.popupTabId;
      const openerEngine: number = this.popupOpenerEngineIndex;
      this.popupWindowOpen = false;
      this.popupWindow = undefined;
      this.popupEngineIndex = -1;
      this.popupTabId = '';
      this.popupOpenerEngineIndex = -1;
      this.popupOpenerByEngine.delete(popupEngine);
      if (openerEngine >= 0) {
        try {
          GeckoViewBoot.switchToSession(openerEngine);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'restore opener session failed: %{public}s', JSON.stringify(error));
        }
      }
      if (popupEngine >= 0) {
        try {
          GeckoViewBoot.closeSession(popupEngine);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'close popup session failed: %{public}s', JSON.stringify(error));
        }
        this.tabByEngineIndex.delete(popupEngine);
      }
      if (popupTab.length > 0) {
        this.popupTabIds.delete(popupTab);
        this.engineIndexByTab.delete(popupTab);
        this.tabHistory.delete(popupTab);
        this.tabHistoryIndex.delete(popupTab);
        this.viewModel.closeTab(popupTab);
      }
      // The popup XComponent cleared Gecko's process-global native window
      // pointer. Re-mounting the main GeckoSurface calls OnSurfaceCreated and
      // rebinds the renderer to the main window again.
      this.popupSurfaceGeneration += 1;
      this.syncTabs();
      setTimeout(() => {
        try {
          GeckoViewBoot.forceRepaint();
        } catch (error) {
        }
      }, 180);
      hilog.info(DOMAIN, TAG, 'floating popup finalized engine=%{public}d opener=%{public}d',
        popupEngine, openerEngine);
    } finally {
      this.popupFinalizeInProgress = false;
    }
  }

  /**
   * ArkWeb account-login dialog request from the window.open shim. The popup
   * URL is rendered by a separate Web component in a decorated OS subwindow;
   * Gecko's main surface and active tab are left untouched.
   */
  private openArkPopup(payload: string): void {
    try {
      const popup: ArkPopupInfo = JSON.parse(payload) as ArkPopupInfo;
      const url: string = popup.url.length > 0 ? popup.url : 'about:blank';
      if (this.arkLoginWindowOpen || this.arkLoginWindow !== undefined ||
        this.arkLoginWindowId.length > 0 || this.arkLoginPendingTimer >= 0) {
        hilog.warn(DOMAIN, TAG, 'ArkWeb login dialog already open; ignoring nested request');
        return;
      }
      this.arkLoginWindowId = popup.id;
      AppStorage.setOrCreate('zenPopupId', popup.id);
      AppStorage.setOrCreate('zenPopupUrl', url);
      if (url === 'about:blank') {
        // SoundCloud/Facebook/Apple and Google open about:blank first and
        // call popup.location.assign(providerUrl) shortly afterwards. Do not
        // show a blank window or load about:blank: wait for the real URL so
        // the provider page is the first content.
        this.arkLoginPendingTimer = setTimeout(() => {
          this.arkLoginPendingTimer = -1;
          if (this.arkLoginWindowId === popup.id && !this.arkLoginWindowOpen) {
            this.arkLoginWindowOpen = true;
            this.openArkLoginWindow();
          }
        }, 2500);
        hilog.info(DOMAIN, TAG, 'ArkWeb login waiting for provider URL');
        return;
      }
      this.arkLoginWindowOpen = true;
      this.openArkLoginWindow();
      hilog.info(DOMAIN, TAG, 'ArkWeb login popup requested url=%{public}s', url);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'openArkPopup failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * SoundCloud opens window.open('about:blank') synchronously, builds the
   * provider URL asynchronously, then calls popup.location.assign(providerUrl).
   * The ArkWeb WindowProxy stub relays that assignment as __arkpopupnav__
   * (title-less control event) so the already-visible dialog can load it.
   */
  private navigateArkPopup(payload: string): void {
    try {
      const nav: ArkPopupInfo = JSON.parse(payload) as ArkPopupInfo;
      const url: string = nav.url.trim();
      if (url.length === 0 || url === 'about:blank') {
        return;
      }
      if (this.arkLoginWindowId.length === 0) {
        // Recover if the initial __arkpopup__ update was coalesced/lost.
        this.openArkPopup(JSON.stringify({ id: nav.id, url: url } as ArkPopupInfo));
        return;
      }
      if (nav.id !== this.arkLoginWindowId) {
        return;
      }
      if (this.arkLoginPendingTimer >= 0) {
        clearTimeout(this.arkLoginPendingTimer);
        this.arkLoginPendingTimer = -1;
      }
      AppStorage.setOrCreate('zenPopupUrl', url);
      if (!this.arkLoginWindowOpen) {
        // Pending provider URL: create the dialog directly with the real URL.
        this.arkLoginWindowOpen = true;
        this.openArkLoginWindow();
      }
      hilog.info(DOMAIN, TAG, 'ArkWeb login navigation URL received len=%{public}d', url.length);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'navigateArkPopup failed: %{public}s', JSON.stringify(error));
    }
  }

  private async openArkLoginWindow(): Promise<void> {
    let createdWindow: p1window.Window | undefined = undefined;
    try {
      if (this.contextRef === undefined) {
        throw new Error('no UIAbility context for ArkWeb login window');
      }
      const mainWin: p1window.Window = await p1window.getLastWindow(this.contextRef);
      const rect: p1window.Rect = mainWin.getWindowProperties().windowRect;
      const popupWidth: number = Math.max(420, Math.min(760, rect.width - 80));
      const popupHeight: number = Math.max(500, Math.min(900, rect.height - 80));
      const options: p1window.SubWindowOptions = {
        title: 'Sign in',
        decorEnabled: true,
        isModal: false,
        windowRect: {
          left: rect.left + Math.round((rect.width - popupWidth) / 2),
          top: rect.top + Math.round((rect.height - popupHeight) / 2),
          width: popupWidth,
          height: popupHeight
        }
      };
      createdWindow = await mainWin.createSubWindowWithOptions('zen-ark-login', options);
      this.arkLoginWindow = createdWindow;
      createdWindow.on('windowEvent', (event: p1window.WindowEventType) => {
        if (event === p1window.WindowEventType.WINDOW_DESTROYED) {
          this.finalizeArkLoginWindow();
        }
      });
      await createdWindow.setUIContent('pages/WebLoginPopupPage');
      await createdWindow.showWindow();
      hilog.info(DOMAIN, TAG, 'ArkWeb login window shown');
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'ArkWeb login window failed: %{public}s', JSON.stringify(error));
      this.arkLoginWindow = undefined;
      if (createdWindow !== undefined) {
        try {
          await createdWindow.destroyWindow();
        } catch (destroyError) {
        }
      }
      this.finalizeArkLoginWindow();
    }
  }

  private finalizeArkLoginWindow(): void {
    const id: string = this.arkLoginWindowId;
    if (!this.arkLoginWindowOpen && this.arkLoginWindow === undefined && id.length === 0) {
      return;
    }
    this.arkLoginWindowOpen = false;
    this.arkLoginWindow = undefined;
    this.arkLoginWindowId = '';
    if (this.arkLoginPendingTimer >= 0) {
      clearTimeout(this.arkLoginPendingTimer);
      this.arkLoginPendingTimer = -1;
    }
    if (id.length > 0) {
      try {
        GeckoViewBoot.chromeJSCall('markArkPopupClosed', JSON.stringify({ id: id }));
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'markArkPopupClosed failed: %{public}s', JSON.stringify(error));
      }
    }
    hilog.info(DOMAIN, TAG, 'ArkWeb login window finalized');
  }

  /** Records the active engine URL into history once per navigation. */
  private recordEngineHistory(): void {
    if (this.privateMode) {
      return;
    }
    const url: string = this.currentUrl;
    if (!url.startsWith('http') || url === this.lastHistoryUrl) {
      return;
    }
    this.lastHistoryUrl = url;
    try {
      const entry = HistoryEntry.create(PROFILE_ID, url, this.currentTitle);
      this.database.addHistory(entry).then(() => {
        this.refreshPanels();
      }).catch((error: Object) => {
        hilog.warn(DOMAIN, TAG, 'engine history write failed');
      });
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'engine history create failed');
    }
  }

  private onAddressInput(text: string): void {
    this.showSuggestions = false;
    return;
    if (text.length === 0) {
      this.showSuggestions = false;
      return;
    }
    const query: string = text.toLowerCase();
    const seen: Array<string> = new Array<string>();
    const hits: Array<string> = new Array<string>();
    const add = (value: string): void => {
      if (value.length === 0 || value === text || seen.indexOf(value) >= 0) {
        return;
      }
      const lower: string = value.toLowerCase();
      if (lower.indexOf(query) < 0 && lower.indexOf('http') !== 0) {
        return;
      }
      if (lower.indexOf(query) < 0) {
        return;
      }
      seen.push(value);
      hits.push(value);
    };
    for (let i = 0; i < this.bookmarks.length && hits.length < 8; i++) {
      add(this.bookmarks[i].url);
    }
    for (let i = 0; i < this.historyEntries.length && hits.length < 8; i++) {
      add(this.historyEntries[i].url);
    }
    this.suggestions = hits;
    this.showSuggestions = hits.length > 0;
  }

  private pickSuggestion(url: string): void {
    this.showSuggestions = false;
    this.navigate(url);
  }

  /** Progress can keep oscillating on SPAs (subresource loads); hide the bar
   *  shortly after it reaches 100 even if the engine never emits a stop. */
  private armProgressStall(): void {
    if (this.progressStallTimer >= 0) {
      clearTimeout(this.progressStallTimer);
    }
    this.progressStallTimer = setTimeout(() => {
      this.progressStallTimer = -1;
      this.progressBarVisible = false;
      this.progressCooldownUntil = Date.now() + 4000;
    }, 2000);
  }

  private hideProgressBar(cooldownMs: number): void {
    this.progressBarVisible = false;
    this.progressCooldownUntil = Date.now() + cooldownMs;
    if (this.progressStallTimer >= 0) {
      clearTimeout(this.progressStallTimer);
      this.progressStallTimer = -1;
    }
  }

  private onGeckoProgressChanged(): void {
    if (!this.loading) {
      this.progressDisplay = 0;
      return;
    }
    this.armProgressStall();
    // SPA pages report progress for subresources, so values jump backwards;
    // only grow the bar, never animate it back to 0 (avoids visible flashing).
    if (this.geckoProgress > this.progressPending) {
      this.progressPending = this.geckoProgress;
    }
    // Throttle UI updates: progress events can arrive hundreds of times
    // per second while a page loads, causing the bar to repaint/flicker.
    if (this.progressTickTimer < 0) {
      this.progressTickTimer = setTimeout(() => {
        this.progressTickTimer = -1;
        if (this.progressPending > this.progressDisplay) {
          this.progressDisplay = this.progressPending;
          hilog.info(0x3000, 'Fenwing', 'PROGRESS %{public}d loading=%{public}s', this.progressDisplay, `${this.loading}`);
        }
      }, 120);
    }
    if (this.geckoProgress >= 100) {
      if (this.progressHideTimer >= 0) {
        clearTimeout(this.progressHideTimer);
      }
      this.progressHideTimer = setTimeout(() => {
        this.progressHideTimer = -1;
        if (this.geckoProgress >= 100) {
          this.loading = false;
          this.hideProgressBar(3000);
          this.stopLoadWatchdog();
        }
      }, 600);
    }
  }

  private onGeckoPageLoadChanged(): void {
    this.loading = this.geckoPageLoad === 'start';
    hilog.info(0x3000, 'Fenwing', 'LOADSTATE %{public}s', this.geckoPageLoad);
    const activeTabId: string = this.viewModel.getActiveTabId();
    if (activeTabId.length > 0) {
      if (this.loading) {
        this.viewModel.markLoading(activeTabId);
      } else {
        this.viewModel.markStopped(activeTabId);
      }
    }
    if (this.loading) {
      if (this.progressHideTimer >= 0) {
        clearTimeout(this.progressHideTimer);
        this.progressHideTimer = -1;
      }
      // Only show the bar for genuine navigations; repeated internal loads
      // (iframes/SPA polling) right after a finished load are ignored.
      if (Date.now() >= this.progressCooldownUntil) {
        this.progressBarVisible = true;
        this.armProgressStall();
      }
      this.loadError = '';
      this.startLoadWatchdog();
    } else {
      this.progressDisplay = 0;
      this.hideProgressBar(1500);
      if (this.progressHideTimer >= 0) {
        clearTimeout(this.progressHideTimer);
        this.progressHideTimer = -1;
      }
      this.stopLoadWatchdog();
      this.refreshHistoryState();
      this.recordEngineHistory();
      if (this.isDrmSiteUrl(this.currentUrl)) {
        this.statusMessage = 'DRM-protected site. Open Zen features -> Native Widevine player.';
      }
      if (this.zenModsCss.length > 0) {
        setTimeout(() => {
          this.injectZenMods();
        }, 250);
      }
    }
  }

  /** Mirrors the active engine session's history position into the UI. */
  /** Recomputed canGoBack/canGoForward from the ArkTS-side history stacks. */
  private refreshHistoryState(): void {
    const tabId: string = this.viewModel.getActiveTabId();
    const urls: Array<string> | undefined = this.tabHistory.get(tabId);
    const index: number = this.tabHistoryIndex.get(tabId) ?? 0;
    const count: number = urls !== undefined ? urls.length : 0;
    this.canGoBack = count > 0 && index > 0;
    this.canGoForward = count > 0 && index + 1 < count;
    hilog.info(DOMAIN, TAG, 'history index=%{public}d count=%{public}d back=%{public}s fwd=%{public}s',
      index, count, `${this.canGoBack}`, `${this.canGoForward}`);
  }

  /** Records a committed navigation for the tab (dedupes consecutive URLs). */
  private pushHistory(tabId: string, url: string): void {
    if (url.length === 0 || this.suppressHistoryPush) {
      return;
    }
    let urls: Array<string> | undefined = this.tabHistory.get(tabId);
    if (urls === undefined) {
      urls = new Array<string>();
      this.tabHistory.set(tabId, urls);
    }
    let index: number = this.tabHistoryIndex.get(tabId) ?? -1;
    if (index >= 0 && index < urls.length && urls[index] === url) {
      return;
    }
    while (urls.length > index + 1) {
      urls.pop();
    }
    urls.push(url);
    this.tabHistoryIndex.set(tabId, urls.length - 1);
    this.refreshHistoryState();
  }

  /** Loads a history entry and updates the cursor without re-pushing it. */
  private loadHistoryEntry(tabId: string, entryIndex: number): void {
    const urls: Array<string> | undefined = this.tabHistory.get(tabId);
    if (urls === undefined || entryIndex < 0 || entryIndex >= urls.length) {
      return;
    }
    const engineIndex: number | undefined = this.engineIndexOfTab(tabId);
    if (engineIndex === undefined) {
      return;
    }
    this.suppressHistoryPush = true;
    this.tabHistoryIndex.set(tabId, entryIndex);
    const url: string = urls[entryIndex];
    try {
      GeckoViewBoot.loadUrlForSession(engineIndex, this.resolveEngineUrl(url));
      this.repaintSoon();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'history load failed: %{public}s', JSON.stringify(error));
    }
    setTimeout(() => {
      this.suppressHistoryPush = false;
      this.refreshHistoryState();
    }, 900);
    this.refreshHistoryState();
  }
  private back(): void {
    const tabId: string = this.viewModel.getActiveTabId();
    const index: number = this.tabHistoryIndex.get(tabId) ?? 0;
    if (index <= 0) {
      return;
    }
    this.loadHistoryEntry(tabId, index - 1);
    this.syncTabs();
  }

  private forward(): void {
    const tabId: string = this.viewModel.getActiveTabId();
    const urls: Array<string> | undefined = this.tabHistory.get(tabId);
    const index: number = this.tabHistoryIndex.get(tabId) ?? 0;
    if (urls === undefined || index + 1 >= urls.length) {
      return;
    }
    this.loadHistoryEntry(tabId, index + 1);
    this.syncTabs();
  }

  private reload(): void {
    const engineIndex: number | undefined = this.activeEngineIndex();
    if (engineIndex === undefined) {
      return;
    }
    try {
      GeckoViewBoot.reloadForSession(engineIndex);
      this.repaintSoon();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'reload failed: %{public}s', JSON.stringify(error));
    }
  }

  private stopLoading(): void {
    const engineIndex: number | undefined = this.activeEngineIndex();
    if (engineIndex !== undefined) {
      try {
        GeckoViewBoot.stopForSession(engineIndex);
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'stop failed: %{public}s', JSON.stringify(error));
      }
    }
    this.viewModel.markStopped(this.activeTabId);
  }

  private dismissKeyboard(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'clearFocus failed: %{public}s', JSON.stringify(error));
    }
  }

  private syncTabs(): void {
    const chips: Array<TabChip> = [];
    const models = this.viewModel.snapshot();
    for (let index = 0; index < models.length; index++) {
      const model = models[index];
      if (this.popupTabIds.has(model.id)) {
        continue;
      }
      chips.push(TabChip.of(model.id, model.title, model.url, model.isPrivate, model.workspaceId,
        model.loadingState === LoadingState.LOADING));
    }
    this.tabs = chips;
    this.activeTabId = this.viewModel.getActiveTabId();

    const active = this.viewModel.getActiveTab();
    if (active !== undefined) {
      this.activeWorkspaceId = active.workspaceId;
      this.workspaceActiveTab.set(active.workspaceId, active.id);
      this.currentUrl = active.url;
      this.currentTitle = active.title.length > 0 ? active.title : active.url;
      this.loading = active.loadingState === LoadingState.LOADING;
    } else {
      this.currentUrl = '';
      this.currentTitle = 'New Tab';
      this.loading = false;
    }
    this.scheduleSessionSave();
  }

  /** Recreates ArkTS tabs and engine sessions from a persisted snapshot. */
  private restoreSession(saved: SavedSession): void {
    const restoredIds: Array<string> = [];
    const restoredWorkspaces: Array<string> = [];
    let fallbackWorkspace: string = this.activeWorkspaceId;
    if (!this.hasWorkspace(fallbackWorkspace)) {
      fallbackWorkspace = this.workspaces.length > 0 ? this.workspaces[0].id : 'default';
    }
    // createTab() notifies the UI; syncTabs() may overwrite activeWorkspaceId
    // with the first restored tab's workspace. Remember the requested one.
    const requestedWorkspace: string = fallbackWorkspace;
    for (let i = 0; i < saved.tabs.length; i++) {
      const tab = saved.tabs[i];
      let workspaceId: string = tab.workspaceId;
      if (!this.hasWorkspace(workspaceId)) {
        workspaceId = fallbackWorkspace;
      }
      const modelUrl: string = tab.url.length > 0 ? tab.url : TabViewModel.newTabUrl();
      const created = this.viewModel.createTab(modelUrl, workspaceId, false);
      const engineIndex: number = i === 0 ? 0 : this.nextEngineIndex++;
      this.bindEngineSession(created.id, engineIndex);
      this.pushHistory(created.id, modelUrl);
      this.viewModel.markLoaded(created.id, tab.title);
      restoredIds.push(created.id);
      restoredWorkspaces.push(workspaceId);
      this.workspaceActiveTab.set(workspaceId, created.id);
      // Engine sessions are created later in applyPendingRestore(), once the
      // chrome TabManager is ready. Creating them here raced startup and the
      // calls were silently dropped (restored tabs stayed blank).
    }
    let activeIndex: number = Math.min(Math.max(Number.isNaN(saved.activeIndex) ? 0 : saved.activeIndex, 0),
      restoredIds.length - 1);
    let finalWorkspace: string = requestedWorkspace;
    if (restoredWorkspaces[activeIndex] !== requestedWorkspace) {
      let found: number = -1;
      for (let i = 0; i < restoredWorkspaces.length; i++) {
        if (restoredWorkspaces[i] === requestedWorkspace) {
          found = i;
        }
      }
      if (found >= 0) {
        activeIndex = found;
      } else {
        finalWorkspace = restoredWorkspaces[0];
        activeIndex = 0;
      }
    }
    this.activeWorkspaceId = finalWorkspace;
    this.persistWorkspaces();
    this.viewModel.setActiveWorkspaceId(this.activeWorkspaceId);
    this.viewModel.activateTab(restoredIds[activeIndex]);
    this.workspaceActiveTab.set(this.activeWorkspaceId, restoredIds[activeIndex]);
    this.pendingRestore = saved;
    this.pendingRestoreIds = restoredIds;
    this.pendingRestoreActive = activeIndex;
    this.restoreApplied = false;
    if (this.pendingRestoreTimer >= 0) {
      clearTimeout(this.pendingRestoreTimer);
    }
    // Normally applied as soon as the first real title arrives (chrome ready);
    // timer is only a fallback if the initial page never reports a title.
    this.pendingRestoreTimer = setTimeout(() => {
      this.pendingRestoreTimer = -1;
      this.applyPendingRestore();
    }, 5000);
    this.syncTabs();
  }

  /** Recreates native engine sessions once geckoview.js TabManager is ready. */
  private applyPendingRestore(): void {
    if (this.restoreApplied || this.pendingRestore === undefined) {
      return;
    }
    const saved: SavedSession = this.pendingRestore;
    if (saved.tabs.length === 0 || this.pendingRestoreIds.length !== saved.tabs.length) {
      return;
    }
    this.restoreApplied = true;
    if (this.pendingRestoreTimer >= 0) {
      clearTimeout(this.pendingRestoreTimer);
      this.pendingRestoreTimer = -1;
    }
    try {
      // Engine 0 exists from chrome startup. Load its saved page (the startup
      // Zen start page otherwise remains) and recreate extra tabs. about:newtab
      // is stored in the session model but must be resolved to the local page
      // before it reaches Gecko.
      for (let i = 1; i < saved.tabs.length; i++) {
        const engineUrl: string = this.resolveEngineUrl(saved.tabs[i].url.length > 0 ?
          saved.tabs[i].url : TabViewModel.newTabUrl());
        hilog.info(DOMAIN, TAG, 'restore apply createSession idx=%{public}d url=%{public}s', i, engineUrl);
        GeckoViewBoot.createSession(i, engineUrl);
      }
      const firstUrl: string = this.resolveEngineUrl(saved.tabs[0].url.length > 0 ?
        saved.tabs[0].url : TabViewModel.newTabUrl());
      if (firstUrl.length > 0) {
        hilog.info(DOMAIN, TAG, 'restore apply load idx=0 url=%{public}s', firstUrl);
        GeckoViewBoot.loadUrlForSession(0, firstUrl);
      }
      if (this.pendingRestoreActive > 0) {
        hilog.info(DOMAIN, TAG, 'restore apply switch idx=%{public}d', this.pendingRestoreActive);
        GeckoViewBoot.switchToSession(this.pendingRestoreActive);
      }
      GeckoViewBoot.forceRepaint();
      this.startLoadWatchdog();
      this.syncTabs();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'restore apply failed: %{public}s', JSON.stringify(error));
      this.restoreApplied = false;
    }
  }

  private scheduleSessionSave(): void {
    if (this.saveTimer >= 0) {
      clearTimeout(this.saveTimer);
    }
    this.saveTimer = setTimeout(() => {
      this.persistSession();
    }, 400);
  }

  private persistSession(): void {
    if (this.privateMode || this.viewModel.isPrivateMode()) {
      // Never persist private-mode URLs into the normal saved session.
      return;
    }
    if (this.popupWindowOpen) {
      // Keep the floating sign-in session out of the saved tabs; save again
      // after the popup window has closed.
      return;
    }
    try {
      const models = this.viewModel.snapshot();
      if (models.length === 0) {
        return;
      }
      const session = new SavedSession();
      session.tabs = new Array<SavedTab>();
      let activeIndex: number = 0;
      const activeId: string = this.viewModel.getActiveTabId();
      for (let i = 0; i < models.length; i++) {
        const tab = new SavedTab();
        tab.url = models[i].url;
        tab.title = models[i].title;
        tab.workspaceId = models[i].workspaceId;
        session.tabs.push(tab);
        if (models[i].id === activeId) {
          activeIndex = i;
        }
      }
      session.activeIndex = activeIndex;
      this.store.save(session);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'persistSession failed: %{public}s', JSON.stringify(error));
    }
  }

  private startLoadWatchdog(): void {
    this.stopLoadWatchdog();
    this.loadSettled = false;
    this.loading = true;
    this.loadWatchdog = setTimeout(() => {
      if (!this.loadSettled) {
        this.loadError = 'Page load timed out. Check your connection and try again.';
        this.loading = false;
        hilog.warn(DOMAIN, TAG, 'load watchdog fired');
      }
    }, 20000);
  }

  private stopLoadWatchdog(): void {
    this.loadSettled = true;
    if (this.loadWatchdog >= 0) {
      clearTimeout(this.loadWatchdog);
      this.loadWatchdog = -1;
    }
  }

  private submitWebInput(): void {
    const text: string = this.inputTextValue;
    if (text.length > 0) {
      GeckoViewBoot.insertText(text);
    }
    GeckoViewBoot.key(0, 66, 0);
    GeckoViewBoot.key(1, 66, 0);
    this.inputVisible = false;
  }

  private retryLoad(): void {
    this.loadError = '';
    const engineIndex: number | undefined = this.activeEngineIndex();
    if (engineIndex !== undefined) {
      GeckoViewBoot.reloadForSession(engineIndex);
      this.repaintSoon();
      this.startLoadWatchdog();
    }
  }

  private goHome(): void {
    this.loadError = '';
    this.navigate(TabViewModel.newTabUrl());
  }

  private async refreshPanels(): Promise<void> {
    if (this.privateMode) {
      this.bookmarks = [];
      this.historyEntries = [];
      this.downloadRecords = [];
      return;
    }
    try {
      this.bookmarks = await this.database.listBookmarks(PROFILE_ID);
      this.historyEntries = await this.database.listHistory(PROFILE_ID, 100);
      this.downloadRecords = await this.database.listDownloads(PROFILE_ID);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'panel refresh failed: %{public}s', JSON.stringify(error));
    }
  }

  private async navigate(input: string): Promise<void> {
    const resolved: string = TabViewModel.normalizeInput(input, this.searchEngine);
    const engineUrl: string = this.resolveEngineUrl(resolved);
    hilog.info(DOMAIN, TAG, 'navigate request input=%{public}s resolved=%{public}s ready=%{public}s active=%{public}s',
      input, resolved, this.engineRenderReady ? 'yes' : 'no', this.viewModel.getActiveTabId());
    let tabId: string = this.viewModel.getActiveTabId();
    if (tabId.length === 0) {
      const created = this.viewModel.createTab(resolved);
      tabId = created.id;
      const engineIndex: number = this.nextEngineIndex++;
      this.bindEngineSession(tabId, engineIndex);
      if (this.engineRenderReady) {
        hilog.info(DOMAIN, TAG, 'navigate createSession(url=%{public}s)', engineUrl);
        GeckoViewBoot.createSession(engineIndex, engineUrl);
        GeckoViewBoot.switchToSession(engineIndex);
        this.repaintSoon();
      }
    } else {
      this.viewModel.navigate(tabId, resolved);
    }

    const title: string = this.titleForUrl(resolved);
    if (this.engineRenderReady) {
      try {
        const engineIndex: number | undefined = this.engineIndexOfTab(tabId);
        if (engineIndex !== undefined) {
          hilog.info(DOMAIN, TAG, 'navigate loadUrlForSession idx=%{public}d url=%{public}s', engineIndex, engineUrl);
          GeckoViewBoot.loadUrlForSession(engineIndex, engineUrl);
        } else {
          hilog.warn(DOMAIN, TAG, 'navigate no engine mapping for tab=%{public}s, falling back to loadUrl', tabId);
          GeckoViewBoot.loadUrl(engineUrl);
        }
        this.pushHistory(tabId, resolved);
        this.startLoadWatchdog();
      } catch (error) {
        const geckoError: GeckoError = toGeckoError(error as Object);
        this.statusMessage = `loadUrl failed: ${geckoError.code}`;
      }
    } else {
      this.statusMessage = 'Gecko engine not embedded yet (M2/M3).';
    }

    this.viewModel.markLoaded(tabId, title);

    if (!this.privateMode && resolved.startsWith('http')) {
      try {
        const entry = HistoryEntry.create(PROFILE_ID, resolved, title);
        await this.database.addHistory(entry);
        this.lastHistoryUrl = resolved;
        await this.refreshPanels();
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'history write failed');
      }
    }
    this.syncTabs();
  }

  private titleForUrl(url: string): string {
    if (url === TabViewModel.newTabUrl()) {
      return 'Zen Start Page';
    }
    if (url === TabViewModel.homeUrl()) {
      return 'Home';
    }
    if (url.startsWith('about:search')) {
      return 'Search (engine not connected)';
    }
    return url;
  }

  private async addCurrentBookmark(): Promise<void> {
    if (this.privateMode) {
      this.statusMessage = 'Private mode does not save bookmarks.';
      return;
    }
    const active = this.viewModel.getActiveTab();
    if (active === undefined || active.url.length === 0) {
      this.statusMessage = 'This tab has no address to bookmark.';
      return;
    }
    try {
      const bookmark = Bookmark.create(PROFILE_ID, active.url, this.currentTitle);
      await this.database.addBookmark(bookmark);
      await this.refreshPanels();
      this.statusMessage = `Bookmarked: ${this.currentTitle}`;
    } catch (error) {
      this.statusMessage = 'Bookmark failed.';
    }
  }

  private async removeBookmark(id: string): Promise<void> {
    try {
      await this.database.removeBookmark(id);
      await this.refreshPanels();
    } catch (error) {
      this.statusMessage = 'Failed to delete bookmark.';
    }
  }

  private async clearHistory(): Promise<void> {
    await this.clearBrowsingData('history');
  }

  /** Settings: clear history, HTTP cache or cookies (Gecko + ArkWeb login data). */
  private async clearBrowsingData(kind: string): Promise<void> {
    this.dataActionStatus = 'Clearing...';
    try {
      if (kind === 'history') {
        await this.database.clearHistory(PROFILE_ID);
        this.lastHistoryUrl = '';
        this.clearGeckoBrowsingData(kind);
        await this.refreshPanels();
        this.dataActionStatus = 'History cleared.';
      } else if (kind === 'cache') {
        this.clearGeckoBrowsingData(kind);
        try {
          webview.WebviewController.removeAllCache(true);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'ArkWeb cache clear failed: %{public}s', JSON.stringify(error));
        }
        this.dataActionStatus = 'Cache cleared.';
      } else if (kind === 'cookies') {
        this.clearGeckoBrowsingData(kind);
        try {
          webview.WebCookieManager.clearAllCookiesSync();
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'ArkWeb cookie clear failed: %{public}s', JSON.stringify(error));
        }
        this.dataActionStatus = 'Cookies cleared.';
        setTimeout(() => {
          this.reload();
        }, 500);
      }
      this.statusMessage = this.dataActionStatus;
    } catch (error) {
      this.dataActionStatus = 'Could not clear browsing data.';
      this.statusMessage = this.dataActionStatus;
    }
  }

  /** Calls the chrome-side Sanitizer bridge; completion is asynchronous in Gecko. */
  private clearGeckoBrowsingData(kind: string): void {
    try {
      const arg: string = kind === 'history' ? '{"history":true}' :
        (kind === 'cache' ? '{"cache":true}' : '{"cookies":true}');
      const reply: string = GeckoViewBoot.chromeJSCall('clearData', arg);
      if (reply.length === 0 || reply.indexOf('"ok":true') < 0) {
        hilog.warn(DOMAIN, TAG, 'Gecko clearData(%{public}s) reply=%{public}s', kind, reply);
      }
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'Gecko clearData(%{public}s) failed: %{public}s',
        kind, JSON.stringify(error));
    }
  }

  private openDownload(id: string): void {
    if (this.contextRef === undefined) {
      return;
    }
    let path: string = '';
    for (const record of this.downloadRecords) {
      if (record.id === id) {
        path = record.localPath;
        break;
      }
    }
    if (path.length === 0) {
      return;
    }
    try {
      const uri: string = fileUri.getUriFromPath(path);
      let mime: string = '*/*';
      const lower: string = path.toLowerCase();
      if (lower.endsWith('.svg')) {
        mime = 'image/svg+xml';
      } else if (lower.endsWith('.png')) {
        mime = 'image/png';
      } else if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
        mime = 'image/jpeg';
      } else if (lower.endsWith('.txt')) {
        mime = 'text/plain';
      } else if (lower.endsWith('.pdf')) {
        mime = 'application/pdf';
      }
      this.contextRef.startAbility({
        action: 'ohos.want.action.viewData',
        uri: uri,
        type: mime,
        flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION
      }).then(() => {
      this.statusMessage = 'Requested the system app to open the downloaded file.';
      }).catch((error: Object) => {
        hilog.warn(DOMAIN, TAG, 'open download failed');
      this.statusMessage = 'No viewer is available. Use "Export" to save it to a system location.';
      });
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'open download error');
      this.statusMessage = 'Failed to open the downloaded file. Use "Export".';
    }
  }

  /** Opens a completed download inside a new Fenwing tab using Gecko's own
   *  renderer (text/images/PDF etc). This is reliable on this device where the
   *  system default handler for text/plain is an office app that opens blank. */
  private viewDownload(id: string): void {
    let path: string = '';
    for (const record of this.downloadRecords) {
      if (record.id === id) {
        path = record.localPath;
        break;
      }
    }
    if (path.length === 0) {
      this.statusMessage = 'The downloaded file does not exist.';
      return;
    }
    let fileUrl: string = path;
    if (!fileUrl.startsWith('file://')) {
      fileUrl = 'file://' + encodeURI(path);
    }
    this.activePanel = PANEL_NONE;
    this.openUrlInNewTab(fileUrl);
      this.statusMessage = 'Opened the downloaded file in a new tab.';
  }

  /** Copies a completed download from the app sandbox to a user-chosen
   *  system location through DocumentViewPicker.save (另存为/导出). */
  private async exportDownload(id: string): Promise<void> {
    const context = this.contextRef;
    if (context === undefined) {
      return;
    }
    let record: DownloadRecord | undefined = undefined;
    for (let i = 0; i < this.downloadRecords.length; i++) {
      if (this.downloadRecords[i].id === id) {
        record = this.downloadRecords[i];
        break;
      }
    }
    if (record === undefined || record.localPath.length === 0) {
      this.statusMessage = 'This download has no file to export.';
      return;
    }
    let name: string = record.fileName;
    if (name.length === 0) {
      const slash: number = record.localPath.lastIndexOf('/');
      name = slash >= 0 ? record.localPath.substring(slash + 1) : record.localPath;
    }
    if (name.length === 0) {
      name = 'download.bin';
    }
    let src: p1fs.File | undefined = undefined;
    let dst: p1fs.File | undefined = undefined;
    try {
      const options = new picker.DocumentSaveOptions();
      options.newFileNames = [name];
      const documentPicker = new picker.DocumentViewPicker(context);
      const uris: Array<string> = await documentPicker.save(options);
      if (uris.length === 0) {
        this.statusMessage = 'Export canceled.';
        return;
      }
      src = p1fs.openSync(record.localPath, p1fs.OpenMode.READ_ONLY);
      dst = p1fs.openSync(uris[0], p1fs.OpenMode.READ_WRITE | p1fs.OpenMode.CREATE | p1fs.OpenMode.TRUNC);
      const buf = new ArrayBuffer(262144);
      let copied: number = 0;
      let read: number = 0;
      while ((read = p1fs.readSync(src.fd, buf)) > 0) {
        p1fs.writeSync(dst.fd, buf.slice(0, read));
        copied += read;
      }
      this.statusMessage = `Exported ${name} (${copied} bytes).`;
      hilog.info(DOMAIN, TAG, 'download exported bytes=%{public}d', copied);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'export download failed');
      this.statusMessage = 'Export failed or was canceled.';
    } finally {
      if (src !== undefined) {
        try {
          p1fs.closeSync(src);
        } catch (closeError) {
        }
      }
      if (dst !== undefined) {
        try {
          p1fs.closeSync(dst);
        } catch (closeError) {
        }
      }
    }
  }

  private clearDownloads(): void {
    const records: Array<DownloadRecord> = this.downloadRecords;
    for (let i = 0; i < records.length; i++) {
      const path: string = records[i].localPath;
      if (path.length > 0) {
        try {
          p1fs.unlinkSync(path);
        } catch (error) {
        }
      }
    }
    this.database.clearDownloads(PROFILE_ID).then(() => {
      this.refreshPanels();
    }).catch((error: Object) => {
      hilog.warn(DOMAIN, TAG, 'clear downloads failed');
    });
  }

  private async cancelDownload(id: string): Promise<void> {
    for (let index = 0; index < this.downloadRecords.length; index++) {
      const record = this.downloadRecords[index];
      if (record.id === id) {
        record.state = DownloadState.CANCELED;
        try {
          await this.database.upsertDownload(record);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'download update failed');
        }
      }
    }
    await this.refreshPanels();
  }

  private async retryDownload(id: string): Promise<void> {
    for (let index = 0; index < this.downloadRecords.length; index++) {
      const record = this.downloadRecords[index];
      if (record.id === id) {
        record.state = DownloadState.QUEUED;
        try {
          await this.database.upsertDownload(record);
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'download update failed');
        }
      }
    }
    await this.refreshPanels();
  }

  private togglePrivateMode(): void {
    this.privateMode = !this.privateMode;
    this.viewModel.setPrivateMode(this.privateMode);
    this.activeWorkspaceId = this.viewModel.getActiveWorkspaceId();
    this.ensureActiveEngine();
    this.refreshPanels();
    this.statusMessage = this.privateMode ? 'Entered private mode. History, bookmarks, downloads, and tab sessions will not be saved.' : 'Exited private mode.';
  }

  private openPanel(panel: string): void {
    this.activePanel = this.activePanel === panel ? PANEL_NONE : panel;
  }

  private openDiagnostics(): void {
    const options: router.RouterOptions = { url: 'pages/Index' };
    try {
      this.getUIContext().getRouter().pushUrl(options);
    } catch (error) {
      this.statusMessage = 'Could not open the diagnostics page.';
    }
  }

  /** One-shot capability probe used before considering a Gecko DRM bridge. */
  private runDrmCapabilityProbe(): void {
    const lines: Array<string> = new Array<string>();
    try {
      const systems: drm.MediaKeySystemDescription[] = drm.getMediaKeySystems();
      lines.push(`HarmonyOS DRM Kit: ${systems.length} plugin(s)`);
      for (let i = 0; i < systems.length; i++) {
        lines.push(`- ${systems[i].name} [${systems[i].uuid}]`);
      }
      try {
        const wv: boolean = drm.isMediaKeySystemSupported('com.widevine.alpha');
        lines.push(`isMediaKeySystemSupported(Widevine): ${wv ? 'true' : 'false'}`);
      } catch (widevineError) {
        lines.push('Widevine query error: ' + JSON.stringify(widevineError));
      }
      try {
        const wiseplay: boolean = drm.isMediaKeySystemSupported('com.wiseplay.drm');
        lines.push(`isMediaKeySystemSupported(WisePlay): ${wiseplay ? 'true' : 'false'}`);
      } catch (wiseplayError) {
        lines.push('WisePlay query error: ' + JSON.stringify(wiseplayError));
      }
    } catch (error) {
      lines.push('DRM Kit error: ' + JSON.stringify(error));
    }
    const base: string = lines.join('\n');
    this.drmProbeStatus = base + '\nGecko EME: probing...';

    const geckoStartCode: string =
      "(function(){try{window.__zenWidevineEme='pending';" +
      "var p=navigator.requestMediaKeySystemAccess('com.widevine.alpha',[{initDataTypes:['cenc']}]);" +
      "if(!p){window.__zenWidevineEme='no-promise';return 'no-promise';}" +
      "p.then(function(a){window.__zenWidevineEme='supported '+a.keySystem;}," +
      "function(e){window.__zenWidevineEme='rejected '+(e&&e.name?e.name:e);});" +
      "return 'requested';}catch(e){window.__zenWidevineEme='error '+(e&&e.name?e.name:e);return 'error';}})()";
    try {
      GeckoViewBoot.chromeJSCall('evalContent', JSON.stringify({ code: geckoStartCode }));
    } catch (error) {
      this.drmProbeStatus = base + '\nGecko EME: probe call failed';
      return;
    }
    setTimeout(() => {
      let geckoResult: string = 'no result';
      try {
        const reply: string = GeckoViewBoot.chromeJSCall('evalContent',
          JSON.stringify({ code: "String(window.__zenWidevineEme || 'missing')" }));
        geckoResult = reply.length > 300 ? reply.substring(0, 300) : reply;
      } catch (error) {
        geckoResult = 'probe read failed';
      }
      this.drmProbeStatus = base + '\nGecko EME: ' + geckoResult;
    }, 1500);
  }

  private async exportData(): Promise<void> {
    const context = this.contextRef;
    if (context === undefined) {
      return;
    }
    try {
      const payload = await this.accountService.buildExport(this.database, this.settings, PROFILE_ID);
      const uri = await this.accountService.exportToFile(context, payload);
      this.statusMessage = uri.length > 0 ? `Exported to ${uri}` : 'Export canceled.';
      this.dataActionStatus = uri.length > 0 ? 'Zen Sync snapshot exported.' : 'Export canceled.';
    } catch (error) {
      this.statusMessage = 'Export failed.';
      this.dataActionStatus = 'Export failed.';
    }
  }

  private async importData(): Promise<void> {
    const context = this.contextRef;
    if (context === undefined) {
      return;
    }
    try {
      const count = await this.accountService.importFromFile(context, this.database, PROFILE_ID);
      await this.refreshPanels();
      this.statusMessage = count > 0 ? `Imported ${count} records.` : 'Import canceled.';
      this.dataActionStatus = count > 0 ? `Imported ${count} sync records.` : 'Import canceled.';
    } catch (error) {
      this.statusMessage = 'Import failed: invalid file format.';
      this.dataActionStatus = 'Import failed: invalid file format.';
    }
  }

  private normalizeZenPaneUrl(input: string): string {
    let target: string = input.trim();
    if (target.length === 0) {
      target = this.currentUrl;
    }
    if (target.length === 0 || target === 'about:newtab' || target === 'about:home') {
      target = 'https://example.org/';
    } else if (target.indexOf('://') < 0) {
      target = 'https://' + target;
    }
    return target;
  }

  private openZenPane(mode: string, input: string): void {
    this.zenPaneUrl = this.normalizeZenPaneUrl(input);
    this.zenPaneMode = mode === 'glance' ? 'glance' : 'split';
    this.activePanel = PANEL_NONE;
    this.statusMessage = this.zenPaneMode === 'glance' ? 'Glance opened.' : 'Split View opened.';
  }

  private closeZenPane(): void {
    this.zenPaneMode = 'none';
    this.statusMessage = 'Zen side pane closed.';
  }

  private openZenPaneInTab(url: string): void {
    this.zenPaneMode = 'none';
    this.activePanel = PANEL_NONE;
    this.openNewTabInWorkspace(this.activeWorkspaceId);
    this.navigate(url);
  }

  private injectZenMods(): void {
    const cssLiteral: string = JSON.stringify(this.zenModsCss);
    let code: string = '';
    if (this.zenModsCss.length > 0) {
      code = "(function(){var e=document.getElementById('zen-user-mods');" +
        "if(!e){e=document.createElement('style');e.id='zen-user-mods';" +
        "(document.head||document.documentElement).appendChild(e);}" +
        "e.textContent=" + cssLiteral + ";return 'zen-mods-applied';})()";
    } else {
      code = "(function(){var e=document.getElementById('zen-user-mods');if(e){e.remove();}return 'zen-mods-removed';})()";
    }
    try {
      GeckoViewBoot.chromeJSCall('evalContent', JSON.stringify({ code: code }));
    } catch (error) {
      this.statusMessage = 'Could not apply Zen Mods to this page.';
    }
  }

  private applyZenModsFromPanel(css: string): void {
    this.zenModsCss = css.trim();
    this.settings.setZenModsCss(this.zenModsCss);
    this.injectZenMods();
    this.statusMessage = this.zenModsCss.length > 0 ?
      'Zen Mods applied to the active Gecko page.' : 'Zen Mods removed.';
  }

  private clearZenMods(): void {
    this.zenModsCss = '';
    this.settings.setZenModsCss('');
    this.injectZenMods();
    this.statusMessage = 'Zen Mods removed.';
  }

  private openExtensionStore(): void {
    this.activePanel = PANEL_NONE;
    this.navigate('https://addons.mozilla.org/firefox/');
  }

  private normalizeAccentColor(value: string): string {
    let candidate: string = value.trim().toUpperCase();
    if (candidate.length > 0 && !candidate.startsWith('#')) {
      candidate = '#' + candidate;
    }
    if (candidate.length !== 7 || !candidate.startsWith('#')) {
      return '';
    }
    for (let index = 1; index < 7; index++) {
      if ('0123456789ABCDEF'.indexOf(candidate.charAt(index)) < 0) {
        return '';
      }
    }
    return candidate;
  }

  private hexByte(value: number): string {
    const byte: string = Math.max(0, Math.min(255, value)).toString(16).toUpperCase();
    return byte.length < 2 ? '0' + byte : byte;
  }

  private invertHexColor(value: string): string {
    const red: number = 255 - parseInt(value.substring(1, 3), 16);
    const green: number = 255 - parseInt(value.substring(3, 5), 16);
    const blue: number = 255 - parseInt(value.substring(5, 7), 16);
    return '#' + this.hexByte(red) + this.hexByte(green) + this.hexByte(blue);
  }

  private sidebarAccentColor(): string {
    return this.themeMode === 'light' ? this.invertHexColor(this.accentColor) : this.accentColor;
  }

  private setThemeMode(mode: string): void {
    this.themeMode = mode === 'light' ? 'light' : 'dark';
    this.settings.setTheme(this.themeMode);
    this.statusMessage = this.themeMode === 'light' ? 'Light theme enabled.' : 'Dark theme enabled.';
  }

  private setAccentColor(value: string): void {
    const normalized: string = this.normalizeAccentColor(value);
    if (normalized.length === 0) {
      this.statusMessage = 'Accent color must be a hex value such as #E7C59A.';
      return;
    }
    this.accentColor = normalized;
    this.settings.setAccentColor(normalized);
    this.statusMessage = `Accent color set to ${normalized}.`;
  }

  @Builder
  panelButton(label: string, panel: string) {
    Button(label)
      .fontSize(11)
      .height(26)
      .backgroundColor(this.activePanel === panel ? '#2A3550' : '#17171F')
      .fontColor(this.activePanel === panel ? '#CFE0FF' : '#A0A0B8')
      .borderRadius(6)
      .onClick(() => {
        this.openPanel(panel);
      })
  }

  @Builder
  placeholderContent() {
    Column({ space: 10 }) {
      Text(this.currentTitle)
        .fontSize(20)
        .fontWeight(FontWeight.Medium)
        .fontColor('#F2F0E3')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.currentUrl.length > 0 ? this.currentUrl : 'about:newtab')
        .fontSize(13)
        .fontColor('#9A9990')
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text('Zen is preparing the Gecko renderer.')
        .fontSize(12)
        .fontColor('#7C7B73')
        .textAlign(TextAlign.Center)
      if (this.privateMode) {
        Text('Private mode: history and bookmarks are not saved; the session is cleared when you exit.')
          .fontSize(12)
          .fontColor('#C9A7FF')
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .padding(24)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#202020')
  }

  /** Always-visible Z mark used while compact mode hides all window chrome. */
  @Builder
  compactHandle() {
    Stack() {
      Circle({ width: 18, height: 18 })
        .fill(Color.Transparent)
        .stroke('#F2F0E3')
        .strokeWidth(1.5)
      Circle({ width: 11, height: 11 })
        .fill(Color.Transparent)
        .stroke('#F2F0E3')
        .strokeWidth(1.2)
      Circle({ width: 5, height: 5 })
        .fill(Color.Transparent)
        .stroke('#F2F0E3')
        .strokeWidth(1)
    }
    .width(38)
    .height(38)
    .backgroundColor('#80181B24')
    .backdropBlur(this.glassActive() ? 20 : 0)
    .border({ width: 1, color: '#2AFFFFFF' })
    .shadow({ radius: 18, color: '#55000000', offsetY: 5 })
    .borderRadius(19)
    .position({ x: 14, y: 14 })
    .onHover((isHover: boolean) => {
      if (isHover) {
        this.openSidebarOverlay();
      }
    })
    .onClick(() => {
      this.openSidebarOverlay();
    })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      // Frost the transparent window gutters around the webview (where the
      // desktop wallpaper shows through), matching the sidebar/menu glass.
      // It sits beneath the opaque page and the other glass surfaces, is
      // omitted in fullscreen, and drops to radius 0 while inactive for battery.
      if (!this.fullscreenUi) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor(Color.Transparent)
          .backdropBlur(this.glassActive() ? 30 : 0)
          .hitTestBehavior(HitTestMode.None)
          .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
      }

      Column() {
      if (this.showRecoveryBanner) {
        Row({ space: 8 }) {
          Text(this.recoveryBannerText())
            .fontSize(12)
            .fontColor('#F2D9A0')
            .layoutWeight(1)
          Button('Dismiss')
            .fontSize(12)
            .height(28)
            .backgroundColor('#3A3220')
            .fontColor('#F2D9A0')
            .onClick(() => {
              this.showRecoveryBanner = false;
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor('#2A2418')
      }

      if (this.loading && this.progressBarVisible) {
        Stack({ alignContent: Alignment.Start }) {
          Row()
            .width('100%')
            .height(4)
            .backgroundColor('#2A2A2A')
          Row()
            .width(`${Math.max(6, this.progressDisplay)}%`)
            .height(4)
            .backgroundColor('#F2F0E3')
            .borderRadius(2)
        }
        .width('100%')
        .height(4)
      }

      if (this.showSuggestions && this.suggestions.length > 0) {
        Column({ space: 2 }) {
          ForEach(this.suggestions, (value: string) => {
            Row({ space: 10 }) {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
                .fontSize(13)
                .fontColor(['#9C97A9'])
                .fontWeight(FontWeight.Medium)
              Text(value)
                .fontSize(12)
                .fontColor('#E9E5F1')
                .layoutWeight(1)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .borderRadius(10)
            .backgroundColor('#12FFFFFF')
            .onClick(() => {
              this.pickSuggestion(value);
            })
          }, (value: string) => value)
        }
        .width('100%')
        .padding(8)
        .backgroundColor('#CC1A1D26')
        .backdropBlur(this.glassActive() ? 26 : 0)
        .borderRadius(18)
        .border({ width: 1, color: '#26FFFFFF' })
        .shadow({ radius: 30, color: '#66000000', offsetY: 12 })
        .margin({ top: 8 })
        .clip(true)
        .transition(TransitionEffect.OPACITY.animation({ duration: 180, curve: Curve.EaseOut })
          .combine(TransitionEffect.translate({ y: -8 }).animation({ duration: 180, curve: Curve.EaseOut })))
      }

      if (this.downloadVisible) {
        Row({ space: 8 }) {
          Text(this.downloadText)
            .fontSize(12)
            .fontColor('#CFE3FF')
            .layoutWeight(1)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('Hide')
            .fontSize(12)
            .fontColor('#8FA8CC')
            .onClick(() => {
              this.downloadVisible = false;
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor('#182338')
      }

      Stack({ alignContent: Alignment.TopStart }) {
        if (this.popupSurfaceGeneration % 2 === 0) {
          GeckoSurface({
            sessionId: this.activeTabId,
            showPlaceholder: false,
            surfaceElementId: 'gecko-main-surface-a',
            onToggleFullscreen: () => {
              this.toggleFullscreenFromKey();
            },
          })
        } else {
          GeckoSurface({
            sessionId: this.activeTabId,
            showPlaceholder: false,
            surfaceElementId: 'gecko-main-surface-b',
            onToggleFullscreen: () => {
              this.toggleFullscreenFromKey();
            },
          })
        }
        if (!this.engineRenderReady) {
          this.placeholderContent()
        }
        if (this.fullscreenUi && this.fullscreenNoticeVisible) {
          Row() {
            Button('Exit fullscreen')
              .fontSize(12)
              .height(30)
              .backgroundColor('#AA1C1C26')
              .fontColor('#E6E6F0')
              .onClick(() => {
                this.exitFullscreen();
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ top: 10 })
          .hitTestBehavior(HitTestMode.None)
          .transition(TransitionEffect.OPACITY.animation({ duration: 380, curve: Curve.EaseOut }))
        }
        if (this.menuVisible) {
          Stack() {
            Column() {
            }
            .width('100%')
            .height('100%')
            .backgroundColor('#26000000')
            .onClick(() => {
              this.closeMenu(true);
            })
            Scroll() {
              Column({ space: 2 }) {
                ForEach(this.menuRows, (row: MenuRow) => {
                  if (row.kind === 'separator') {
                    Divider()
                      .strokeWidth(1)
                      .color('#2A2A3A')
                      .margin({ top: 3, bottom: 3 })
                  } else {
                    Row({ space: 6 }) {
                      if (row.hasChildren) {
                        SymbolGlyph(row.expanded ? $r('sys.symbol.chevron_down') :
                          $r('sys.symbol.chevron_right'))
                          .fontSize(12)
                          .fontColor(['#E7C59A'])
                          .fontWeight(FontWeight.Medium)
                          .width(14)
                      } else if (row.checked) {
                        SymbolGlyph($r('sys.symbol.checkmark'))
                          .fontSize(12)
                          .fontColor(['#E7C59A'])
                          .fontWeight(FontWeight.Medium)
                          .width(14)
                      } else {
                        Blank()
                          .width(14)
                      }
                      Text(row.label)
                        .fontSize(13)
                        .fontColor(row.disabled ? '#6A6878' : '#F2ECF4')
                        .layoutWeight(1)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      if (row.accel.length > 0) {
                        Text(row.accel)
                          .fontSize(10)
                          .fontColor('#9C97AD')
                      }
                    }
                    .width('100%')
                    .padding({ left: 10 + row.depth * 12, right: 10, top: 7, bottom: 7 })
                    .borderRadius(10)
                    .backgroundColor(row.disabled ? '#08FFFFFF' : '#13FFFFFF')
                    .onClick(() => {
                      this.tapMenuRow(row);
                    })
                  }
                }, (row: MenuRow) => `${row.id}|${row.label}|${row.checked}|${row.disabled}`)
              }
              .width('100%')
            }
            .width(260)
            .constraintSize({ maxHeight: 420 })
            .scrollBar(BarState.Off)
            .backgroundColor('#E61B1D27')
            .backdropBlur(this.glassActive() ? 32 : 0)
            .border({ width: 1, color: '#26FFFFFF' })
            .borderRadius(18)
            .shadow({ radius: 30, color: '#66000000', offsetY: 12 })
            .padding(8)
            .transition(TransitionEffect.OPACITY.animation({ duration: 160, curve: Curve.EaseOut })
              .combine(TransitionEffect.translate({ y: 6 }).animation({ duration: 160, curve: Curve.EaseOut })))
            .position({ x: Math.min(this.menuX, 900), y: Math.min(this.menuY, 700) })
          }
          .width('100%')
          .height('100%')
        }

        if (this.scrollBarVisible && this.scrollMax > 0 && this.contentHeight > 0) {
          Column() {
            Blank()
              .layoutWeight(Math.max(0.001, this.scrollMax > 0 ? this.scrollY / this.scrollMax : 0))
            Row()
              .width(8)
              .height(Math.max(40, Math.min(this.contentHeight * 0.6,
                this.contentHeight * this.contentHeight / (this.scrollMax + this.contentHeight))))
              .backgroundColor('#FF5B9BFF')
              .borderRadius(3)
              .gesture(
                PanGesture()
                  .onActionStart(() => {
                    this.scrollPanLast = 0;
                  })
                  .onActionUpdate((event: GestureEvent) => {
                    const delta: number = event.offsetY - this.scrollPanLast;
                    this.scrollPanLast = event.offsetY;
                    GeckoViewBoot.scroll(0, delta * 3, this.contentWidth / 2, this.contentHeight / 2);
                  })
              )
            Blank()
              .layoutWeight(Math.max(0.001, this.scrollMax > 0 ? 1 - this.scrollY / this.scrollMax : 1))
          }
          .width('100%')
          .height('100%')
          .alignItems(HorizontalAlign.End)
          .hitTestBehavior(HitTestMode.Transparent)
        }

        if (this.inputVisible) {
          Column({ space: 8 }) {
            Text('Webpage input')
              .fontSize(14)
              .fontColor('#E6E6F0')
            TextInput({ text: this.inputTextValue })
              .height(36)
              .fontSize(14)
              .backgroundColor('#12121A')
              .fontColor('#FFFFFF')
              .onChange((value: string) => {
                this.inputTextValue = value;
              })
            Row({ space: 8 }) {
              Button('OK')
                .fontSize(13)
                .backgroundColor('#4C6FFF')
                .fontColor('#FFFFFF')
                .onClick(() => {
                  this.submitWebInput();
                })
              Button('Cancel')
                .fontSize(13)
                .backgroundColor('#2A2A3A')
                .fontColor('#E6E6F0')
                .onClick(() => {
                  this.inputVisible = false;
                })
            }
          }
          .width(340)
          .padding(12)
          .backgroundColor('#1C1C26')
          .borderRadius(10)
          .position({ x: 80, y: 140 })
        }

        if (this.loadError.length > 0) {
          Column({ space: 14 }) {
            Text('Page failed to load')
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .fontColor('#E6E6F0')
            Text(this.loadError)
              .fontSize(13)
              .fontColor('#A0A0B8')
              .textAlign(TextAlign.Center)
              .maxLines(3)
            Row({ space: 12 }) {
              Button('Retry')
                .fontSize(14)
                .backgroundColor('#4C6FFF')
                .fontColor('#FFFFFF')
                .onClick(() => {
                  this.retryLoad();
                })
              Button('Back to start page')
                .fontSize(14)
                .backgroundColor('#2A2A3A')
                .fontColor('#E6E6F0')
                .onClick(() => {
                  this.goHome();
                })
            }
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .padding(24)
          .backgroundColor('#F2101014')
        }
        if (this.zenPaneMode !== 'none' && !this.fullscreenUi) {
          ZenPreviewPane({
            url: this.zenPaneUrl,
            mode: this.zenPaneMode,
            title: this.zenPaneUrl,
            onClose: () => {
              this.closeZenPane();
            },
            onOpenInTab: (url: string) => {
              this.openZenPaneInTab(url);
            }
          })
            .width('48%')
            .height('100%')
            .position({ x: '51%', y: 0 })
            .zIndex(30)
        }
      }
      .width('100%')
      .onAreaChange((oldArea: Area, newArea: Area) => {
        this.contentWidth = Number(newArea.width);
        this.contentHeight = Number(newArea.height);
      })
      .layoutWeight(1)
      .margin({ top: (!this.fullscreenUi && !this.compactMode) ? 8 : 0 })
      .backgroundColor((this.themeMode === 'light' ? '#EEEAE0' : '#101319'))
      .borderRadius(this.fullscreenUi ? 0 : 18)
      .border({ width: this.fullscreenUi ? 0 : 1, color: this.themeMode === 'light' ? this.accentColor : '#1FFFFFFF' })
      .clip(true)

      if (this.findVisible && !this.fullscreenUi && !this.compactMode) {
        Row({ space: 8 }) {
          TextInput({ text: this.findQuery, placeholder: 'Find in page' })
            .fontSize(13)
            .height(34)
            .layoutWeight(1)
            .backgroundColor('#1C1C26')
            .fontColor('#E6E6F0')
            .onChange((value: string) => {
              this.findQuery = value;
            })
            .onSubmit(() => {
              this.findNext(false);
            })
          Button('Previous')
            .fontSize(12)
            .height(34)
            .backgroundColor('#2A2A3A')
            .fontColor('#E6E6F0')
            .onClick(() => {
              this.findNext(true);
            })
          Button('Next')
            .fontSize(12)
            .height(34)
            .backgroundColor('#2A2A3A')
            .fontColor('#E6E6F0')
            .onClick(() => {
              this.findNext(false);
            })
          Button('Close')
            .fontSize(12)
            .height(34)
            .backgroundColor('#1C1C26')
            .fontColor('#8A8AA3')
            .onClick(() => {
              this.findVisible = false;
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .backgroundColor('#CC1A1D26')
        .backdropBlur(this.glassActive() ? 20 : 0)
        .border({ width: 1, color: '#22FFFFFF' })
        .borderRadius(16)
        .shadow({ radius: 20, color: '#55000000', offsetY: 8 })
        .margin({ top: 8 })
      }



      if (this.statusMessage.length > 0) {
        Text(this.statusMessage)
          .fontSize(11)
          .fontColor('#D3D0DB')
          .width('100%')
          .padding({ left: 14, right: 14, top: 6, bottom: 6 })
          .backgroundColor('#99181B24')
          .backdropBlur(this.glassActive() ? 18 : 0)
          .borderRadius(12)
          .margin({ top: 6 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }

      if (this.activePanel === PANEL_BOOKMARKS) {
        Column() {
          BookmarksView({
            bookmarks: this.bookmarks,
            privateMode: this.privateMode,
            onOpen: (url: string) => {
              this.navigate(url);
            },
            onRemove: (id: string) => {
              this.removeBookmark(id);
            },
            onRefresh: () => {
              this.refreshPanels();
            }
          })
        }
        .width('100%')
        .height(300)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .backgroundColor('#12151C')
        .borderRadius(16)
        .border({ width: 1, color: '#1FFFFFFF' })
        .margin({ top: 8 })
      } else if (this.activePanel === PANEL_HISTORY) {
        Column() {
          HistoryView({
            entries: this.historyEntries,
            privateMode: this.privateMode,
            onOpen: (url: string) => {
              this.navigate(url);
            },
            onClear: () => {
              this.clearHistory();
            },
            onRefresh: () => {
              this.refreshPanels();
            }
          })
        }
        .width('100%')
        .height(300)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .backgroundColor('#12151C')
        .borderRadius(16)
        .border({ width: 1, color: '#1FFFFFFF' })
        .margin({ top: 8 })
      } else if (this.activePanel === PANEL_DOWNLOADS) {
        Column() {
          DownloadsView({
            records: this.downloadRecords,
            privateMode: this.privateMode,
            onCancel: (id: string) => {
              this.cancelDownload(id);
            },
            onRetry: (id: string) => {
              this.retryDownload(id);
            },
            onOpen: (id: string) => {
              this.viewDownload(id);
            },
            onExport: (id: string) => {
              this.exportDownload(id);
            },
            onClear: () => {
              this.clearDownloads();
            },
            onRefresh: () => {
              this.refreshPanels();
            }
          })
        }
        .width('100%')
        .height(300)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .backgroundColor('#12151C')
        .borderRadius(16)
        .border({ width: 1, color: '#1FFFFFFF' })
        .margin({ top: 8 })
      } else if (this.activePanel === PANEL_SETTINGS) {
        Column() {
          SettingsView({
            javascriptEnabled: this.javascriptEnabled,
            imagesEnabled: this.imagesEnabled,
            doNotTrack: this.doNotTrack,
            privateByDefault: this.privateByDefault,
            popupWindowsEnabled: this.popupWindowsEnabled,
            searchEngine: this.searchEngine,
            accountName: this.accountName,
            engineLabel: this.engineLabel,
            uaMode: this.uaMode,
            dataActionStatus: this.dataActionStatus,
            drmProbeStatus: this.drmProbeStatus,
            themeMode: this.themeMode,
            accentColor: this.accentColor,
            onToggleJavascript: (enabled: boolean) => {
              this.javascriptEnabled = enabled;
              this.settings.setJavascriptEnabled(enabled);
            },
            onToggleImages: (enabled: boolean) => {
              this.imagesEnabled = enabled;
              this.settings.setImagesEnabled(enabled);
            },
            onToggleDoNotTrack: (enabled: boolean) => {
              this.doNotTrack = enabled;
              this.settings.setDoNotTrackEnabled(enabled);
            },
            onTogglePrivateByDefault: (enabled: boolean) => {
              this.privateByDefault = enabled;
              this.settings.setPrivateByDefault(enabled);
            },
            onTogglePopupWindows: (enabled: boolean) => {
              this.popupWindowsEnabled = enabled;
              this.settings.setPopupWindowsEnabled(enabled);
              this.applyPopupPrefs();
            },
            onUaModeChange: (mode: string) => {
              this.setUaMode(mode);
            },
            onClearHistory: () => {
              this.clearBrowsingData('history');
            },
            onClearCache: () => {
              this.clearBrowsingData('cache');
            },
            onClearCookies: () => {
              this.clearBrowsingData('cookies');
            },
            onChangeSearchEngine: (value: string) => {
              this.searchEngine = value;
              this.settings.setSearchEngine(value);
            },
            onExportData: () => {
              this.exportData();
            },
            onImportData: () => {
              this.importData();
            },
            onOpenDiagnostics: () => {
              this.openDiagnostics();
            },
            onRunDrmProbe: () => {
              this.runDrmCapabilityProbe();
            },
            onThemeChange: (mode: string) => {
              this.setThemeMode(mode);
            },
            onAccentChange: (value: string) => {
              this.setAccentColor(value);
            }
          })
        }
        .width('100%')
        .height(360)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .backgroundColor('#12151C')
        .borderRadius(16)
        .border({ width: 1, color: '#1FFFFFFF' })
        .margin({ top: 8 })
      } else if (this.activePanel === PANEL_ZEN) {
        Column() {
          ZenFeaturesView({
            currentUrl: this.currentUrl,
            paneMode: this.zenPaneMode,
            paneUrl: this.zenPaneUrl,
            modCss: this.zenModsCss,
            syncStatus: this.dataActionStatus,
            onOpenPane: (mode: string, url: string) => {
              this.openZenPane(mode, url);
            },
            onClosePane: () => {
              this.closeZenPane();
            },
            onApplyMods: (css: string) => {
              this.applyZenModsFromPanel(css);
            },
            onClearMods: () => {
              this.clearZenMods();
            },
            onExportSync: () => {
              this.exportData();
            },
            onImportSync: () => {
              this.importData();
            },
            onOpenExtensionStore: () => {
              this.openExtensionStore();
            }
,
            onOpenWidevinePlayer: () => {
              this.openWidevinePlayer();
            }
          })
        }
        .width('100%')
        .height(360)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .backgroundColor('#12151C')
        .borderRadius(16)
        .border({ width: 1, color: '#1FFFFFFF' })
        .margin({ top: 8 })
      }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Transparent)
      .padding({
        left: this.fullscreenUi ? 0 : (this.compactMode ? 10 : ZEN_SIDEBAR_WIDTH + 8),
        right: this.fullscreenUi ? 0 : 10,
        top: this.fullscreenUi ? 0 : Math.max(10, this.titleButtonTop + this.titleButtonHeight + 8),
        bottom: this.fullscreenUi ? 0 : 10
      })

      if (!this.fullscreenUi && this.compactMode && !this.sidebarOverlayOpen) {
        Column() {
        }
        .width(18)
        .height('100%')
        .backgroundColor('#05000000')
        .onHover((isHover: boolean) => {
          if (isHover) {
            this.openSidebarOverlay();
          }
        })
        .onClick(() => {
          this.openSidebarOverlay();
        })
        this.compactHandle()
      }

      if (!this.fullscreenUi && this.compactMode && this.sidebarOverlayOpen) {
        Column() {
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#45000000')
        .onClick(() => {
          this.closeSidebarOverlay();
        })
        .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut }))
      }

      if (!this.fullscreenUi && (!this.compactMode || this.sidebarOverlayOpen)) {
        Column() {
          ZenSidebar({
            workspaces: this.workspaces,
            activeWorkspaceId: this.activeWorkspaceId,
            tabs: this.tabs,
            activeTabId: this.activeTabId,
            privateMode: this.privateMode,
            compactOverlay: this.compactMode,
            activePanel: this.activePanel,
            url: this.currentUrl,
            canGoBack: this.canGoBack,
            canGoForward: this.canGoForward,
            loading: this.loading,
            findVisible: this.findVisible,
            zoomLevel: this.zoomLevel,
            accentColor: this.sidebarAccentColor(),
            addressFocusNonce: this.addressFocusNonce,
            onNavigate: (input: string) => {
              this.showSuggestions = false;
              this.navigate(input);
            },
            onInput: (text: string) => {
              this.onAddressInput(text);
            },
            onBack: () => {
              this.back();
            },
            onForward: () => {
              this.forward();
            },
            onReload: () => {
              this.reload();
            },
            onStop: () => {
              this.stopLoading();
            },
            onBookmark: () => {
              this.addCurrentBookmark();
            },
            onToggleFind: () => {
              this.findVisible = !this.findVisible;
            },
            onOpenInput: () => {
              this.inputVisible = true;
            },
            onZoomOut: () => {
              this.zoomBy(-0.1);
            },
            onZoomIn: () => {
              this.zoomBy(0.1);
            },
            onSelectTab: (tabId: string) => {
              this.selectTabById(tabId);
            },
            onCloseTab: (tabId: string) => {
              this.closeBrowserTab(tabId);
            },
            onNewTab: () => {
              this.openNewTabInWorkspace(this.activeWorkspaceId);
            },
            onSelectWorkspace: (workspaceId: string) => {
              this.switchWorkspace(workspaceId);
            },
            onCreateWorkspace: (name: string) => {
              this.createWorkspace(name);
            },
            onOpenPanel: (panel: string) => {
              this.openPanel(panel);
            },
            onOpenDonate: () => {
              this.openAppFactoryDonate();
            },
            onToggleCompact: () => {
              this.toggleCompactMode();
            },
            onTogglePrivate: () => {
              this.togglePrivateMode();
            },
            onCloseOverlay: () => {
              this.closeSidebarOverlay();
            },
            onHoverChange: (hovering: boolean) => {
              this.onSidebarHoverChange(hovering);
            }
          })
        }
        .width(ZEN_SIDEBAR_WIDTH)
        .height('100%')
        .backgroundColor(this.themeMode === 'light' ? '#0A0D14' : Color.Transparent)
        .invert(this.themeMode === 'light' ? 1 : 0)
        .transition(TransitionEffect.OPACITY.animation({ duration: 220, curve: Curve.EaseOut })
          .combine(TransitionEffect.translate({ x: -24 }).animation({ duration: 220, curve: Curve.EaseOut })))
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Transparent)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .onMouse((event: MouseEvent) => {
      if (this.fullscreenUi) {
        this.showFullscreenNotice();
      }
    })
    .onKeyEvent((event: KeyEvent) => {
      return this.handleGlobalKeyEvent(event);
    })
    // Window-level shortcut: responds regardless of which child has focus while
    // this window is focused, and takes precedence over the bubbling onKeyEvent
    // path. The lower-level handlers remain as fallbacks.
    .keyboardShortcut(FunctionKey.F11, [], () => {
      this.toggleFullscreenFromKey();
    })
    .keyboardShortcut(FunctionKey.F5, [], () => {
      this.reload();
    })
    .keyboardShortcut('t', [ModifierKey.CTRL], () => {
      this.runShortcut('newTab');
    })
    .keyboardShortcut('l', [ModifierKey.CTRL], () => {
      this.runShortcut('focusAddress');
    })
    .keyboardShortcut('w', [ModifierKey.CTRL], () => {
      this.runShortcut('closeTab');
    })
    .keyboardShortcut('r', [ModifierKey.CTRL], () => {
      this.runShortcut('reload');
    })
    .keyboardShortcut('r', [ModifierKey.CTRL, ModifierKey.SHIFT], () => {
      this.runShortcut('reload');
    })
    .keyboardShortcut('f', [ModifierKey.CTRL], () => {
      this.runShortcut('find');
    })
    .keyboardShortcut('d', [ModifierKey.CTRL], () => {
      this.runShortcut('bookmark');
    })
    .keyboardShortcut('h', [ModifierKey.CTRL], () => {
      this.openPanel(PANEL_HISTORY);
    })
    .keyboardShortcut('j', [ModifierKey.CTRL], () => {
      this.openPanel(PANEL_DOWNLOADS);
    })
  }
}

/** Sequenced page-title event published by EntryAbility. */
interface TitleEvent {
  seq: number;
  session: string;
  title: string;
  url: string;
}

interface WebPopupInfo {
  id: number;
  url: string;
}

interface ArkPopupInfo {
  id: string;
  url: string;
}

interface DownloadEvent {
  type: string;
  id: number;
  url?: string;
  filename?: string;
  totalBytes?: number;
  receivedBytes?: number;
  path?: string;
  errorCode?: string;
}

interface PickerRequest {
  id: number;
  mode: string;
  title?: string;
  mimeTypes?: Array<string>;
  suffixes?: Array<string>;
}

interface PickerEvent {
  id: number;
  req: string;
}

interface MenuAnchor {
  x: number;
  y: number;
  w: number;
  h: number;
}

interface MenuItem {
  kind: string;
  id: number;
  label: string;
  accel: string;
  icon?: string;
  disabled: boolean;
  checked: boolean;
  hidden: boolean;
  items?: Array<MenuItem>;
}

interface MenuPayload {
  menuId: number;
  title?: string;
  anchor?: MenuAnchor;
  point?: boolean;
  items: Array<MenuItem>;
}

class MenuRow {
  kind: string = 'item';
  hasChildren: boolean = false;
  expanded: boolean = false;
  id: number = 0;
  label: string = '';
  accel: string = '';
  disabled: boolean = false;
  checked: boolean = false;
  depth: number = 0;
}

interface ScrollInfo {
  y: number;
  max: number;
}

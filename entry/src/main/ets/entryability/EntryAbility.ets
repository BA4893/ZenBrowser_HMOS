import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { webview } from '@kit.ArkWeb';
import { fileIo as fs } from '@kit.CoreFileKit';
import { GeckoViewBoot, GeckoViewHandlers } from 'gecko';
import { GeckoEngine } from 'gecko';
import { SessionStore } from '../service/SessionStore';
import { SettingsRepository } from '../data/SettingsRepository';
import { initUiLanguage } from '../common/I18n';

const DOMAIN = 0x0000;





const BENCH_PAGE_HTML: string = '<html><head><title>bench</title></head><body><script>function ms(f){var t=performance.now();f();return Math.round(performance.now()-t);}function fib(n){return n<2?n:fib(n-1)+fib(n-2);}function run(){var r=[];for(var k=0;k<3;k++){var a=ms(function(){fib(27);});var b=ms(function(){var o={x:0};for(var i=0;i<5000000;i++){o.x+=i;}});var c=ms(function(){var a=[];for(var i=0;i<1000000;i++){a.push(i);}a.map(function(v){return v*2;}).reduce(function(p,q){return p+q;},0);});var d=ms(function(){var s="";for(var i=0;i<50000;i++){s+="ab";}s.split("").join("");});r.push("fib="+a+",obj="+b+",arr="+c+",str="+d);}document.title="BENCH "+r.join(" | ");}setTimeout(run,800);</script></body></html>';


const DEMO_PAGE_HTML: string = '<html><head><title>P1 demo</title></head><body style="font-size:26px;padding:36px"><p><a href="https://example.com/">Example link</a></p><p><a href="https://example.com/?blank=1" target="_blank">Open link in new tab</a></p><p><img id="img" src="data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNDAiIGhlaWdodD0iMjQwIj48cmVjdCB3aWR0aD0iMjQwIiBoZWlnaHQ9IjI0MCIgZmlsbD0iIzRDNkZGRiIvPjxjaXJjbGUgY3g9IjEyMCIgY3k9IjEyMCIgcj0iNjAiIGZpbGw9IiNGRkQxNjYiLz48dGV4dCB4PSIxMjAiIHk9IjEzMCIgZm9udC1zaXplPSIyOCIgdGV4dC1hbmNob3I9Im1pZGRsZSIgZmlsbD0iIzEyMTIxQSI+SU1HPC90ZXh0Pjwvc3ZnPg==" width="240" height="240"></p><p><video id="v" src="__VIDEO__" autoplay loop muted playsinline controls width="640" height="360"></video></p><p><input type="text" id="t" placeholder="ime test" style="font-size:26px;width:620px"></p><p><input type="file" id="f" style="font-size:26px;width:620px"></p><p><select id="s" style="font-size:26px;padding:10px"><option>AAA</option><option>BBB</option><option>CCC</option></select></p><p><button onclick="dl()" style="font-size:26px;padding:16px">Download test</button></p><p><button onclick="fs()" style="font-size:26px;padding:16px">Fullscreen test</button></p><script>function dl(){var b=new Blob(["hello-download"],{type:"text/plain"});var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download="hello.txt";document.body.appendChild(a);a.click();}function fs(){document.documentElement.requestFullscreen();}</script></body></html>';

// Gecko generic sans-serif defaults for the HarmonyOS Sans families installed
// under /system/fonts. Set both the single-name and name-list prefs so CSS
// `font-family: sans-serif` resolves to HarmonyOS Sans on the first page load.
// SC/TC variants follow the Latin face so CJK glyphs use the matching regional
// cut instead of falling through to Noto.
const GECKO_HARMONYOS_SANS_PREFS: string =
  'user_pref("font.name.sans-serif.x-western", "HarmonyOS Sans");\n' +
  'user_pref("font.name-list.sans-serif.x-western", "HarmonyOS Sans, HarmonyOS Sans SC");\n' +
  'user_pref("font.name.sans-serif.x-unicode", "HarmonyOS Sans");\n' +
  'user_pref("font.name-list.sans-serif.x-unicode", "HarmonyOS Sans, HarmonyOS Sans SC, HarmonyOS Sans TC");\n' +
  'user_pref("font.name.sans-serif.x-cyrillic", "HarmonyOS Sans");\n' +
  'user_pref("font.name-list.sans-serif.x-cyrillic", "HarmonyOS Sans, HarmonyOS Sans SC, HarmonyOS Sans TC");\n' +
  'user_pref("font.name.sans-serif.zh-CN", "HarmonyOS Sans SC");\n' +
  'user_pref("font.name-list.sans-serif.zh-CN", "HarmonyOS Sans SC, HarmonyOS Sans");\n' +
  'user_pref("font.name.sans-serif.zh-TW", "HarmonyOS Sans TC");\n' +
  'user_pref("font.name-list.sans-serif.zh-TW", "HarmonyOS Sans TC, HarmonyOS Sans");\n' +
  'user_pref("font.name.sans-serif.zh-HK", "HarmonyOS Sans TC");\n' +
  'user_pref("font.name-list.sans-serif.zh-HK", "HarmonyOS Sans TC, HarmonyOS Sans");\n';

// Background power saving for the active web page. requestAnimationFrame is
// queued while the ability is backgrounded and restarted on resume; running
// CSS/Web Animations are paused and replayed. Audio/video playback and timers
// are deliberately left alone so music and normal browser semantics survive.
const WEB_BACKGROUND_PAUSE_JS: string =
  `(function(){try{if(window.__zenBgPaused)return 'already';` +
  `var s=window.__zenBgPaused={raf:[],anim:[]};` +
  `s.rafFn=window.requestAnimationFrame;s.cafFn=window.cancelAnimationFrame;` +
  `window.requestAnimationFrame=function(cb){s.raf.push(cb);return 0;};` +
  `try{var all=document.getAnimations?document.getAnimations():[];` +
  `for(var i=0;i<all.length;i++){var a=all[i];` +
  `if(a.playState==='running'){s.anim.push(a);a.pause();}}}` +
  `catch(e){}return 'ok';}catch(e){return 'err '+e;}})()`;

const WEB_BACKGROUND_RESUME_JS: string =
  `(function(){try{var s=window.__zenBgPaused;if(!s)return 'not-paused';` +
  `window.requestAnimationFrame=s.rafFn;window.cancelAnimationFrame=s.cafFn;` +
  `delete window.__zenBgPaused;` +
  `for(var i=0;i<s.anim.length;i++){try{s.anim[i].play();}catch(e){}}` +
  `for(var j=0;j<s.raf.length;j++){try{s.rafFn(s.raf[j]);}catch(e){}}` +
  `return 'resumed '+s.raf.length;}catch(e){return 'err '+e;}})()`;

export default class EntryAbility extends UIAbility {
  private titleSeq: number = 0;
  private menuSeq: number = 0;
  private storageTimerId: number = -1;
  private storageGuardBusy: boolean = false;
  private storageGuardTicks: number = 0;
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // ArkWeb is used only by the sign-in popup, but the engine loads its
    // native libraries synchronously on first Web creation. Warm it once at
    // startup so the login dialog is not left white while initializing.
    try {
      webview.WebviewController.initializeWebEngine();
      webview.WebviewController.setUserAgentClientHintsEnabled(true);
    } catch (err) {
      hilog.warn(DOMAIN, 'ZenLogin', 'ArkWeb preinit failed: %{public}s', JSON.stringify(err));
    }
    // Follow the HarmonyOS PC system language. The lightweight UI dictionary
    // currently has English (fallback) and Simplified Chinese; system-provided
    // pickers and localized resources also follow the system locale.
    initUiLanguage();
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    const perf: boolean = this.paramIsOne(want, 'perf');
    const nojit: boolean = this.paramIsOne(want, 'nojit');
    const store: SessionStore = SessionStore.instance();
    store.configure(this.context.filesDir);
    const unclean: boolean = store.beginEngineRun();
    AppStorage.setOrCreate('engineUnclean', unclean);
    AppStorage.setOrCreate('zenAppForeground', true);
    AppStorage.setOrCreate('zenWindowActive', true);
    AppStorage.setOrCreate('zenWindowVisible', true);
    AppStorage.setOrCreate('zenTitleButtonTop', 0);
    AppStorage.setOrCreate('zenTitleButtonHeight', 0);
    AppStorage.setOrCreate('skipResume', this.paramIsOne(want, 'noresume'));
    AppStorage.setOrCreate('debugCtxMenu', this.paramIsOne(want, 'ctxmenu'));
    AppStorage.setOrCreate('menuAuto', this.paramIsOne(want, 'menuauto'));
    AppStorage.setOrCreate('diagMode', this.paramIsOne(want, 'diag'));
    AppStorage.setOrCreate('softDecode', this.paramIsOne(want, 'swdecode'));
    AppStorage.setOrCreate('nojs', this.paramIsOne(want, 'nojs'));
    AppStorage.setOrCreate('jslog', this.paramIsOne(want, 'jslog'));
    AppStorage.setOrCreate('nowebgl', this.paramIsOne(want, 'nowebgl'));
    AppStorage.setOrCreate('webglOn', this.paramIsOne(want, 'webgl'));
    AppStorage.setOrCreate('nowebgl2', this.paramIsOne(want, 'nowebgl2'));
    AppStorage.setOrCreate('geckoEval', this.stringParam(want, 'eval'));
    const uaModeParam: string = this.stringParam(want, 'ua');
    if (uaModeParam.length > 0) {
      AppStorage.setOrCreate('uaOverride', uaModeParam);
    }
    AppStorage.setOrCreate('stressSeek', this.paramIsOne(want, 'stressseek'));
    AppStorage.setOrCreate('debugCmd', this.paramIsOne(want, 'debugcmd'));
    AppStorage.setOrCreate('noenc', this.paramIsOne(want, 'noenc'));
    AppStorage.setOrCreate('restoreCookies', this.paramIsOne(want, 'restorecookies'));
    AppStorage.setOrCreate('noBlock', this.paramIsOne(want, 'noblock'));
    AppStorage.setOrCreate('h2off', this.paramIsOne(want, 'h2off'));
    AppStorage.setOrCreate('webgl2On', this.paramIsOne(want, 'webgl2'));
    AppStorage.setOrCreate('nocache', this.paramIsOne(want, 'nocache'));
    AppStorage.setOrCreate('nocachemem', this.paramIsOne(want, 'nocachemem'));
    AppStorage.setOrCreate('nozip', this.paramIsOne(want, 'nozip'));
    AppStorage.setOrCreate('searchMobile', this.paramIsOne(want, 'searchmobile'));
    AppStorage.setOrCreate('nocachedisk', this.paramIsOne(want, 'nocachedisk'));
    AppStorage.setOrCreate('nohevc', this.paramIsOne(want, 'nohevc'));
    try {
      const flag = `${this.context.filesDir}/hwdecode.off`;
      if (this.paramIsOne(want, 'swdecode')) {
        const f = fs.openSync(flag, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
        fs.closeSync(f);
      } else {
        fs.unlinkSync(flag);
      }
    } catch (e) {
      hilog.warn(DOMAIN, 'GeckoBoot', 'hwdecode flag failed: %{public}s', JSON.stringify(e));
    }
    hilog.info(DOMAIN, 'GeckoBoot', 'previous run unclean=%{public}s', `${unclean}`);
    hilog.info(DOMAIN, 'GeckoBoot', 'launch params perf=%{public}s nojit=%{public}s',
      `${perf}`, `${nojit}`);
    this.bootGecko(perf, nojit, this.stringParam(want, 'url'), this.paramIsOne(want, 'demo'), this.paramIsOne(want, 'menutest'), this.paramIsOne(want, 'demo4k'));
    this.startStorageGuard();
  }

  /**
   * M2 headless bring-up: copy the GRE archive (omni.ja) out of the gecko HSP
   * rawfile into the app sandbox, then start XRE_main through libgeckoview.so.
   */
  /** Removes the HTTP disk cache. A truncated/poisoned cache entry for
   *  some hosts (observed with search.bilibili.com) otherwise makes the
   *  document load stop after the first few KB and never finish. */
  private clearHttpCache(): void {
    const cacheDir: string = `${this.context.filesDir}/profile/cache2`;
    try {
      this.deleteDirRecursive(cacheDir);
      hilog.info(DOMAIN, 'GeckoBoot', 'http cache cleared');
    } catch (cacheError) {
      hilog.warn(DOMAIN, 'GeckoBoot', 'http cache clear failed');
    }
  }

  private dirSizeBytes(dirPath: string): number {
    let total: number = 0;
    let names: string[] = [];
    try {
      names = fs.listFileSync(dirPath);
    } catch (e) {
      return 0;
    }
    for (let i = 0; i < names.length; i++) {
      const child: string = dirPath + "/" + names[i];
      try {
        const st = fs.statSync(child);
        if (st.isDirectory()) {
          total += this.dirSizeBytes(child);
        } else {
          total += st.size;
        }
      } catch (e) {
      }
    }
    return total;
  }

  /** Returns the legacy diagnostic artifacts that must not persist in normal
   *  daily use. All file diagnostics are opt-in via --ps diag 1. */
  private debugArtifactPaths(filesDir: string): string[] {
    return [
      filesDir + "/gecko_nspr.txt.moz_log",
      filesDir + "/gecko_nspr.txt",
      filesDir + "/gecko_xre_diag.txt",
      filesDir + "/gecko_debug.txt",
      filesDir + "/ohosdec.log",
      filesDir + "/ohos_diag.txt",
      filesDir + "/wr_probe_dump.txt",
      filesDir + "/before_xre_main",
      filesDir + "/after_xre_main",
      filesDir + "/debugcmd.txt",
      filesDir + "/debugout.txt"
    ];
  }

  private removeDebugArtifacts(filesDir: string): void {
    const paths: string[] = this.debugArtifactPaths(filesDir);
    for (let i = 0; i < paths.length; i++) {
      try {
        if (fs.accessSync(paths[i])) {
          fs.unlinkSync(paths[i]);
        }
      } catch (e) {
      }
    }
  }

  /** Bounds regenerable storage. Normal daily runs delete legacy diagnostic
   *  files and trim the HTTP disk cache; cookie/bookmark/history databases are
   *  never touched here. Diagnostic mode keeps files for取证 but still trims
   *  the cache. */
  private cleanupStorage(keepDiag: boolean): void {
    const filesDir: string = this.context.filesDir;
    if (!keepDiag) {
      this.removeDebugArtifacts(filesDir);
    }
    const cacheDir: string = filesDir + "/profile/cache2";
    try {
      const cacheBytes: number = this.dirSizeBytes(cacheDir);
      if (cacheBytes > 512 * 1024 * 1024) {
        this.deleteDirRecursive(cacheDir);
        hilog.info(DOMAIN, "GeckoBoot", "cache2 trimmed: %{public}d bytes", cacheBytes);
      }
    } catch (e) {
    }
    // File-picker uploads are copied into cacheDir/picked_*. A previous
    // session's copies are safe to remove at startup; within a running session
    // the runtime guard leaves them alone so an in-flight upload is not broken.
    try {
      const appCache: string = this.context.cacheDir;
      if (appCache !== undefined && appCache.length > 0 && appCache !== filesDir) {
        const names: string[] = fs.listFileSync(appCache);
        for (let i = 0; i < names.length; i++) {
          if (names[i].indexOf('picked_') === 0) {
            const pickedPath: string = appCache + '/' + names[i];
            try {
              if (fs.statSync(pickedPath).isDirectory()) {
                this.deleteDirRecursive(pickedPath);
              } else {
                fs.unlinkSync(pickedPath);
              }
            } catch (pickedError) {
            }
          }
        }
      }
    } catch (e) {
    }
  }

  /** Runtime storage watchdog. Runs while the app lives so a long video
   *  session cannot accumulate tens of GB in logs or HTTP cache between
   *  launches. Only regenerable files are removed. */
  private storageGuardTick(): void {
    if (this.storageGuardBusy) {
      return;
    }
    this.storageGuardBusy = true;
    this.storageGuardTicks += 1;
    const started: number = Date.now();
    try {
      const filesDir: string = this.context.filesDir;
      const diagOn: boolean = AppStorage.get<boolean>('diagMode') === true;
      if (!diagOn) {
        this.removeDebugArtifacts(filesDir);
      }
      const cacheDir: string = filesDir + "/profile/cache2";
      let cacheBytes: number = 0;
      try {
        cacheBytes = this.dirSizeBytes(cacheDir);
      } catch (e) {
      }
      if (cacheBytes > 512 * 1024 * 1024) {
        this.deleteDirRecursive(cacheDir);
        hilog.info(DOMAIN, "GeckoBoot", "storage guard: cache2 trimmed %{public}d bytes", cacheBytes);
        cacheBytes = 0;
      }
      // The app cache directory walk is a full recursive scan; the large
      // cache2 check above runs on every tick, but this secondary check only
      // needs to run every ~16 minutes. Avoid traversing all of filesDir on
      // every timer tick just for a diagnostic total.
      if (this.storageGuardTicks % 8 === 0) {
        const cacheRoot: string = this.context.cacheDir;
        if (cacheRoot !== undefined && cacheRoot.length > 0 && cacheRoot !== filesDir) {
          try {
            const cacheRootBytes: number = this.dirSizeBytes(cacheRoot);
            if (cacheRootBytes > 256 * 1024 * 1024) {
              const names: string[] = fs.listFileSync(cacheRoot);
              for (let i = 0; i < names.length; i++) {
                if (names[i] === "rawheap" || names[i].indexOf("picked_") === 0) {
                  continue;
                }
                this.deleteDirRecursive(cacheRoot + "/" + names[i]);
              }
              hilog.info(DOMAIN, "GeckoBoot", "storage guard: app cacheDir trimmed %{public}d bytes", cacheRootBytes);
            }
          } catch (e) {
          }
        }
      }
      const elapsed: number = Date.now() - started;
      hilog.info(DOMAIN, "GeckoBoot",
        "storage guard tick: cache2KB=%{public}d diag=%{public}s ms=%{public}d",
        Math.round(cacheBytes / 1024), diagOn ? "on" : "off", elapsed);
    } catch (e) {
      hilog.warn(DOMAIN, "GeckoBoot", "storage guard tick failed");
    }
    this.storageGuardBusy = false;
  }

  private startStorageGuard(): void {
    if (this.storageTimerId >= 0) {
      return;
    }
    this.storageTimerId = setInterval(() => {
      this.storageGuardTick();
    }, 120000);
  }

  private stopStorageGuard(): void {
    if (this.storageTimerId >= 0) {
      clearInterval(this.storageTimerId);
      this.storageTimerId = -1;
    }
  }

  private deleteDirRecursive(dirPath: string): void {
    let names: string[] = [];
    try {
      names = fs.listFileSync(dirPath);
    } catch (listError) {
      return;
    }
    for (let i = 0; i < names.length; i++) {
      const child: string = dirPath + '/' + names[i];
      try {
        if (fs.statSync(child).isDirectory()) {
          this.deleteDirRecursive(child);
        } else {
          fs.unlinkSync(child);
        }
      } catch (itemError) {
      }
    }
    try {
      fs.rmdirSync(dirPath);
    } catch (rmError) {
    }
  }

  private bootGecko(perf: boolean, nojit: boolean, overrideUrl: string, demo: boolean, menuTest: boolean, demo4k: boolean): void {
    try {
      // Gecko is now a HAR compiled into the entry HAP, so its rawfile is part
      // of the entry module's resource table. Keep a fallback for older HSP
      // builds where createModuleContext('gecko') is required.
      let bytes: Uint8Array;
      try {
        const moduleContext = this.context.createModuleContext('gecko');
        bytes = moduleContext.resourceManager.getRawFileContentSync('omni.ja');
      } catch (moduleContextError) {
        bytes = this.context.resourceManager.getRawFileContentSync('omni.ja');
      }
      const dir = this.context.filesDir + '/gecko';
      if (!fs.accessSync(dir)) {
        fs.mkdirSync(dir);
      }
      const target = dir + '/omni.ja';
      const file = fs.openSync(target, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(file.fd, bytes.buffer as ArrayBuffer);
      fs.closeSync(file);
      hilog.info(DOMAIN, 'GeckoBoot', 'omni.ja copied bytes=%{public}d -> %{public}s', bytes.length, target);
      // Stage the Zen start page in the sandbox. Gecko loads it as the
      // startup URL and the shell maps that local address back to about:newtab.
      const zenStartUrl: string = this.stageZenStartPage(this.context.filesDir);
      // Register ALL engine callbacks BEFORE starting XRE_main; publish events
      // through AppStorage for the UI (address bar / IME focus).
      const handlers: GeckoViewHandlers = {
        onUrl: (sessionId: string, url: string) => {
          AppStorage.setOrCreate('geckoUrl', url);
          AppStorage.setOrCreate('geckoSession', sessionId);
        },
        onPageLoad: (sessionId: string, state: string) => {
          AppStorage.setOrCreate('geckoPageLoad', state);
        },
        onProgress: (progress: number) => {
          AppStorage.setOrCreate('geckoProgress', progress);
        },
        onIme: (state: string) => {
          AppStorage.setOrCreate('geckoImeState', state);
        },
        onMenu: (json: string) => {
          this.menuSeq += 1;
          AppStorage.setOrCreate('geckoMenu', json);
          AppStorage.setOrCreate('geckoMenuSeq', this.menuSeq);
        },
        onDownload: (json: string) => {
          AppStorage.setOrCreate('geckoDownload', json);
        },
        onFilePicker: (json: string, callbackId: number) => {
          AppStorage.setOrCreate('geckoFilePicker', JSON.stringify({ id: callbackId, req: json }));
        },
        onFullscreen: (fullscreen: boolean) => {
          AppStorage.setOrCreate('geckoFullscreen', fullscreen);
        },
        onTitle: (title: string, url: string, session: string) => {
          // Popup control events carry an empty title. They must pass this
          // relay or BrowserPage never sees __arkpopup__ / __popup__ and the
          // sign-in dialog is never opened.
          if (title.length > 0 || session === '__opentab__' || session === '__scroll__' ||
            session === '__arkpopup__' || session === '__arkpopupnav__' ||
            session === '__popup__' || session === '__popupclose__') {
            // Sequence makes every event distinct even for equal titles.
            this.titleSeq += 1;
            AppStorage.setOrCreate('geckoTitleEvent', JSON.stringify({
              seq: this.titleSeq,
              session: session,
              title: title,
              url: url
            }));
          }
        }
      };
      GeckoViewBoot.registerAll(handlers);
      if (menuTest) {
        const sample: string = '{"menuId":9001,"title":"","anchor":{"x":260,"y":180,"w":0,"h":0},"items":[' +
          '{"kind":"item","id":1,"label":"Reload page","accel":"Ctrl+R","disabled":false,"checked":false,"hidden":false,"items":[]},' +
          '{"kind":"item","id":2,"label":"Copy link","accel":"Ctrl+C","disabled":false,"checked":false,"hidden":false,"items":[]},' +
          '{"kind":"separator","id":0,"label":"","accel":"","disabled":false,"checked":false,"hidden":false,"items":[]},' +
          '{"kind":"checkbox","id":3,"label":"Show toolbar","accel":"","disabled":false,"checked":true,"hidden":false,"items":[]},' +
          '{"kind":"item","id":4,"label":"Disabled item example","accel":"","disabled":true,"checked":false,"hidden":false,"items":[]}' +
          ']}';
        setTimeout(() => {
          this.menuSeq += 1;
          AppStorage.setOrCreate('geckoMenu', sample);
          AppStorage.setOrCreate('geckoMenuSeq', this.menuSeq);
          hilog.info(DOMAIN, 'GeckoBoot', 'menu test payload injected');
        }, 2500);
      }
      // Port patch (nsAppRunner.cpp OHOS branch) appends "/omni.ja" to the
      // -greomni path, so we must pass the DIRECTORY, not the file.
      // Engine startup page. Tab 0 of the ArkTS tab strip is bound to this
      // engine browser index (0).
      // Only clear the Gecko chrome-script cache when omni.ja content changed,
      // so cold starts stay fast after the first run of a given build.
      const stamp: string = this.omniStamp(bytes);
      const stampFile = dir + '/omni.stamp';
      let previousStamp: string = '';
      try {
        if (fs.accessSync(stampFile)) {
          previousStamp = fs.readTextSync(stampFile).trim();
        }
      } catch (error) {
        previousStamp = '';
      }
      if (previousStamp !== stamp) {
        this.clearStartupCache(`${this.context.filesDir}/profile`);
        try {
          const stampFd = fs.openSync(stampFile, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
          fs.writeSync(stampFd.fd, stamp);
          fs.closeSync(stampFd);
          hilog.info(DOMAIN, 'GeckoBoot', 'omni stamp updated: %{public}s', stamp);
        } catch (error) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'stamp write failed: %{public}s', JSON.stringify(error));
        }
      } else {
        hilog.info(DOMAIN, 'GeckoBoot', 'omni unchanged, startupCache kept');
      }
      let startUrl: string = zenStartUrl.length > 0 ? zenStartUrl : 'https://example.com/';
      if (demo || demo4k) {
        // copy bundled test clip so the demo page has a local H.264 source
        const clipName: string = demo4k ? 'test4k.mp4' : 'test720.mp4';
      const clipPath: string = this.context.filesDir + '/' + clipName;
        try {
          const clip: Uint8Array = this.context.resourceManager.getRawFileContentSync(clipName);
          const fd = fs.openSync(clipPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
          fs.writeSync(fd.fd, clip.buffer);
          fs.closeSync(fd);
        } catch (clipError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'clip copy failed');
        }
        const demoHtml: string = DEMO_PAGE_HTML.replace('__VIDEO__', 'file://' + clipPath);
        const demoPath: string = this.context.filesDir + '/demo.html';
        try {
          const demoFd = fs.openSync(demoPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
          fs.writeSync(demoFd.fd, demoHtml);
          fs.closeSync(demoFd);
        } catch (demoError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'demo write failed');
        }
        startUrl = 'file://' + demoPath;
      }
      if (overrideUrl.length > 0) {
        startUrl = overrideUrl;
        hilog.info(DOMAIN, 'GeckoBoot', 'url override: %{public}s', startUrl);
      }
      if (perf) {
        const benchPath: string = this.context.filesDir + '/bench.html';
        try {
          const benchFd = fs.openSync(benchPath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
          fs.writeSync(benchFd.fd, BENCH_PAGE_HTML);
          fs.closeSync(benchFd);
          hilog.info(DOMAIN, 'GeckoBoot', 'bench page written: %{public}s', benchPath);
        } catch (benchError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'bench write failed: %{public}s', JSON.stringify(benchError));
        }
        startUrl = 'file://' + benchPath;
      }
      const engineArgs: string = nojit ? '--airweb-force-no-jit' : '';
      if (AppStorage.get<boolean>('diagMode') === true) {
        setTimeout(() => {
          const files: string[] = ['ohosdec.log', 'gecko_debug.txt'];
          for (let fi = 0; fi < files.length; fi++) {
            const tail: string = GeckoEngine.readLogTail(`${this.context.filesDir}/${files[fi]}`, 20000);
            for (let i = 0; i < tail.length; i += 1000) {
              hilog.info(DOMAIN, 'Diag', '%{public}s', tail.substring(i, i + 1000));
            }
          }
        }, 9000);
      }
      // Enable the port's native-menu overlay path once XPCOM/prefs are ready.
      setTimeout(() => {
        try {
          GeckoViewBoot.setBoolPref('ohos.menu.native_overlay', true);
          // Let APZ consume real multi-touch (touchscreen) and synthetic
          // multi-touch (touchpad pinch) for native pinch zoom. Many touch
          // sites opt out of zoom with user-scalable=no / touch-action; honor
          // the browser accessibility behavior and let pinch zoom through.
          GeckoViewBoot.setBoolPref('apz.allow_zooming', true);
          GeckoViewBoot.setBoolPref('browser.ui.zoom.force-user-scalable', true);
          // OHOS has no GTK/Windows touchscreen autodetection, so Gecko's
          // default "autodetect" leaves W3C touch events disabled. It is a
          // real touch device: enable the touch/pointer multi-touch web APIs.
          GeckoViewBoot.setIntPref('dom.w3c_touch_events.enabled', 1);
          // Pointer Events drives two-pointer pinch/zoom pages (MDN Pinch
          // zoom gestures). Explicitly enable pointer events and their default
          // touch implicit capture for the OHOS build.
          GeckoViewBoot.setBoolPref('dom.w3c_pointer_events.enabled', true);
          GeckoViewBoot.setBoolPref('dom.w3c_pointer_events.implicit_capture', true);
          // GeckoView defaults to 1 (current window); the single-window port
          // needs 3 (new tab) so window.open reaches its popup tab path.
          GeckoViewBoot.setIntPref('browser.link.open_newwindow', 3);
    if (AppStorage.get<boolean>('nojs') === true) {
      GeckoViewBoot.setBoolPref('javascript.enabled', false);
    }
    if (AppStorage.get<boolean>('jslog') === true) {
      GeckoViewBoot.setBoolPref('devtools.console.stdout.content', true);
      GeckoViewBoot.setBoolPref('devtools.console.stdout.chrome', true);
      GeckoViewBoot.setBoolPref('browser.dom.window.dump.enabled', true);
      GeckoViewBoot.setBoolPref('javascript.options.jit_trustedprincipals', true);
    }
    // WebGL2 context creation fails on this device (EGL_BAD_PARAMETER, Maleoon GPU);
    // pages that call getContext('webgl2') and abort on failure (e.g. bilibili.com
    // home) render blank. Keep WebGL1, disable WebGL2 by default;
    // pass --ps webgl2 1 to test WebGL2.
    if (AppStorage.get<boolean>('webgl2On') !== true) {
      GeckoViewBoot.setBoolPref('webgl.enable-webgl2', false);
    }

    if (AppStorage.get<boolean>('nohevc') === true) {
      GeckoViewBoot.setBoolPref('media.ohos.hw_decode.hevc', false);
    }
    if (AppStorage.get<boolean>('nowebgl') === true) {
      GeckoViewBoot.setBoolPref('webgl.disabled', true);
    }
    if (AppStorage.get<boolean>('nowebgl2') === true) {
      GeckoViewBoot.setBoolPref('webgl.enable-webgl2', false);
    }




    GeckoViewBoot.setBoolPref('media.ohos.hw_decode', !(AppStorage.get<boolean>('softDecode') === true));
    // The crash FaultLog showed the glean.dispatche thread. This OHOS port has
    // no telemetry pipeline; fully disable Glean/FOG instead of letting its
    // database dispatcher initialize in the unsupported embedding.
    GeckoViewBoot.setBoolPref('toolkit.telemetry.unified', false);
    GeckoViewBoot.setBoolPref('datareporting.healthreport.uploadEnabled', false);
    GeckoViewBoot.setBoolPref('datareporting.policy.dataSubmissionEnabled', false);
    GeckoViewBoot.setBoolPref('telemetry.fog.init_on_shutdown', false);
          GeckoViewBoot.setBoolPref('ohos.menu.autotest', AppStorage.get<boolean>('menuAuto') === true);
          try {
            const codecs: string = GeckoEngine.codecProbe();
            hilog.info(DOMAIN, 'GeckoBoot', 'video decoders: %{public}s', codecs.substring(0, 1500));
          } catch (probeError) {
            hilog.warn(DOMAIN, 'GeckoBoot', 'codec probe failed');
          }
          hilog.info(DOMAIN, 'GeckoBoot', 'native menu pref enabled');
        } catch (menuPrefError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'native menu pref failed');
        }
      }, 50);
      hilog.info(DOMAIN, 'GeckoBoot', 'engine start url=%{public}s args=%{public}s', startUrl, engineArgs);
      if (AppStorage.get<boolean>('restoreCookies') === true) {
        try {
          const profDir2: string = `${this.context.filesDir}/profile`;
          try {
            fs.mkdirSync(profDir2);
          } catch (mkdirError2) {
          }
          try {
            fs.unlinkSync(profDir2 + '/cookies.sqlite-wal');
          } catch (walError) {
          }
          try {
            fs.unlinkSync(profDir2 + '/cookies.sqlite-shm');
          } catch (shmError) {
          }
          const cookieSrc = fs.openSync('/data/local/tmp/fw_restore/cookies.sqlite', fs.OpenMode.READ_ONLY);
          const cookieDst = fs.openSync(profDir2 + '/cookies.sqlite', fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
          const buf = new ArrayBuffer(65536);
          let copied: number = 0;
          let read: number = 0;
          while ((read = fs.readSync(cookieSrc.fd, buf)) > 0) {
            fs.writeSync(cookieDst.fd, buf.slice(0, read));
            copied += read;
          }
          fs.closeSync(cookieSrc);
          fs.closeSync(cookieDst);
          hilog.info(DOMAIN, 'GeckoBoot', 'cookies restored bytes=%{public}d', copied);
        } catch (restoreError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'cookie restore failed: %{public}s', JSON.stringify(restoreError));
        }
      }
      const diagOn: boolean = AppStorage.get<boolean>('diagMode') === true;
      try {
        const diagFlag: string = `${this.context.filesDir}/diag.on`;
        if (diagOn) {
          const df = fs.openSync(diagFlag, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
          fs.writeSync(df.fd, '1');
          fs.closeSync(df);
        } else {
          try {
            fs.unlinkSync(diagFlag);
          } catch (e) {
          }
        }
      } catch (e) {
      }
      this.cleanupStorage(diagOn);
      // Write profile user.js before Gecko starts so first-page loads are
      // deterministic (runtime setBoolPref runs after the engine has already
      // started and can race the first navigation, e.g. WebGL2 detection).
      try {
        const profDir: string = `${this.context.filesDir}/profile`;
        try {
          fs.mkdirSync(profDir);
        } catch (mkdirError) {
        }
        let allowPopupWindows: boolean = true;
        try {
          const popupSettings: SettingsRepository = new SettingsRepository();
          popupSettings.init(this.context);
          allowPopupWindows = popupSettings.isPopupWindowsEnabled();
        } catch (popupSettingsError) {
          hilog.warn(DOMAIN, 'GeckoBoot', 'popup setting read failed: %{public}s', JSON.stringify(popupSettingsError));
        }
        let userJs: string = GECKO_HARMONYOS_SANS_PREFS +
          'user_pref("webgl.enable-webgl2", false);\n' +
          'user_pref("apz.allow_zooming", true);\n' +
          'user_pref("browser.ui.zoom.force-user-scalable", true);\n' +
          'user_pref("dom.w3c_touch_events.enabled", 1);\n' +
          'user_pref("dom.w3c_pointer_events.enabled", true);\n' +
          'user_pref("dom.w3c_pointer_events.implicit_capture", true);\n' +
          'user_pref("ohos.menu.native_overlay", true);\n' +
          'user_pref("media.ohos.hw_decode", true);\n' +
          'user_pref("toolkit.telemetry.unified", false);\n' +
          'user_pref("datareporting.healthreport.uploadEnabled", false);\n' +
          'user_pref("datareporting.policy.dataSubmissionEnabled", false);\n' +
          'user_pref("telemetry.fog.init_on_shutdown", false);\n' +
          'user_pref("javascript.enabled", true);\n' +
          'user_pref("browser.cache.disk.capacity", 262144);\n' +
          'user_pref("browser.cache.disk.smart_size.enabled", false);\n' +
          'user_pref("browser.cache.memory.capacity", 32768);\n' +
          'user_pref("media.cache_size", 262144);\n' +
          'user_pref("gfx.display.max-frame-rate", 60);\n' +
          'user_pref("browser.sessionstore.interval", 60000);\n' +
          'user_pref("browser.link.open_newwindow", 3);\n' +
          `user_pref("dom.disable_open_during_load", ${allowPopupWindows ? 'false' : 'true'});\n` +
          (AppStorage.get<boolean>('noBlock') === true
            ? 'user_pref("ohos.content.blocked_url_substrings", "");\n'
            : 'user_pref("ohos.content.blocked_url_substrings", "gentleman/polyfill.js");\n');
        if (AppStorage.get<boolean>('h2off') === true) {
          userJs += 'user_pref("network.http.http2.enabled", false);\n' +
            'user_pref("network.http.http3.enabled", false);\n';
        }
        if (AppStorage.get<boolean>('noenc') === true) {
          userJs += 'user_pref("network.http.accept-encoding", "gzip, deflate");\n';
        }
        if (AppStorage.get<boolean>('nocache') === true) {
          userJs += 'user_pref("network.http.use-cache", false);\n';
        }
        if (AppStorage.get<boolean>('jslog') === true) {
          userJs += 'user_pref("devtools.console.stdout.content", true);\n' +
            'user_pref("devtools.console.stdout.chrome", true);\n';
        }
        if (AppStorage.get<boolean>('nojs') === true) {
          userJs += 'user_pref("javascript.enabled", false);\n';
        }
        if (AppStorage.get<boolean>('searchMobile') === true) {
          userJs += 'user_pref("general.useragent.site_specific_overrides", true);\n' +
            'user_pref("general.useragent.override.search.bilibili.com", "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36");\n';
        }
        if (AppStorage.get<boolean>('nozip') === true) {
          userJs += 'user_pref("network.http.accept-encoding", "identity");\n';
        }
        if (AppStorage.get<boolean>('nocachemem') === true) {
          userJs += 'user_pref("browser.cache.memory.enable", false);\n';
        }
        if (AppStorage.get<boolean>('nocachedisk') === true) {
          userJs += 'user_pref("browser.cache.disk.enable", false);\n';
        }
        const userPath: string = profDir + '/user.js';
        const userFile = fs.openSync(userPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
        fs.writeSync(userFile.fd, userJs);
        fs.closeSync(userFile);
        hilog.info(DOMAIN, 'GeckoBoot', 'profile user.js written');
      } catch (prefError) {
        hilog.warn(DOMAIN, 'GeckoBoot', 'profile user.js failed: %{public}s', JSON.stringify(prefError));
      }
      const evalCode: string = AppStorage.get<string>('geckoEval') ?? '';
      if (evalCode.length > 0) {
        setTimeout(() => {
          try {
            const arg: string = JSON.stringify({ code: evalCode });
            const reply: string = GeckoViewBoot.chromeJSCall('evalContent', arg);
            hilog.info(DOMAIN, 'GeckoBoot', 'EVAL result: %{public}s', reply.substring(0, 1500));
          } catch (evalError) {
            hilog.warn(DOMAIN, 'GeckoBoot', 'EVAL failed: %{public}s', JSON.stringify(evalError));
          }
        }, 9000);
      }
      if (AppStorage.get<boolean>('stressSeek') === true) {
        setTimeout(() => {
          try {
            const seekJs: string = '(function(){var v=document.querySelector(String.fromCharCode(118,105,100,101,111));if(!v){return String.fromCharCode(110,111)}v.play();setInterval(function(){try{v.currentTime=Math.random()*(v.duration||600)}catch(e){}},2500);return String.fromCharCode(111,107)})()';
            const reply: string = GeckoViewBoot.chromeJSCall('evalContent', JSON.stringify({ code: seekJs }));
            hilog.info(DOMAIN, 'GeckoBoot', 'STRESSSEEK armed: %{public}s', reply.substring(0, 200));
          } catch (seekError) {
            hilog.warn(DOMAIN, 'GeckoBoot', 'STRESSSEEK failed');
          }
        }, 12000);
      }
      if (AppStorage.get<boolean>('debugCmd') === true) {
        const cmdPath: string = `${this.context.filesDir}/debugcmd.txt`;
        const outPath: string = `${this.context.filesDir}/debugout.txt`;
        let lastCmd: string = '';
        setInterval(() => {
          try {
            let cmd: string = '';
            try {
              cmd = fs.readTextSync(cmdPath);
            } catch (readError) {
              return;
            }
            if (cmd.length === 0 || cmd === lastCmd) {
              return;
            }
            lastCmd = cmd;
            let reply: string = '';
            if (cmd.startsWith('eval:')) {
              const code: string = cmd.substring(5);
              reply = GeckoViewBoot.chromeJSCall('evalContent', JSON.stringify({ code: code }));
            } else {
              reply = 'unknown-command';
            }
            const outFile = fs.openSync(outPath, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.APPEND);
            fs.writeSync(outFile.fd, '[dbg] ' + reply + '\n');
            fs.closeSync(outFile);
            hilog.info(DOMAIN, 'GeckoBoot', 'DBGCMD reply len=%{public}d', reply.length);
          } catch (cmdError) {
            hilog.warn(DOMAIN, 'GeckoBoot', 'DBGCMD failed');
          }
        }, 1000);
      }
      GeckoViewBoot.init(startUrl, dir, engineArgs);
    } catch (error) {
      hilog.error(DOMAIN, 'GeckoBoot', 'bootGecko failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * Copies resources/rawfile/zen-newtab.html into filesDir and publishes its
   * file:// URL through AppStorage. Returns an empty string if staging fails;
   * callers then keep the legacy startup URL so the engine still starts.
   */
  private stageZenStartPage(filesDir: string): string {
    try {
      const pageBytes: Uint8Array = this.context.resourceManager.getRawFileContentSync('zen-newtab.html');
      const pageDir: string = filesDir + '/zen';
      if (!fs.accessSync(pageDir)) {
        fs.mkdirSync(pageDir);
      }
      const pagePath: string = pageDir + '/zen-newtab.html';
      const fd = fs.openSync(pagePath, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(fd.fd, pageBytes.buffer as ArrayBuffer);
      fs.closeSync(fd);
      const pageUrl: string = 'file://' + pagePath;
      AppStorage.setOrCreate('zenNewTabUrl', pageUrl);
      hilog.info(DOMAIN, 'GeckoBoot', 'zen start page staged bytes=%{public}d url=%{public}s',
        pageBytes.length, pageUrl);
      return pageUrl;
    } catch (error) {
      hilog.warn(DOMAIN, 'GeckoBoot', 'zen start page staging failed: %{public}s', JSON.stringify(error));
      AppStorage.setOrCreate('zenNewTabUrl', '');
      return '';
    }
  }

  onDestroy(): void {
    this.stopStorageGuard();
    SessionStore.instance().endEngineRun();
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy (clean exit marker cleared)');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/BrowserPage', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      this.applyImmersiveWindowLayout(windowStage);
      this.applyWindowTransparency(windowStage);
    });

    try {
      const mainWin = windowStage.getMainWindowSync();
      const rect = mainWin.getWindowProperties().windowRect;
      AppStorage.setOrCreate('geckoWinW', rect.width);
      AppStorage.setOrCreate('geckoWinH', rect.height);
      mainWin.on('windowSizeChange', (size: window.Size) => {
        AppStorage.setOrCreate('geckoWinW', size.width);
        AppStorage.setOrCreate('geckoWinH', size.height);
        this.persistTitleButtonRect(mainWin);
      });
      mainWin.on('windowEvent', (event: window.WindowEventType) => {
        AppStorage.setOrCreate('zenWindowActive',
          event === window.WindowEventType.WINDOW_ACTIVE);
        if (event === window.WindowEventType.WINDOW_SHOWN ||
          event === window.WindowEventType.WINDOW_ACTIVE) {
          AppStorage.setOrCreate('zenWindowVisible', true);
        } else if (event === window.WindowEventType.WINDOW_HIDDEN ||
          event === window.WindowEventType.WINDOW_DESTROYED) {
          AppStorage.setOrCreate('zenWindowVisible', false);
        }
      });
      mainWin.on('windowStatusChange', (status: window.WindowStatusType) => {
        this.persistTitleButtonRect(mainWin);
      });
    } catch (error) {
      hilog.warn(DOMAIN, 'testTag', 'windowSizeChange hook failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * Let the live desktop/window compositor sit behind the translucent ArkUI
   * chrome. The transparent content background is mandatory for the backdrop
   * blur to sample the wallpaper instead of an opaque app surface.
   */
  private applyWindowTransparency(windowStage: window.WindowStage): void {
    try {
      const mainWin = windowStage.getMainWindowSync();
      mainWin.setWindowBackgroundColor('#00000000');
      hilog.info(DOMAIN, 'testTag', 'Window content background cleared for desktop transparency.');
      try {
        // The platform fixes the inactive alpha to FF: the inactiveColor must be
        // opaque (official example: active '#00000000', inactive '#FF000000').
        // Passing '#00000000' for the inactive state is not a valid transparent
        // window setup and leaves the main-window container solid while active.
        mainWin.setWindowContainerColor('#00000000', '#FF1A1A1A');
        hilog.info(DOMAIN, 'testTag',
          'Window container is transparent while focused and dark while inactive.');
      } catch (containerError) {
        const failure = containerError as BusinessError;
        hilog.warn(DOMAIN, 'testTag',
          'setWindowContainerColor failed: code=%{public}d message=%{public}s',
          failure.code, failure.message);
      }
    } catch (error) {
      const failure = error as BusinessError;
      hilog.warn(DOMAIN, 'testTag',
        'setWindowBackgroundColor(transparent) failed: code=%{public}d message=%{public}s',
        failure.code, failure.message);
    }
  }

  /** Publish the native title-button bounds so the page can reserve their area. */
  private persistTitleButtonRect(mainWin: window.Window): void {
    try {
      const rect = mainWin.getTitleButtonRect();
      AppStorage.setOrCreate('zenTitleButtonTop', rect.top);
      AppStorage.setOrCreate('zenTitleButtonHeight', rect.height);
    } catch (error) {
      hilog.warn(DOMAIN, 'testTag', 'getTitleButtonRect failed: %{public}s', JSON.stringify(error));
    }
  }

  /**
   * Edge-to-edge main window: let the page draw beneath transparent system
   * bars. The root ArkUI container expands its background into the safe area
   * while interactive children keep their safe-area layout.
   */
  private applyImmersiveWindowLayout(windowStage: window.WindowStage): void {
    try {
      const mainWin = windowStage.getMainWindowSync();
      // Borderless app-chrome: remove only the native caption/frame border.
      // Keep the native maximize/minimize/close buttons on the right; no in-app
      // title bar or replacement window navigation is drawn.
      mainWin.setWindowDecorVisible(false);
      try {
        mainWin.setWindowTitleButtonVisible(true, true, true);
      } catch (titleButtonError) {
        hilog.warn(DOMAIN, 'testTag', 'setWindowTitleButtonVisible(true) failed: %{public}s',
          JSON.stringify(titleButtonError));
      }
      this.persistTitleButtonRect(mainWin);
      setTimeout(() => {
        this.persistTitleButtonRect(mainWin);
      }, 250);
      mainWin.setWindowLayoutFullScreen(true).catch((error: Object) => {
        hilog.warn(DOMAIN, 'testTag',
          'setWindowLayoutFullScreen(true) failed: %{public}s', JSON.stringify(error));
      });
      mainWin.setWindowSystemBarProperties({
        statusBarColor: '#00000000',
        navigationBarColor: '#00000000',
        statusBarContentColor: '#FFFFFF',
        navigationBarContentColor: '#FFFFFF'
      }).catch((error: Object) => {
        hilog.warn(DOMAIN, 'testTag',
          'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(error));
      });
    } catch (error) {
      hilog.warn(DOMAIN, 'testTag',
        'Immersive window layout setup failed: %{public}s', JSON.stringify(error));
    }
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    this.stopStorageGuard();
    AppStorage.setOrCreate('zenWindowActive', false);
    AppStorage.setOrCreate('zenWindowVisible', false);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    AppStorage.setOrCreate('zenAppForeground', true);
    AppStorage.setOrCreate('zenWindowActive', true);
    AppStorage.setOrCreate('zenWindowVisible', true);
    this.startStorageGuard();
    this.setWebContentBackgroundPaused(false);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    AppStorage.setOrCreate('zenAppForeground', false);
    this.stopStorageGuard();
    this.setWebContentBackgroundPaused(true);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  /** Pause only page animation work while the entire ability is backgrounded. */
  private setWebContentBackgroundPaused(paused: boolean): void {
    if (AppStorage.get<boolean>('nojs') === true) {
      return;
    }
    try {
      const code: string = paused ? WEB_BACKGROUND_PAUSE_JS : WEB_BACKGROUND_RESUME_JS;
      const reply: string = GeckoViewBoot.chromeJSCall('evalContent', JSON.stringify({ code: code }));
      hilog.info(DOMAIN, 'Power', 'web content animation %{public}s: %{public}s',
        paused ? 'pause' : 'resume', reply.substring(0, 200));
    } catch (error) {
      hilog.warn(DOMAIN, 'Power', 'web content animation toggle failed: %{public}s', JSON.stringify(error));
    }
  }

  private stringParam(want: Want, key: string): string {
    try {
      const params: Record<string, Object> | undefined = want.parameters;
      if (params === undefined) {
        return '';
      }
      const value: Object | undefined = params[key];
      return value !== undefined ? value.toString() : '';
    } catch (error) {
      return '';
    }
  }

  private paramIsOne(want: Want, key: string): boolean {
    try {
      const params: Record<string, Object> | undefined = want.parameters;
      if (params === undefined) {
        return false;
      }
      const value: Object | undefined = params[key];
      return value !== undefined && value.toString() === '1';
    } catch (error) {
      return false;
    }
  }

  /** Cheap content stamp of omni.ja (length + sampled bytes) for cache gating. */
  private omniStamp(bytes: Uint8Array): string {
    let hash: number = 5381;
    const len: number = bytes.length;
    const head: number = Math.min(len, 16384);
    for (let i = 0; i < head; i++) {
      hash = (((hash * 33) | 0) + bytes[i]) | 0;
    }
    const tailStart: number = Math.max(0, len - 16384);
    for (let i = tailStart; i < len; i++) {
      hash = (((hash * 33) | 0) + bytes[i]) | 0;
    }
    return `${len}-${(hash >>> 0).toString(16)}`;
  }

  /**
   * Gecko caches compiled chrome scripts in <profile>/startupCache. That cache
   * survives app reinstall/rebuild, so edited omni.ja JS would be ignored.
   * Clearing it before XRE_main forces chrome scripts to be re-read from the
   * freshly unpacked omni.ja.
   */
  private clearStartupCache(profileDir: string): void {
    const cacheDir = profileDir + '/startupCache';
    try {
      if (fs.accessSync(cacheDir)) {
        this.removeDirRecursive(cacheDir);
        hilog.info(DOMAIN, 'GeckoBoot', 'startupCache cleared');
      }
    } catch (error) {
      hilog.warn(DOMAIN, 'GeckoBoot', 'startupCache cleanup failed: %{public}s', JSON.stringify(error));
    }
  }

  private removeDirRecursive(dir: string): void {
    const names: string[] = fs.listFileSync(dir);
    for (const name of names) {
      const child = dir + '/' + name;
      if (fs.statSync(child).isDirectory()) {
        this.removeDirRecursive(child);
      } else {
        fs.unlinkSync(child);
      }
    }
    fs.rmdirSync(dir);
  }
}

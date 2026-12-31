/**
 * Zen native Widevine player page.
 *
 * This is a separate player surface, not a Gecko EME backend: the user supplies
 * a direct CENC/fMP4 stream description (video/audio URLs, SIDX offsets,
 * dimensions), PSSH, and license endpoint. It uses the widevine-hmos native
 * kernel plus a user-supplied, patched libwidevinecdm.so placed in
 * entry/libs/arm64-v8a/ before packaging.
 */
import nativePlayer, { WidevinePlayerConfig, WidevinePlayerSnapshot } from 'libwidevine_player.so';
import { common } from '@kit.AbilityKit';
import { display, router } from '@kit.ArkUI';
import { http } from '@kit.NetworkKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';

const WV_DOMAIN = 0x3206;
const WV_TAG = 'ZenWidevine';

interface CdmInitResult {
  ok: boolean;
  version?: string;
  error?: string;
}

interface CdmChallengeResult {
  ok: boolean;
  sessionId: string;
  challengeB64: string;
  challengeBytes: number;
  error?: string;
}

interface CdmUpdateResult {
  ok: boolean;
  usableKeys: number;
  error?: string;
}

interface PlayerRequest {
  licenseUrl: string;
  psshB64: string;
  videoUrl: string;
  audioUrl?: string;
  videoSidxOffset?: number;
  videoSidxSize?: number;
  audioSidxOffset?: number;
  audioSidxSize?: number;
  videoWidth: number;
  videoHeight: number;
  userAgent?: string;
  customHeaderName?: string;
  customHeaderValue?: string;
}

const SAMPLE_JSON: string =
  '{\n' +
  '  "licenseUrl": "https://license.example.invalid/widevine",\n' +
  '  "psshB64": "AAAA...",\n' +
  '  "videoUrl": "https://cdn.example.invalid/video.mp4",\n' +
  '  "audioUrl": "https://cdn.example.invalid/audio.mp4",\n' +
  '  "videoSidxOffset": 0,\n' +
  '  "videoSidxSize": 0,\n' +
  '  "audioSidxOffset": 0,\n' +
  '  "audioSidxSize": 0,\n' +
  '  "videoWidth": 1920,\n' +
  '  "videoHeight": 1080,\n' +
  '  "userAgent": "Mozilla/5.0 (X11; Linux aarch64) Chrome/134.0.0.0"\n' +
  '}';

@Entry
@Component
struct WidevinePlayerPage {
  @State private configText: string = SAMPLE_JSON;
  @State private status: string = 'Paste a direct CENC/fMP4 description, then press Start.';
  @State private errorMessage: string = '';
  @State private playing: boolean = false;
  @State private positionSec: number = 0;
  @State private durationSec: number = 0;
  @State private videoWidth: number = 16;
  @State private videoHeight: number = 9;

  private xController: XComponentController = new XComponentController();
  private surfaceId: string = '';
  private surfaceWpx: number = 1280;
  private surfaceHpx: number = 720;
  private playerId: number = -1;
  private drmSessionId: string = '';
  private pollTimer: number = -1;
  private storageDir: string = '';
  private disposed: boolean = false;
  private request: PlayerRequest | undefined = undefined;
  private readonly onDisplayChange = (_id: number): void => {
    this.reportOutputState();
  };
  private readonly onCaptureChange = (_captured: boolean): void => {
    this.reportOutputState();
  };

  aboutToAppear(): void {
    this.disposed = false;
    try {
      display.on('add', this.onDisplayChange);
      display.on('remove', this.onDisplayChange);
      display.on('captureStatusChange', this.onCaptureChange);
    } catch (error) {
      hilog.warn(WV_DOMAIN, WV_TAG, 'display observation unavailable');
    }
  }

  aboutToDisappear(): void {
    this.disposed = true;
    if (this.pollTimer >= 0) {
      clearTimeout(this.pollTimer);
      this.pollTimer = -1;
    }
    try {
      display.off('add', this.onDisplayChange);
      display.off('remove', this.onDisplayChange);
      display.off('captureStatusChange', this.onCaptureChange);
    } catch (error) {
    }
    nativePlayer.cdmSetMessageCallback(null);
    this.destroyPlayer();
    if (this.drmSessionId.length > 0) {
      nativePlayer.cdmCloseSession(this.drmSessionId);
      this.drmSessionId = '';
    }
  }

  private destroyPlayer(): void {
    if (this.playerId > 0) {
      const pid: number = this.playerId;
      this.playerId = -1;
      try {
        nativePlayer.setEventCallback(pid, null);
        nativePlayer.destroyPlayer(pid);
      } catch (error) {
        hilog.warn(WV_DOMAIN, WV_TAG, 'destroyPlayer failed');
      }
    }
  }

  private async reportOutputState(): Promise<void> {
    let state: number = 0;
    try {
      const displays = await display.getAllDisplays();
      state = (displays.length === 1 && !display.isCaptured()) ? 1 : 2;
    } catch (error) {
      state = 0;
    }
    try {
      nativePlayer.cdmSetOutputState(state);
    } catch (error) {
    }
  }

  private async exchangeLicense(challengeB64: string): Promise<string> {
    const req: PlayerRequest = this.request as PlayerRequest;
    const helper: util.Base64Helper = new util.Base64Helper();
    const challenge: Uint8Array = helper.decodeSync(challengeB64);
    const requestOptions: http.HttpRequestOptions = {
      method: http.RequestMethod.POST,
      header: { 'Content-Type': 'application/octet-stream' },
      extraData: challenge.buffer as ArrayBuffer,
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 30000,
      readTimeout: 60000
    };
    const httpRequest: http.HttpRequest = http.createHttp();
    try {
      const response: http.HttpResponse = await httpRequest.request(req.licenseUrl, requestOptions);
      if (response.responseCode !== 200) {
        throw new Error(`license HTTP ${response.responseCode}`);
      }
      const result: ArrayBuffer = response.result as ArrayBuffer;
      return helper.encodeToStringSync(new Uint8Array(result));
    } finally {
      httpRequest.destroy();
    }
  }

  private async startPlayback(): Promise<void> {
    if (this.surfaceId.length === 0) {
      this.errorMessage = 'Player surface is not ready yet.';
      return;
    }
    let parsed: PlayerRequest;
    try {
      parsed = JSON.parse(this.configText) as PlayerRequest;
    } catch (error) {
      this.errorMessage = 'Invalid JSON stream description.';
      return;
    }
    if (!parsed.licenseUrl || !parsed.psshB64 || !parsed.videoUrl || !parsed.videoWidth || !parsed.videoHeight) {
      this.errorMessage = 'Description needs licenseUrl, psshB64, videoUrl, videoWidth and videoHeight.';
      return;
    }
    this.request = parsed;
    this.errorMessage = '';
    this.destroyPlayer();
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext | undefined;
    if (!context) {
      this.errorMessage = 'UIAbility context unavailable.';
      return;
    }
    this.storageDir = `${context.filesDir}/widevine_cdm`;
    try {
      const initResult: CdmInitResult = JSON.parse(nativePlayer.cdmEnsureInitialized(this.storageDir)) as CdmInitResult;
      if (!initResult.ok) {
        this.errorMessage = `CDM init failed: ${initResult.error ?? 'missing or incompatible libwidevinecdm.so'}`;
        return;
      }
      nativePlayer.cdmSetMessageCallback((sessionId: string, _type: number, challengeB64: string) => {
        if (sessionId !== this.drmSessionId) {
          return;
        }
        this.exchangeLicense(challengeB64).then((licenseB64: string) => {
          const res: CdmUpdateResult = JSON.parse(
            nativePlayer.cdmUpdateSession(this.storageDir, sessionId, licenseB64)) as CdmUpdateResult;
          if (!res.ok) {
            this.errorMessage = `License renewal failed: ${res.error ?? 'unknown'}`;
          }
        }).catch((error: Object) => {
          this.errorMessage = 'License renewal request failed.';
        });
      });
      await this.reportOutputState();
      const challenge: CdmChallengeResult = JSON.parse(
        nativePlayer.cdmCreateSessionAndChallenge(this.storageDir, parsed.psshB64)) as CdmChallengeResult;
      if (!challenge.ok) {
        this.errorMessage = `Challenge failed: ${challenge.error ?? 'unknown'}`;
        return;
      }
      this.drmSessionId = challenge.sessionId;
      let licenseB64: string;
      try {
        licenseB64 = await this.exchangeLicense(challenge.challengeB64);
      } catch (error) {
        this.errorMessage = 'License endpoint request failed.';
        return;
      }
      const updated: CdmUpdateResult = JSON.parse(
        nativePlayer.cdmUpdateSession(this.storageDir, this.drmSessionId, licenseB64)) as CdmUpdateResult;
      if (!updated.ok) {
        this.errorMessage = `License update failed: ${updated.error ?? 'unknown'}`;
        return;
      }
      this.videoWidth = parsed.videoWidth;
      this.videoHeight = parsed.videoHeight;
      const config: WidevinePlayerConfig = {
        videoUrl: parsed.videoUrl,
        videoSidxOffset: parsed.videoSidxOffset ?? 0,
        videoSidxSize: parsed.videoSidxSize ?? 0,
        videoWidth: parsed.videoWidth,
        videoHeight: parsed.videoHeight,
        audioUrl: parsed.audioUrl ?? '',
        audioSidxOffset: parsed.audioSidxOffset ?? 0,
        audioSidxSize: parsed.audioSidxSize ?? 0,
        surfaceId: this.surfaceId,
        surfaceWidth: this.surfaceWpx,
        surfaceHeight: this.surfaceHpx,
        startPositionSec: 0,
        autoplay: true,
        muted: false,
        audioDelaySec: 0,
        userAgent: parsed.userAgent ?? 'Mozilla/5.0 (X11; Linux aarch64) Chrome/134.0.0.0',
        customHeaderName: parsed.customHeaderName,
        customHeaderValue: parsed.customHeaderValue
      };
      this.playerId = nativePlayer.createPlayer(config);
      if (this.playerId <= 0) {
        this.errorMessage = 'Failed to create native player.';
        return;
      }
      this.status = 'Native Widevine player started.';
      nativePlayer.setEventCallback(this.playerId, () => {
        if (!this.disposed && this.playerId > 0) {
          this.pollNow();
        }
      });
      this.schedulePoll(80);
    } catch (error) {
      this.errorMessage = `Widevine player error: ${JSON.stringify(error)}`;
    }
  }

  private schedulePoll(delayMs: number): void {
    if (this.pollTimer >= 0) {
      clearTimeout(this.pollTimer);
    }
    this.pollTimer = setTimeout(() => {
      this.pollNow();
    }, delayMs);
  }

  private pollNow(): void {
    if (this.pollTimer >= 0) {
      clearTimeout(this.pollTimer);
      this.pollTimer = -1;
    }
    if (this.disposed || this.playerId <= 0) {
      return;
    }
    const snap: WidevinePlayerSnapshot = nativePlayer.pollPlayer(this.playerId);
    this.playing = snap.playing;
    this.positionSec = snap.positionSec;
    this.durationSec = snap.durationSec;
    if (snap.videoWidth > 0 && snap.videoHeight > 0) {
      this.videoWidth = snap.videoWidth;
      this.videoHeight = snap.videoHeight;
    }
    if (snap.errorCode !== 0) {
      this.errorMessage = snap.errorMessage || `Player error ${snap.errorCode}`;
      return;
    }
    if (snap.playing || snap.buffering || snap.seeking || !snap.started) {
      this.schedulePoll(snap.started && !snap.seeking ? 200 : 80);
    }
  }

  private togglePlayback(): void {
    if (this.playerId <= 0) {
      return;
    }
    const next: boolean = !this.playing;
    nativePlayer.setPlaying(this.playerId, next);
    this.playing = next;
  }

  build() {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Button('Back').fontSize(12).height(32).backgroundColor('#2A2A3A').fontColor('#E6E6F0')
          .onClick(() => {
            router.back();
          })
        Text('Zen native Widevine player').fontSize(17).fontWeight(FontWeight.Medium).fontColor('#F2ECE0')
          .layoutWeight(1)
      }
      .width('100%').padding({ left: 12, right: 12, top: 8 })
      Text('Separate CENC/fMP4 player, not Gecko EME. Requires a user-supplied patched libwidevinecdm.so (linux_arm64 4.10.3112.0) in entry/libs/arm64-v8a and a direct stream description with licenseUrl, psshB64, videoUrl, videoWidth and videoHeight.')
        .fontSize(10).fontColor('#9A99A8').width('100%').padding({ left: 12, right: 12 })
      TextArea({ text: this.configText, placeholder: 'CENC/fMP4 stream description (JSON)' })
        .fontSize(11).fontColor('#E6E6F0').backgroundColor('#1C1C26').width('96%').height(155)
        .onChange((value: string) => {
          this.configText = value;
        })
      Row({ space: 8 }) {
        Button('Start').fontSize(12).height(32).backgroundColor('#2A3550').fontColor('#CFE0FF')
          .onClick(() => {
            this.startPlayback();
          })
        Button(this.playing ? 'Pause' : 'Play').fontSize(12).height(32).backgroundColor('#2A3550').fontColor('#CFE0FF')
          .onClick(() => {
            this.togglePlayback();
          })
        Text(`${this.positionSec.toFixed(1)}s / ${this.durationSec.toFixed(1)}s`).fontSize(11).fontColor('#C4C1C8')
      }.width('96%')
      if (this.errorMessage.length > 0) {
        Text(this.errorMessage).fontSize(10).fontColor('#FFB4A8').width('96%').maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      } else {
        Text(this.status).fontSize(10).fontColor('#9A99A8').width('96%')
      }
      XComponent({
        id: 'zen_widevine_surface',
        type: XComponentType.SURFACE,
        controller: this.xController
      })
        .width('96%')
        .height(300)
        .backgroundColor(Color.Black)
        .onLoad(() => {
          this.surfaceId = this.xController.getXComponentSurfaceId();
          const uiContext = this.getUIContext();
          this.surfaceWpx = Math.max(1, Math.round(uiContext.vp2px(300)));
          this.surfaceHpx = Math.max(1, Math.round(uiContext.vp2px(300)));
        })
        .onAreaChange((_oldVal, newVal) => {
          const uiContext = this.getUIContext();
          this.surfaceWpx = Math.max(1, Math.round(uiContext.vp2px(Number(newVal.width))));
          this.surfaceHpx = Math.max(1, Math.round(uiContext.vp2px(Number(newVal.height))));
          if (this.playerId > 0 && this.surfaceId.length > 0) {
            nativePlayer.setSurface(this.playerId, this.surfaceId, this.surfaceWpx, this.surfaceHpx);
          }
        })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#101319')
  }
}

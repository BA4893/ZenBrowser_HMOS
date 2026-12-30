/**
 * GeckoSurface - XComponent(SURFACE) host for the Gecko render target.
 *
 * M3 scope: real surface hand-off to libgeckoxcomp.so, touch/mouse/key
 * forwarding into the Gecko surface coordinate space, and a hidden TextInput
 * used as the IME bridge (the port does not use an OHOS IME NDK, it asks the
 * ArkTS layer to focus a TextInput and forwards text through insertText).
 *
 * Coordinate spaces:
 *  - ArkUI touch/mouse events are in vp, relative to this component;
 *  - Gecko expects pixels of the XComponent surface (see getSurfaceSize());
 *  - scale = surfacePixelSize / componentVpSize, computed per event.
 */

import { display } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { KeyCode } from '@kit.InputKit';
import { GeckoEngine, GeckoViewBoot, SurfaceSizeReport } from 'gecko';
import { SurfaceMetrics } from '../common/GeckoTypes';

const DOMAIN: number = 0x3202;
const TAG: string = 'GeckoSurface';
// Gecko's wheel bridge consumes DOM_DELTA_LINE deltas. GeckoView sets
// mousewheel.default.delta_multiplier_y to 70% and leaves x at 100%; with the
// default content font that makes one wheel line about 13.4vp vertically and
// 8vp horizontally. Touchpad AxisEvent deltas are vp displacement, so this maps
// touchpad finger travel to Gecko's line units at roughly 1:1.
const TOUCHPAD_VP_PER_LINE_X: number = 8.0;
const TOUCHPAD_VP_PER_LINE_Y: number = 13.4;
const TOUCHPAD_SCROLL_FRAME_MS: number = 16;
const TOUCHPAD_PINCH_IDLE_MS: number = 500;
const TOUCH_PINCH_START_THRESHOLD: number = 0.02;
const PINCH_OWNER_NONE: number = 0;
const PINCH_OWNER_TOUCHPAD: number = 1;
const PINCH_OWNER_TOUCHSCREEN: number = 2;

@Component
export struct GeckoSurface {
  /** Engine session this surface belongs to. Empty until M2 sessions exist. */
  @Prop sessionId: string = '';
  /** Draw the placeholder panel on top of the (empty) native surface. */
  @Prop showPlaceholder: boolean = true;
  /** XComponent id, distinct for the floating sign-in window surface. */
  @Prop surfaceElementId: string = 'gecko-surface';

  @State private surfaceId: string = '';
  @State private statusText: string = 'Native surface not created';
  @State private compWidth: number = 0;
  @State private compHeight: number = 0;
  private pendingResizePx: number = 1107;
  private pendingResizePy: number = 2090;
  private imeResizeTimer: number = -1;
  private resizeTimer: number = -1;
  private touchpadScrollDX: number = 0;
  private touchpadScrollDY: number = 0;
  private touchpadScrollX: number = 0;
  private touchpadScrollY: number = 0;
  private touchpadScrollTimer: number = -1;
  private pinchTouchActive: boolean = false;
  private pinchTouchStartScale: number = 1.0;
  private pinchTouchInitialSpan: number = 0;
  private pinchTouchSpan: number = 0;
  private pinchTouchCenterX: number = 0;
  private pinchTouchCenterY: number = 0;
  private pinchTouchWidth: number = 0;
  private pinchTouchHeight: number = 0;
  private pinchTouchLastTimestamp: number = 0;
  private pinchTouchIdleTimer: number = -1;
  private pinchTouchOwner: number = PINCH_OWNER_NONE;
  private touchPinchCandidate: boolean = false;
  private touchPinchInitialSpan: number = 0;
  private touchPinchInitialCenterX: number = 0;
  private touchPinchInitialCenterY: number = 0;
  // Multi-pointer forwarding from the ArkUI touch overlay to Gecko's
  // multi-touch bridge. The XComponent C multi-touch path is kept as the
  // single-finger route; this state drives all pointers while 2+ fingers are
  // down (including the remaining pointer after a partial lift).
  private multiForwardActive: boolean = false;
  private multiForwardIds: Array<number> = new Array<number>();
  private multiForwardXs: Array<number> = new Array<number>();
  private multiForwardYs: Array<number> = new Array<number>();
  @State private imeText: string = '';
  private lastImeText: string = '';
  @StorageProp('geckoWinW') @Watch('onWinSizeChanged') winW: number = 0;
  @StorageProp('geckoWinH') @Watch('onWinSizeChanged') winH: number = 0;
  private lastWinW: number = 0;
  private lastWinH: number = 0;
  @StorageProp('geckoImeState') @Watch('onImeStateChanged') imeState: string = '';
  private controller: XComponentController = new XComponentController();

  /** Notifies the parent that a native surface is ready for attachSurface. */
  onSurfaceReady: (metrics: SurfaceMetrics) => void = () => {
  };
  /** Notifies the parent that the surface is gone and must be detached. */
  onSurfaceLost: (surfaceId: string) => void = () => {
  };
  /** Notifies the page that F11 was pressed while web content had focus. */
  onToggleFullscreen: () => void = () => {
  };
  aboutToAppear(): void {
    if (this.imeState.length > 0) {
      this.onImeStateChanged();
    }
  }

  /** Gecko asks ArkTS to show/hide the soft keyboard via AppStorage. */
  onImeStateChanged(): void {
    hilog.info(DOMAIN, TAG, 'IME state=%{public}s', this.imeState);
    if (this.imeState === 'show') {
      // Every new focus starts a fresh diff session so stale hidden-input text
      // from a previous field can never be subtracted from the new field.
      this.lastImeText = '';
      this.imeText = '';
      this.focusIme();
      this.startImeResizePoll();
    } else {
      this.lastImeText = '';
      this.imeText = '';
      this.stopImeResizePoll();
      this.blurIme();
    }
  }

  aboutToDisappear(): void {
    this.discardTouchpadScroll();
    this.cancelPinchTouch(this.pinchTouchLastTimestamp);
    if (this.multiForwardActive && this.multiForwardIds.length > 0) {
      const cancelTypes: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 3);
      const cancelPressed: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 0);
      GeckoEngine.dispatchMultiTouch(3, this.multiForwardIds, this.multiForwardXs,
        this.multiForwardYs, cancelTypes, cancelPressed, Date.now());
    }
    this.resetScreenTouchForward();
    if (this.surfaceId.length > 0) {
      this.onSurfaceLost(this.surfaceId);
    }
  }


  // IME show/hide resizes XComponent; onAreaChange may not fire.
  // Poll surface rect and push it to Gecko to keep touch coords aligned.
  private startImeResizePoll(): void {
    this.stopImeResizePoll();
    let ticks: number = 0;
    this.imeResizeTimer = setInterval(() => {
      ticks += 1;
      try {
        const rect: SurfaceRect = this.controller.getXComponentSurfaceRect();
        if (rect.surfaceWidth > 0 && rect.surfaceHeight > 0 &&
          (rect.surfaceWidth !== this.pendingResizePx || rect.surfaceHeight !== this.pendingResizePy)) {
          this.pendingResizePx = rect.surfaceWidth;
          this.pendingResizePy = rect.surfaceHeight;
          GeckoViewBoot.resizeSurface(rect.surfaceWidth, rect.surfaceHeight);
          GeckoViewBoot.forceRepaint();
        }
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'ime resize poll failed');
      }
      if (ticks > 20) {
        this.stopImeResizePoll();
      }
    }, 300);
  }

  private stopImeResizePoll(): void {
    if (this.imeResizeTimer >= 0) {
      clearInterval(this.imeResizeTimer);
      this.imeResizeTimer = -1;
    }
  }


  // Window resize (soft keyboard/appearance): push new surface size to Gecko.
  onWinSizeChanged(): void {
    if (this.lastWinW > 0 && this.lastWinH > 0 && this.winW > 0 && this.winH > 0) {
      const dw: number = this.winW - this.lastWinW;
      const dh: number = this.winH - this.lastWinH;
      if (dw !== 0 || dh !== 0) {
        try {
          const size: SurfaceSizeReport = GeckoViewBoot.surfaceSize();
          const nw: number = size.width + dw;
          const nh: number = size.height + dh;
          if (nw > 0 && nh > 0) {
            GeckoViewBoot.resizeSurface(nw, nh);
            GeckoViewBoot.forceRepaint();
          }
        } catch (error) {
          hilog.warn(DOMAIN, TAG, 'window resize push failed');
        }
      }
    }
    this.lastWinW = this.winW;
    this.lastWinH = this.winH;
  }

  private focusIme(): void {
    try {
      this.getUIContext().getFocusController().requestFocus('gecko-ime');
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'requestFocus failed: %{public}s', JSON.stringify(error));
    }
  }

  private blurIme(): void {
    try {
      this.getUIContext().getFocusController().clearFocus();
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'clearFocus failed: %{public}s', JSON.stringify(error));
    }
  }

  /** vp -> surface pixel scale; 1:1 fallback until the engine reports a size. */
  private scaleX(): number {
    const size: SurfaceSizeReport = GeckoViewBoot.surfaceSize();
    if (size.width > 0 && this.compWidth > 0) {
      return size.width / this.compWidth;
    }
    return display.getDefaultDisplaySync().densityPixels;
  }

  private scaleY(): number {
    const size: SurfaceSizeReport = GeckoViewBoot.surfaceSize();
    if (size.height > 0 && this.compHeight > 0) {
      return size.height / this.compHeight;
    }
    return display.getDefaultDisplaySync().densityPixels;
  }

  private handleTouch(event: TouchEvent): void {
    if (event.touches.length === 0) {
      return;
    }
    let action: number = 2; // move
    if (event.type === TouchType.Down) {
      action = 0;
    } else if (event.type === TouchType.Up) {
      action = 1;
    } else if (event.type === TouchType.Cancel) {
      action = 3;
    }
    const touch = event.touches[0];
    GeckoViewBoot.touch(action, touch.x * this.scaleX(), touch.y * this.scaleY(), Date.now());
  }

  private handleMouse(event: MouseEvent): void {
    const x: number = event.x * this.scaleX();
    const y: number = event.y * this.scaleY();
    if (event.action === MouseAction.Move) {
      GeckoViewBoot.mouseMove(x, y);
    } else if (event.action === MouseAction.Press) {
      GeckoViewBoot.mouseDown(x, y, this.mapButton(event.button));
    } else if (event.action === MouseAction.Release) {
      GeckoViewBoot.mouseUp(x, y, this.mapButton(event.button));
    }
  }

  /**
   * Handles touchpad two-finger scrolling and pinch-to-zoom.
   * Scroll deltas are coalesced to one Gecko wheel event per frame so a
   * 60-120Hz touchpad stream does not flood the Gecko main thread; Gecko's APZ
   * smooth-scroll path remains responsible for the animation. Pinch events are
   * forwarded as a synthetic two-pointer touch gesture to Gecko's native
   * multi-touch/APZ bridge, so touchpad zoom follows the cursor and uses the
   * same native pinch-zoom path as touchscreen fingers instead of reflowing the
   * page as a full-page zoom.
   */
  private handleAxisEvent(event: AxisEvent): void {
    const pinchScale: number = event.axisPinch ?? 0;
    if (pinchScale > 0.0001) {
      this.handlePinchAxis(event, pinchScale);
      return;
    }
    if (this.pinchTouchActive && this.pinchTouchOwner === PINCH_OWNER_TOUCHPAD) {
      if (event.action === AxisAction.CANCEL) {
        this.cancelPinchTouch(event.timestamp);
      } else {
        this.finishPinchTouch(event.timestamp);
      }
    }

    const dx: number = event.axisHorizontal ?? 0;
    const dy: number = event.axisVertical ?? 0;
    if (Math.abs(dx) < 0.001 && Math.abs(dy) < 0.001) {
      return;
    }
    if (event.sourceTool === SourceTool.TOUCHPAD) {
      this.queueTouchpadScroll(dx, dy, event);
      return;
    }
    // Mouse wheel input is already in wheel units.
    GeckoViewBoot.scroll(dx, dy, event.x * this.scaleX(), event.y * this.scaleY());
  }

  private handlePinchAxis(event: AxisEvent, scale: number): void {
    this.flushTouchpadScroll();
    const timestamp: number = event.timestamp;
    if (this.pinchTouchActive && this.pinchTouchOwner !== PINCH_OWNER_TOUCHPAD) {
      this.finishPinchTouch(timestamp);
    }
    if (event.action === AxisAction.CANCEL) {
      this.cancelPinchTouch(timestamp);
      return;
    }
    if (event.action === AxisAction.BEGIN || !this.pinchTouchActive) {
      this.finishPinchTouch(timestamp);
      this.beginPinchTouch(event, scale);
    }
    if (!this.pinchTouchActive) {
      return;
    }
    this.pinchTouchLastTimestamp = timestamp;
    if (event.action === AxisAction.BEGIN) {
      this.schedulePinchIdle();
      return;
    }
    let ratio: number = scale / this.pinchTouchStartScale;
    if (!(ratio > 0.0)) {
      ratio = 1.0;
    }
    // The engine's native pinch works from span changes. Keep the synthetic
    // fingers on-screen for the useful range of the cumulative axis ratio.
    ratio = Math.min(4.0, Math.max(0.25, ratio));
    this.pinchTouchSpan = this.pinchTouchInitialSpan * ratio;
    this.pinchTouchCenterX = this.clampPinchCenterX(event.x * this.scaleX(), this.pinchTouchSpan);
    this.pinchTouchCenterY = this.clampPinchCenterY(event.y * this.scaleY());
    this.sendPinchMove();
    if (event.action === AxisAction.END) {
      this.finishPinchTouch(timestamp);
      return;
    }
    this.schedulePinchIdle();
  }

  private beginPinchTouch(event: AxisEvent, scale: number): void {
    if (!this.measurePinchSurface()) {
      return;
    }
    const initialSpan: number = Math.min(this.pinchTouchWidth * 0.25, this.pinchTouchHeight * 0.25, 320);
    this.pinchTouchInitialSpan = initialSpan > 24 ? initialSpan : 24;
    this.pinchTouchSpan = this.pinchTouchInitialSpan;
    this.pinchTouchStartScale = scale > 0.0001 ? scale : 1.0;
    this.pinchTouchLastTimestamp = event.timestamp;
    this.pinchTouchCenterX = this.clampPinchCenterX(event.x * this.scaleX(), this.pinchTouchSpan);
    this.pinchTouchCenterY = this.clampPinchCenterY(event.y * this.scaleY());
    this.pinchTouchOwner = PINCH_OWNER_TOUCHPAD;
    this.pinchTouchActive = true;
    this.sendPinchStart();
  }

  private measurePinchSurface(): boolean {
    const size: SurfaceSizeReport = GeckoViewBoot.surfaceSize();
    let width: number = size.width;
    let height: number = size.height;
    if (width <= 0 || height <= 0) {
      const density: number = display.getDefaultDisplaySync().densityPixels;
      width = this.compWidth * density;
      height = this.compHeight * density;
    }
    if (width <= 0 || height <= 0) {
      return false;
    }
    this.pinchTouchWidth = width;
    this.pinchTouchHeight = height;
    return true;
  }

  private sendPinchStart(): void {
    const x0: number = this.pinchTouchCenterX - this.pinchTouchSpan / 2;
    const x1: number = this.pinchTouchCenterX + this.pinchTouchSpan / 2;
    const y: number = this.pinchTouchCenterY;
    // Same batch shape as Gecko's validated synthetic pinch sequence:
    // Start[f0] then Start[f0,f1] (first finger moving, second finger down).
    GeckoEngine.dispatchMultiTouch(0, [0], [x0], [y], [0], [1],
      this.pinchTouchLastTimestamp);
    GeckoEngine.dispatchMultiTouch(0, [0, 1], [x0, x1], [y, y], [2, 0], [1, 1],
      this.pinchTouchLastTimestamp);
  }

  private clampPinchCenterX(centerX: number, span: number): number {
    if (this.pinchTouchWidth <= 0) {
      return centerX;
    }
    if (this.pinchTouchWidth <= span) {
      return this.pinchTouchWidth / 2;
    }
    const half: number = span / 2;
    return Math.min(Math.max(centerX, half), this.pinchTouchWidth - half);
  }

  private clampPinchCenterY(centerY: number): number {
    if (this.pinchTouchHeight <= 0) {
      return centerY;
    }
    return Math.min(Math.max(centerY, 0), this.pinchTouchHeight - 1);
  }

  private sendPinchMove(): void {
    const half: number = this.pinchTouchSpan / 2;
    const x0: number = this.pinchTouchCenterX - half;
    const x1: number = this.pinchTouchCenterX + half;
    const y: number = this.pinchTouchCenterY;
    GeckoEngine.dispatchMultiTouch(2, [0, 1], [x0, x1], [y, y], [2, 2], [1, 1],
      this.pinchTouchLastTimestamp);
  }

  private finishPinchTouch(timestamp: number): void {
    this.clearPinchIdleTimer();
    if (!this.pinchTouchActive) {
      return;
    }
    if (timestamp > 0) {
      this.pinchTouchLastTimestamp = timestamp;
    }
    const half: number = this.pinchTouchSpan / 2;
    const x0: number = this.pinchTouchCenterX - half;
    const x1: number = this.pinchTouchCenterX + half;
    const y: number = this.pinchTouchCenterY;
    GeckoEngine.dispatchMultiTouch(1, [0, 1], [x0, x1], [y, y], [1, 1], [0, 0],
      this.pinchTouchLastTimestamp);
    this.pinchTouchActive = false;
    this.pinchTouchOwner = PINCH_OWNER_NONE;
  }

  private cancelPinchTouch(timestamp: number): void {
    this.clearPinchIdleTimer();
    if (!this.pinchTouchActive) {
      return;
    }
    if (timestamp > 0) {
      this.pinchTouchLastTimestamp = timestamp;
    }
    const half: number = this.pinchTouchSpan / 2;
    const x0: number = this.pinchTouchCenterX - half;
    const x1: number = this.pinchTouchCenterX + half;
    const y: number = this.pinchTouchCenterY;
    GeckoEngine.dispatchMultiTouch(3, [0, 1], [x0, x1], [y, y], [3, 3], [0, 0],
      this.pinchTouchLastTimestamp);
    this.pinchTouchActive = false;
    this.pinchTouchOwner = PINCH_OWNER_NONE;
  }

  private schedulePinchIdle(): void {
    this.clearPinchIdleTimer();
    this.pinchTouchIdleTimer = setTimeout(() => {
      this.pinchTouchIdleTimer = -1;
      // A missing END must not leave the synthetic fingers stuck down.
      this.finishPinchTouch(this.pinchTouchLastTimestamp);
    }, TOUCHPAD_PINCH_IDLE_MS);
  }

  private clearPinchIdleTimer(): void {
    if (this.pinchTouchIdleTimer >= 0) {
      clearTimeout(this.pinchTouchIdleTimer);
      this.pinchTouchIdleTimer = -1;
    }
  }

  /**
   * Forwards every active pointer to Gecko's existing multi-touch bridge while
   * a touchscreen gesture has 2+ contacts. Single-finger gestures stay on the
   * existing native XComponent path. The C multi-touch batch did not produce
   * DOM multi-pointer input on the target, so this ArkUI TouchEvent route
   * (where event.touches contains all pointers) fills the gap.
   *
   * The bridge keeps its own tracked pointer set. We intentionally send
   * type=MOVE for DOWN/MOVE additions: if the native path already started the
   * gesture this is just a harmless move, while if it did not, the bridge
   * adopts the untracked ids and emits TouchStart for them. This avoids a
   * second pointerdown when both routes are present.
   */
  private handleScreenTouchForward(event: TouchEvent): void {
    const timestamp: number = event.timestamp;
    if (event.type === TouchType.Cancel) {
      if (this.multiForwardActive && this.multiForwardIds.length > 0) {
        const cancelTypes: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 3);
        const cancelPressed: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 0);
        GeckoEngine.dispatchMultiTouch(3, this.multiForwardIds, this.multiForwardXs,
          this.multiForwardYs, cancelTypes, cancelPressed, timestamp);
      }
      this.resetScreenTouchForward();
      return;
    }

    if (!this.multiForwardActive && event.touches.length >= 2) {
      // Activate on ANY event that reports two or more current pointers, not
      // only when event.type is Down. Some frameworks report the second
      // finger's arrival as a Move; keying on event.type would miss it.
      this.multiForwardActive = true;
      this.captureScreenTouches(event);
      this.sendScreenTouchMoveLike(0, timestamp);
      return;
    }

    if (!this.multiForwardActive) {
      return;
    }
    if (event.type === TouchType.Up) {
      this.finishScreenTouchForward(event);
      return;
    }
    if (event.type === TouchType.Down || event.type === TouchType.Move) {
      if (event.touches.length === 0) {
        return;
      }
      this.captureScreenTouches(event);
      this.sendScreenTouchMoveLike(event.type === TouchType.Down ? 0 : 2, timestamp);
    }
  }

  private filledNumberArray(count: number, value: number): Array<number> {
    const result: Array<number> = new Array<number>();
    for (let i = 0; i < count; i++) {
      result.push(value);
    }
    return result;
  }

  private captureScreenTouches(event: TouchEvent): void {
    const ids: Array<number> = new Array<number>();
    const xs: Array<number> = new Array<number>();
    const ys: Array<number> = new Array<number>();
    for (let i = 0; i < event.touches.length; i++) {
      const touch: TouchObject = event.touches[i];
      ids.push(touch.id);
      xs.push(touch.x * this.scaleX());
      ys.push(touch.y * this.scaleY());
    }
    if (ids.length > 0) {
      this.multiForwardIds = ids;
      this.multiForwardXs = xs;
      this.multiForwardYs = ys;
    }
  }

  /** DOWN/MOVE: the native bridge derives the actual message from tracked ids. */
  private sendScreenTouchMoveLike(action: number, timestamp: number): void {
    if (this.multiForwardIds.length === 0) {
      return;
    }
    const types: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 2);
    const pressed: Array<number> = this.filledNumberArray(this.multiForwardIds.length, 1);
    GeckoEngine.dispatchMultiTouch(action, this.multiForwardIds, this.multiForwardXs,
      this.multiForwardYs, types, pressed, timestamp);
  }

  private finishScreenTouchForward(event: TouchEvent): void {
    const timestamp: number = event.timestamp;
    const previousIds: Array<number> = this.multiForwardIds;
    if (previousIds.length === 0) {
      this.resetScreenTouchForward();
      return;
    }

    // changedTouches identifies the lifted points; fall back to "previously
    // tracked but no longer present in touches" if a device reports no type.
    const ended: Array<number> = new Array<number>();
    for (let i = 0; i < event.changedTouches.length; i++) {
      const touch: TouchObject = event.changedTouches[i];
      if ((touch.type === TouchType.Up || touch.type === TouchType.Cancel) &&
        previousIds.indexOf(touch.id) >= 0 && ended.indexOf(touch.id) < 0) {
        ended.push(touch.id);
      }
    }
    if (ended.length === 0) {
      for (let i = 0; i < previousIds.length; i++) {
        const id: number = previousIds[i];
        let stillPresent: boolean = false;
        for (let j = 0; j < event.touches.length; j++) {
          if (event.touches[j].id === id) {
            stillPresent = true;
            break;
          }
        }
        if (!stillPresent && ended.indexOf(id) < 0) {
          ended.push(id);
        }
      }
    }
    if (ended.length === 0) {
      for (let i = 0; i < previousIds.length; i++) {
        if (ended.indexOf(previousIds[i]) < 0) {
          ended.push(previousIds[i]);
        }
      }
    }

    const types: Array<number> = new Array<number>();
    const pressed: Array<number> = new Array<number>();
    for (let i = 0; i < previousIds.length; i++) {
      const isEnded: boolean = ended.indexOf(previousIds[i]) >= 0;
      types.push(isEnded ? 1 : 2);
      pressed.push(isEnded ? 0 : 1);
    }
    GeckoEngine.dispatchMultiTouch(1, previousIds, this.multiForwardXs,
      this.multiForwardYs, types, pressed, timestamp);

    // The native bridge emits one TouchEnd containing all tracked pointers.
    // If a finger remains, give that remaining pointer a fresh TouchStart so
    // it can continue receiving pointermove events (pointerdown after up).
    const remainingIds: Array<number> = new Array<number>();
    const remainingXs: Array<number> = new Array<number>();
    const remainingYs: Array<number> = new Array<number>();
    for (let i = 0; i < previousIds.length; i++) {
      const id: number = previousIds[i];
      if (ended.indexOf(id) >= 0) {
        continue;
      }
      remainingIds.push(id);
      remainingXs.push(this.multiForwardXs[i]);
      remainingYs.push(this.multiForwardYs[i]);
    }
    if (remainingIds.length === 0) {
      this.resetScreenTouchForward();
      return;
    }

    this.multiForwardIds = remainingIds;
    this.multiForwardXs = remainingXs;
    this.multiForwardYs = remainingYs;
    const startTypes: Array<number> = this.filledNumberArray(remainingIds.length, 0);
    const startPressed: Array<number> = this.filledNumberArray(remainingIds.length, 1);
    GeckoEngine.dispatchMultiTouch(2, remainingIds, remainingXs, remainingYs,
      startTypes, startPressed, timestamp);
  }

  private resetScreenTouchForward(): void {
    this.multiForwardActive = false;
    this.multiForwardIds = new Array<number>();
    this.multiForwardXs = new Array<number>();
    this.multiForwardYs = new Array<number>();
  }

  /**
   * Touchscreen pinch path. The XComponent's C-level multi-touch batch did not
   * produce pinch zoom on the target device, so this regular ArkUI overlay also
   * observes raw touch events and drives the same synthetic two-pointer APZ
   * pinch bridge used for the touchpad gesture.
   *
   * Only exactly two touches are handled. A two-finger pan keeps the span
   * almost constant and is left alone until the span changes by 2%.
   */
  private handleScreenTouch(event: TouchEvent): void {
    const timestamp: number = event.timestamp;
    if (event.type === TouchType.Cancel) {
      if (this.pinchTouchActive && this.pinchTouchOwner === PINCH_OWNER_TOUCHSCREEN) {
        this.cancelPinchTouch(timestamp);
      }
      this.touchPinchCandidate = false;
      return;
    }
    if (event.type === TouchType.Up) {
      if (this.pinchTouchActive && this.pinchTouchOwner === PINCH_OWNER_TOUCHSCREEN) {
        this.finishPinchTouch(timestamp);
      }
      this.touchPinchCandidate = false;
      return;
    }
    if (event.touches.length !== 2) {
      if (this.pinchTouchActive && this.pinchTouchOwner === PINCH_OWNER_TOUCHSCREEN) {
        this.finishPinchTouch(timestamp);
      }
      this.touchPinchCandidate = false;
      return;
    }

    const first: TouchObject = event.touches[0];
    const second: TouchObject = event.touches[1];
    const scaleX: number = this.scaleX();
    const scaleY: number = this.scaleY();
    const dx: number = (first.x - second.x) * scaleX;
    const dy: number = (first.y - second.y) * scaleY;
    const span: number = Math.sqrt(dx * dx + dy * dy);
    const centerX: number = (first.x + second.x) * 0.5 * scaleX;
    const centerY: number = (first.y + second.y) * 0.5 * scaleY;

    if (this.pinchTouchActive && this.pinchTouchOwner === PINCH_OWNER_TOUCHSCREEN) {
      this.updateScreenPinch(centerX, centerY, span, timestamp);
      return;
    }

    if (event.type === TouchType.Down) {
      this.touchPinchCandidate = true;
      this.touchPinchInitialSpan = span;
      this.touchPinchInitialCenterX = centerX;
      this.touchPinchInitialCenterY = centerY;
      return;
    }

    // TouchType.Move with exactly two active fingers.
    if (!this.touchPinchCandidate) {
      this.touchPinchCandidate = true;
      this.touchPinchInitialSpan = span;
      this.touchPinchInitialCenterX = centerX;
      this.touchPinchInitialCenterY = centerY;
      return;
    }
    if (this.touchPinchInitialSpan <= 1.0) {
      this.touchPinchInitialSpan = span;
      return;
    }
    const ratio: number = span / this.touchPinchInitialSpan;
    if (Math.abs(ratio - 1.0) <= TOUCH_PINCH_START_THRESHOLD) {
      return;
    }
    this.touchPinchCandidate = false;
    this.beginScreenPinch(this.touchPinchInitialCenterX, this.touchPinchInitialCenterY,
      this.touchPinchInitialSpan, timestamp);
    this.updateScreenPinch(centerX, centerY, span, timestamp);
  }

  private beginScreenPinch(centerX: number, centerY: number, span: number, timestamp: number): void {
    if (this.pinchTouchActive) {
      this.finishPinchTouch(timestamp);
    }
    if (!this.measurePinchSurface()) {
      return;
    }
    this.pinchTouchOwner = PINCH_OWNER_TOUCHSCREEN;
    this.pinchTouchStartScale = 1.0;
    this.pinchTouchInitialSpan = span > 1.0 ? span : 1.0;
    this.pinchTouchSpan = this.pinchTouchInitialSpan;
    this.pinchTouchLastTimestamp = timestamp;
    this.pinchTouchCenterX = this.clampPinchCenterX(centerX, this.pinchTouchSpan);
    this.pinchTouchCenterY = this.clampPinchCenterY(centerY);
    this.pinchTouchActive = true;
    this.sendPinchStart();
    this.schedulePinchIdle();
  }

  private updateScreenPinch(centerX: number, centerY: number, span: number, timestamp: number): void {
    if (!this.pinchTouchActive || this.pinchTouchOwner !== PINCH_OWNER_TOUCHSCREEN) {
      return;
    }
    this.pinchTouchLastTimestamp = timestamp;
    let safeSpan: number = span > 1.0 ? span : 1.0;
    const maxSpan: number = Math.min(this.pinchTouchWidth, this.pinchTouchHeight) * 0.95;
    if (maxSpan > 24.0) {
      safeSpan = Math.min(safeSpan, maxSpan);
    }
    this.pinchTouchSpan = safeSpan;
    this.pinchTouchCenterX = this.clampPinchCenterX(centerX, safeSpan);
    this.pinchTouchCenterY = this.clampPinchCenterY(centerY);
    this.sendPinchMove();
    this.schedulePinchIdle();
  }

  private queueTouchpadScroll(dx: number, dy: number, event: AxisEvent): void {
    this.touchpadScrollDX += dx / TOUCHPAD_VP_PER_LINE_X;
    this.touchpadScrollDY += dy / TOUCHPAD_VP_PER_LINE_Y;
    this.touchpadScrollX = event.x * this.scaleX();
    this.touchpadScrollY = event.y * this.scaleY();
    if (this.touchpadScrollTimer < 0) {
      this.touchpadScrollTimer = setTimeout(() => {
        this.touchpadScrollTimer = -1;
        this.flushTouchpadScroll();
      }, TOUCHPAD_SCROLL_FRAME_MS);
    }
  }

  private flushTouchpadScroll(): void {
    if (this.touchpadScrollTimer >= 0) {
      clearTimeout(this.touchpadScrollTimer);
      this.touchpadScrollTimer = -1;
    }
    const dx: number = this.touchpadScrollDX;
    const dy: number = this.touchpadScrollDY;
    this.touchpadScrollDX = 0;
    this.touchpadScrollDY = 0;
    if (Math.abs(dx) > 0.0001 || Math.abs(dy) > 0.0001) {
      GeckoViewBoot.scroll(dx, dy, this.touchpadScrollX, this.touchpadScrollY);
    }
  }

  private discardTouchpadScroll(): void {
    if (this.touchpadScrollTimer >= 0) {
      clearTimeout(this.touchpadScrollTimer);
      this.touchpadScrollTimer = -1;
    }
    this.touchpadScrollDX = 0;
    this.touchpadScrollDY = 0;
  }

  /** ArkUI MouseButton -> OHOS mouse button (0=left,1=middle,2=right). */
  private mapButton(button: MouseButton): number {
    if (button === MouseButton.Right) {
      return 2;
    }
    if (button === MouseButton.Middle) {
      return 1;
    }
    return 0;
  }

  private handleKey(event: KeyEvent): boolean {
    if (event.type !== KeyType.Down && event.type !== KeyType.Up) {
      return false;
    }
    if (this.consumeFullscreenKey(event)) {
      return true;
    }
    // OHOS key action: 0=down, 1=up.
    const action: number = event.type === KeyType.Down ? 0 : 1;
    if (event.keyCode === KeyCode.KEYCODE_DEL || event.keyCode === KeyCode.KEYCODE_FORWARD_DEL) {
      if (event.type === KeyType.Down) {
        if (this.lastImeText.length > 0) {
          const nextText: string = this.lastImeText.substring(0, this.lastImeText.length - 1);
          this.lastImeText = nextText;
          this.imeText = nextText;
        }
        GeckoViewBoot.deleteText(1);
      }
      return true;
    }
    GeckoViewBoot.key(action, event.keyCode, 0);
    return true;
  }

  /** F11 toggles browser fullscreen and is consumed before reaching Gecko. */
  private consumeFullscreenKey(event: KeyEvent): boolean {
    if (event.keyCode !== KeyCode.KEYCODE_F11) {
      return false;
    }
    if (event.type === KeyType.Down) {
      this.onToggleFullscreen();
    }
    return true;
  }

  private handleSurfaceCreated(): void {
    try {
      const createdId: string = this.controller.getXComponentSurfaceId();
      this.surfaceId = createdId;
      this.statusText = `Surface ready: ${createdId}`;

      const metrics = new SurfaceMetrics();
      metrics.surfaceId = createdId;
      const rect: SurfaceRect = this.controller.getXComponentSurfaceRect();
      metrics.width = rect.surfaceWidth;
      metrics.height = rect.surfaceHeight;
      metrics.density = display.getDefaultDisplaySync().densityPixels;

      hilog.info(DOMAIN, TAG, 'Surface created id=%{public}s %{public}dx%{public}d',
        createdId, metrics.width, metrics.height);
      this.onSurfaceReady(metrics);
    } catch (error) {
      this.statusText = 'Surface created but metrics are unavailable';
      hilog.error(DOMAIN, TAG, 'Failed to read surface metrics: %{public}s', JSON.stringify(error));
    }
  }

  private handleSurfaceDestroyed(): void {
    const previousId: string = this.surfaceId;
    this.surfaceId = '';
    this.statusText = 'Native surface destroyed';
    hilog.info(DOMAIN, TAG, 'Surface destroyed id=%{public}s', previousId);
    if (previousId.length > 0) {
      this.onSurfaceLost(previousId);
    }
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      XComponent({ id: this.surfaceElementId, type: XComponentType.SURFACE, controller: this.controller, libraryname: 'geckoxcomp' })
        .width('100%')
        .height('100%')
        .onLoad(() => {
          this.handleSurfaceCreated();
        })
        .onDestroy(() => {
          this.handleSurfaceDestroyed();
        })

        .onAreaChange((oldArea: Area, newArea: Area) => {
          const oldW: number = this.compWidth;
          const oldH: number = this.compHeight;
          this.compWidth = Number(newArea.width);
          this.compHeight = Number(newArea.height);
          hilog.info(DOMAIN, TAG, 'areaChange vp=%{public}dx%{public}d old=%{public}dx%{public}d',
            this.compWidth, this.compHeight, oldW, oldH);
          // Keyboard/window resize: push new surface size to Gecko (debounced).
          try {
            const size: SurfaceSizeReport = GeckoViewBoot.surfaceSize();
            if (oldW > 0 && oldH > 0 && size.width > 0 && size.height > 0 &&
              (this.compWidth !== oldW || this.compHeight !== oldH)) {
              const rect: SurfaceRect = this.controller.getXComponentSurfaceRect();
              const pxW: number = rect.surfaceWidth;
              const pxH: number = rect.surfaceHeight;
              this.pendingResizePx = pxW;
              this.pendingResizePy = pxH;
              if (this.resizeTimer >= 0) {
                clearTimeout(this.resizeTimer);
              }
              this.resizeTimer = setTimeout(() => {
                GeckoViewBoot.resizeSurface(this.pendingResizePx, this.pendingResizePy);
                GeckoViewBoot.forceRepaint();
                this.resizeTimer = -1;
              }, 250);
            }
          } catch (error) {
            hilog.warn(DOMAIN, TAG, 'resize after area change failed');
          }
        })
        .onTouch((event: TouchEvent) => {
          this.handleTouch(event);
        })
        .onMouse((event: MouseEvent) => {
          this.handleMouse(event);
        })
        .onSizeChange((oldArea: SizeOptions, newArea: SizeOptions) => {
          hilog.info(DOMAIN, TAG, 'sizeChange w=%{public}d h=%{public}d', Number(newArea.width), Number(newArea.height));
          try {
            const rect: SurfaceRect = this.controller.getXComponentSurfaceRect();
            if (rect.surfaceWidth > 0 && rect.surfaceHeight > 0 &&
              (rect.surfaceWidth !== this.pendingResizePx || rect.surfaceHeight !== this.pendingResizePy)) {
              this.pendingResizePx = rect.surfaceWidth;
              this.pendingResizePy = rect.surfaceHeight;
              GeckoViewBoot.resizeSurface(rect.surfaceWidth, rect.surfaceHeight);
              GeckoViewBoot.forceRepaint();
            }
          } catch (error) {
            hilog.warn(DOMAIN, TAG, 'sizeChange sync failed');
          }
        })
        .onKeyEvent((event: KeyEvent) => {
          return this.handleKey(event);
        })

      // XComponent suppresses JS general/axis callbacks when libraryname is
      // configured (pointer events go only to the C-API). This normal
      // transparent node sits above the engine surface only to receive
      // wheel/touchpad AxisEvents and to observe two-finger touch for the
      // synthetic pinch bridge. C-API touch and mouse events still reach the
      // XComponent because the layer is hit-test transparent.
      Stack()
        .id('gecko-axis-overlay')
        .width('100%')
        .height('100%')
        .backgroundColor('#00000000')
        .hitTestBehavior(HitTestMode.Transparent)
        .onAxisEvent((event: AxisEvent) => {
          this.handleAxisEvent(event);
        })
        .onTouch((event: TouchEvent) => {
          this.handleScreenTouchForward(event);
        })

      // Hidden IME bridge: Gecko focuses this TextInput via the IME callback.
      // Only the DELTA between the previous and new value is forwarded, so the
      // page input never receives duplicated characters.
      TextInput({ text: this.imeText, placeholder: '' })
        .id('gecko-ime')
        .width(1)
        .height(1)
        .opacity(0.01)
        .enableKeyboardOnFocus(true)
        .caretColor(Color.Transparent)
        .onChange((value: string) => {
          const previous: string = this.lastImeText;
          if (value.startsWith(previous)) {
            const added: string = value.substring(previous.length);
            if (added.length > 0) {
              GeckoViewBoot.insertText(added);
            }
          } else if (previous.startsWith(value)) {
            GeckoViewBoot.deleteText(previous.length - value.length);
          } else {
            // Replace only the changed suffix: keep the longest common prefix
            // so an IME composition committing over pinyin or replacing a
            // middle candidate deletes exactly what changed.
            let common: number = 0;
            const maxCommon: number = Math.min(previous.length, value.length);
            while (common < maxCommon && previous.charCodeAt(common) === value.charCodeAt(common)) {
              common += 1;
            }
            const removeCount: number = previous.length - common;
            if (removeCount > 0) {
              GeckoViewBoot.deleteText(removeCount);
            }
            const addedSuffix: string = value.substring(common);
            if (addedSuffix.length > 0) {
              GeckoViewBoot.insertText(addedSuffix);
            }
          }
          this.lastImeText = value;
          this.imeText = value;
        })
        .onSubmit(() => {
          GeckoViewBoot.sendEnterKey(0);
        })
        .onKeyPreIme((event: KeyEvent) => {
          return this.consumeFullscreenKey(event);
        })

      if (this.showPlaceholder) {
        Column({ space: 8 }) {
          Text('Gecko render surface')
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor('#E6E6F0')
          Text('XComponent(SURFACE) is live; content rendering is gated behind M3.')
            .fontSize(13)
            .fontColor('#A0A0B8')
            .textAlign(TextAlign.Center)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.statusText)
            .fontSize(11)
            .fontColor('#7C7C96')
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`session=${this.sessionId.length > 0 ? this.sessionId : 'none'}`)
            .fontSize(11)
            .fontColor('#7C7C96')
        }
        .padding(24)
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
        .width('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#101014')
    .onKeyEvent((event: KeyEvent) => {
      return this.consumeFullscreenKey(event);
    })
  }
}

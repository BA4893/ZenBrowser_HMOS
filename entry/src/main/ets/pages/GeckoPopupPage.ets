/**
 * Content page for the floating sign-in subwindow. Gecko's native window
 * pointer is process-global; this page's XComponent takes over the single
 * render surface while the popup window is open, then BrowserPage remounts
 * the main surface after the subwindow is destroyed.
 */
import { GeckoSurface } from '../components/GeckoSurface';

@Entry
@Component
struct GeckoPopupPage {
  build() {
    Stack() {
      GeckoSurface({
        sessionId: '',
        showPlaceholder: false,
        surfaceElementId: 'gecko-popup-surface',
        onToggleFullscreen: () => {
        }
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#101014')
  }
}

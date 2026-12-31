/**
 * Lightweight UI language helper tied to the HarmonyOS PC system language.
 * Components call uiText('English', '中文') for labels; English is the fallback
 * for languages we do not translate yet. EntryAbility initializes this once
 * before the first page is created.
 */
import { i18n } from '@kit.LocalizationKit';

let uiLanguage: string = 'en';

export function initUiLanguage(): void {
  try {
    const language: string = i18n.System.getSystemLanguage().toLowerCase();
    uiLanguage = language.startsWith('zh') ? 'zh' : 'en';
  } catch (error) {
    uiLanguage = 'en';
  }
}

export function isChineseUi(): boolean {
  return uiLanguage === 'zh';
}

export function uiText(english: string, chinese: string): string {
  return uiLanguage === 'zh' ? chinese : english;
}

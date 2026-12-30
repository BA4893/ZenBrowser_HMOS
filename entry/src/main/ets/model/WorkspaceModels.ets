/**
 * Zen workspaces for the HarmonyOS shell.
 *
 * Upstream Zen stores workspaces in Firefox's session store and browser
 * preferences. This port keeps the same user model (name + accent colour +
 * tab list) in an ArkTS-native model owned by WorkspaceStore, because the
 * Firefox desktop frontend is not part of the HarmonyOS embedder.
 */

export class WorkspaceModel {
  id: string = '';
  name: string = '';
  color: string = '#8AB4F8';

  static create(id: string, name: string, color: string): WorkspaceModel {
    const workspace = new WorkspaceModel();
    workspace.id = id;
    workspace.name = name;
    workspace.color = color;
    return workspace;
  }
}

/** Accent colours from Zen's dark palette, plus a couple of harmonious tones. */
export class WorkspacePalette {
  static readonly COLORS: Array<string> = [
    '#8AB4F8',
    '#E4A77B',
    '#8CD1B0',
    '#D9A7E8',
    '#E9899A',
    '#E6CF7F'
  ];

  static colorAt(index: number): string {
    if (index < 0) {
      return WorkspacePalette.COLORS[0];
    }
    return WorkspacePalette.COLORS[index % WorkspacePalette.COLORS.length];
  }

  /** A short, language-neutral glyph for a workspace chip. */
  static glyph(name: string): string {
    const trimmed: string = name.trim();
    if (trimmed.length === 0) {
      return 'Z';
    }
    return trimmed.substring(0, 1).toUpperCase();
  }

  /** Convert a #RRGGBB colour to ArkUI's #AARRGGBB notation. */
  static withAlpha(color: string, alpha: string): string {
    if (color.length === 7 && color.startsWith('#')) {
      return `#${alpha}${color.substring(1)}`;
    }
    return color;
  }
}

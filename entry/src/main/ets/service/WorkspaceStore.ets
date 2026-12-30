/**
 * WorkspaceStore - tiny synchronous JSON persistence for Zen workspaces.
 *
 * The file lives next to session.json in the app sandbox. Tab membership is
 * persisted in session.json (SavedTab.workspaceId); this file only owns the
 * workspace catalogue and the active workspace id.
 */

import { fileIo as fs } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { WorkspaceModel } from '../model/WorkspaceModels';

const DOMAIN: number = 0x0000;
const TAG: string = 'WorkspaceStore';

export class SavedWorkspaceState {
  version: number = 1;
  activeWorkspaceId: string = '';
  workspaces: Array<WorkspaceModel> = [];
}

export class WorkspaceStore {
  private static sInstance: WorkspaceStore | undefined = undefined;

  private filesDir: string = '';
  private path: string = '';

  static instance(): WorkspaceStore {
    if (WorkspaceStore.sInstance === undefined) {
      WorkspaceStore.sInstance = new WorkspaceStore();
    }
    return WorkspaceStore.sInstance;
  }

  configure(filesDir: string): void {
    this.filesDir = filesDir;
    this.path = filesDir + '/zen-workspaces.json';
  }

  save(workspaces: Array<WorkspaceModel>, activeWorkspaceId: string): void {
    if (this.path.length === 0) {
      return;
    }
    try {
      const state = new SavedWorkspaceState();
      state.workspaces = workspaces;
      state.activeWorkspaceId = activeWorkspaceId;
      const tmp: string = this.path + '.tmp';
      const fd = fs.openSync(tmp, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      fs.writeSync(fd.fd, JSON.stringify(state));
      fs.closeSync(fd);
      if (fs.accessSync(this.path)) {
        fs.unlinkSync(this.path);
      }
      fs.renameSync(tmp, this.path);
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'workspace save failed: %{public}s', JSON.stringify(error));
    }
  }

  load(): SavedWorkspaceState | undefined {
    if (this.path.length === 0) {
      return undefined;
    }
    try {
      if (!fs.accessSync(this.path)) {
        return undefined;
      }
      const text: string = fs.readTextSync(this.path);
      if (text.length === 0) {
        return undefined;
      }
      const parsed = JSON.parse(text) as SavedWorkspaceState;
      if (parsed === null || parsed === undefined || !Array.isArray(parsed.workspaces) ||
        parsed.workspaces.length === 0) {
        return undefined;
      }
      const normalized: Array<WorkspaceModel> = [];
      for (let index = 0; index < parsed.workspaces.length; index++) {
        const item = parsed.workspaces[index];
        if (item === undefined || item === null || item.id === undefined || item.name === undefined) {
          continue;
        }
        const color: string = item.color !== undefined && item.color.length > 0 ? item.color : '#8AB4F8';
        normalized.push(WorkspaceModel.create(item.id, item.name, color));
      }
      if (normalized.length === 0) {
        return undefined;
      }
      const state = new SavedWorkspaceState();
      state.version = 1;
      state.workspaces = normalized;
      state.activeWorkspaceId = parsed.activeWorkspaceId !== undefined ? parsed.activeWorkspaceId : '';
      return state;
    } catch (error) {
      hilog.warn(DOMAIN, TAG, 'workspace load failed: %{public}s', JSON.stringify(error));
      return undefined;
    }
  }
}

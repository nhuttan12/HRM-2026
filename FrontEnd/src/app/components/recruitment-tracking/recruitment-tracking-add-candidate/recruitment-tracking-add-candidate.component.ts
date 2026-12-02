import { Component, computed, effect, inject, input, output, signal, untracked } from '@angular/core';
import {
  Candidate,
  hrmTableColumns,
} from '../../candidate-profile/candidate-profile-table/candidate-profile-table.model';
import { RecruitmentTrackingService } from '../recruitment-tracking.service';
import { LibToastService } from '../../libs/lib-toast/lib-toast.service';
import { LibCanvasComponent } from '../../libs/lib-canvas/lib-canvas.component';
import { LibHrmTableComponent } from '../../libs/lib-hrm-table/lib-hrm-table.component';
import { LibInputComponent } from '../../libs/lib-input/lib-input.component';
import { LibSaveButtonComponent } from '../../libs/lib-command-button/lib-save-button/lib-save-button.component';
import { LibTextComponent } from '../../libs/lib-text/lib-text.component';

@Component({
  selector: 'app-recruitment-tracking-add-candidate',
  standalone: true,
  imports: [
    LibCanvasComponent,
    LibHrmTableComponent,
    LibInputComponent,
    LibSaveButtonComponent,
    LibTextComponent,
  ],
  templateUrl: './recruitment-tracking-add-candidate.component.html',
})
export class RecruitmentTrackingAddCandidateComponent {
  private readonly api = inject(RecruitmentTrackingService);
  private readonly toast = inject(LibToastService);
  readonly opened = input(false);
  readonly busy = input(false);
  readonly excludedIds = input<number[]>([]);
  readonly closed = output<void>();
  readonly added = output<Candidate[]>();
  readonly columns = hrmTableColumns;
  readonly keyword = signal('');
  readonly selected = signal<Candidate[]>([]);
  readonly results = signal<Candidate[]>([]);
  readonly page = signal(1);
  readonly totalPages = signal(0);
  readonly loading = signal(false);
  private requestNumber = 0;
  constructor() {
    effect(() => {
      if (this.opened()) void untracked(() => this.search(1));
    });
  }
  readonly candidates = computed(() => {
    const excluded = new Set(this.excludedIds());
    return this.results().filter((candidate) => !excluded.has(candidate.id));
  });

  async search(page: number): Promise<void> {
    const request = ++this.requestNumber;
    this.loading.set(true);
    try {
      const response = await this.api.search(this.keyword().trim(), page);
      if (request !== this.requestNumber) return;
      this.results.set(response.data);
      this.page.set(page);
      this.totalPages.set(response.pagination.totalPages);
      this.selected.set([]);
    } catch {
      if (request === this.requestNumber) {
        this.results.set([]);
        this.selected.set([]);
        this.totalPages.set(0);
        this.toast.error('Không thể tải danh sách ứng viên.');
      }
    } finally {
      if (request === this.requestNumber) this.loading.set(false);
    }
  }

  addSelected(): void {
    const excluded = new Set(this.excludedIds());
    const candidates = this.selected().filter((candidate) => !excluded.has(candidate.id));
    if (!candidates.length || this.busy()) return;
    this.added.emit(candidates);
  }

  close(): void {
    if (this.busy()) return;
    this.requestNumber++;
    this.reset();
    this.closed.emit();
  }

  private reset(): void {
    this.selected.set([]);
    this.keyword.set('');
  }
}

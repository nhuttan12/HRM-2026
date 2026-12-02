import { Component, computed, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { Candidate } from '../candidate-profile/candidate-profile-table/candidate-profile-table.model';
import { RecruitmentBatchService } from '../recruitment-batch/recruitment-batch.service';
import { LibToastService } from '../libs/lib-toast/lib-toast.service';
import { RecruitmentTrackingService } from './recruitment-tracking.service';
import { BatchStatuses, RecruitmentBatch } from '../recruitment-batch/recruitment-batch.model';
import { batchStatusVariant } from '../recruitment-batch/recruitment-batch-status.config';
import { LibLabelComponent } from '../libs/lib-label/lib-label.component';
import { columnsConfig } from '../recruitment-batch/recruitment-batch-header/recruitment-batch-header.config';
import { LibHrmTableComponent } from '../libs/lib-hrm-table/lib-hrm-table.component';
import { LibTextComponent } from '../libs/lib-text/lib-text.component';
import { LibSkeletonComponent } from '../libs/lib-skeleton/lib-skeleton.component';

import {
  InterviewRound,
  TrackingCandidate,
  TrackingStage,
  trackingStageDefinitions,
} from './recruitment-tracking.model';
import { LibCanvasComponent } from '../libs/lib-canvas/lib-canvas.component';
import { RecruitmentTrackingCandidateDetailComponent } from './recruitment-tracking-candidate-detail/recruitment-tracking-candidate-detail.component';
import { RecruitmentTrackingAddCandidateComponent } from './recruitment-tracking-add-candidate/recruitment-tracking-add-candidate.component';
import { RecruitmentTrackingKanbanComponent } from './recruitment-tracking-kanban/recruitment-tracking-kanban.component';

@Component({
  selector: 'app-recruitment-tracking',
  standalone: true,
  imports: [
    LibHrmTableComponent,
    LibCanvasComponent,
    RecruitmentTrackingCandidateDetailComponent,
    LibTextComponent,
    LibLabelComponent,
    LibSkeletonComponent,
    RecruitmentTrackingKanbanComponent,
    RecruitmentTrackingAddCandidateComponent,
  ],
  templateUrl: './recruitment-tracking.component.html',
})
export class RecruitmentTrackingComponent {
  private readonly api = inject(RecruitmentTrackingService);
  private readonly batchApi = inject(RecruitmentBatchService);
  private readonly toast = inject(LibToastService);
  readonly statusVariant = batchStatusVariant;
  readonly columns = columnsConfig;
  readonly listLoading = signal(true);
  readonly kanbanLoading = signal(false);
  readonly busy = signal(false);
  readonly batches = signal<RecruitmentBatch[]>([]);
  constructor() {
    void this.loadBatches();
  }
  private async loadBatches(): Promise<void> {
    try {
      this.batches.set(
        (await this.batchApi.list(false)).filter(
          (batch) =>
            batch.status === BatchStatuses.recruiting || batch.status === BatchStatuses.open,
        ),
      );
    } catch (error) {
      this.showError(error);
    } finally {
      this.listLoading.set(false);
    }
  }
  private showError(error: unknown): void {
    if (error instanceof HttpErrorResponse && error.status === 401) return;
    this.toast.error(
      error instanceof HttpErrorResponse && error.status === 403
        ? 'Bạn không có quyền thực hiện thao tác theo dõi tuyển dụng.'
        : error instanceof HttpErrorResponse && error.status === 409
          ? 'Dữ liệu đã thay đổi, ứng viên đã có trong đợt hoặc đợt đã đóng. Vui lòng kiểm tra lại.'
          : 'Không thể tải hoặc lưu dữ liệu tuyển dụng. Vui lòng thử lại.',
    );
  }
  readonly selectedBatch = signal<RecruitmentBatch | null>(null);
  readonly addCandidateOpened = signal(false);
  readonly detailOpened = signal(false);
  readonly detailCandidate = signal<TrackingCandidate | null>(null);
  readonly selectedRounds = signal<InterviewRound[]>([]);
  private readonly boards = signal<Record<number, TrackingStage[]>>({});
  readonly stages = computed(() => {
    const batch = this.selectedBatch();
    return batch ? (this.boards()[batch.id] ?? []) : [];
  });

  readonly assignedCandidateIds = computed(() =>
    this.stages().flatMap((stage) => stage.candidates.map((candidate) => candidate.id)),
  );

  private async loadBoard(batch: RecruitmentBatch): Promise<void> {
    const candidates = await this.api.board(batch.id);
    if (this.selectedBatch()?.id !== batch.id) return;
    this.boards.update((boards) => ({
      ...boards,
      [batch.id]: trackingStageDefinitions.map((stage) => ({
        ...stage,
        candidates: candidates.filter((candidate) => candidate.stageCode === stage.code),
      })),
    }));
  }

  async addCandidates(candidates: Candidate[]): Promise<void> {
    const batch = this.selectedBatch();
    if (!batch || this.busy()) return;
    this.busy.set(true);
    try {
      await this.api.add(
        batch.id,
        candidates.map((candidate) => candidate.id),
      );
      this.addCandidateOpened.set(false);
      await this.loadBoard(batch);
      this.toast.success('Đã thêm ứng viên vào đợt.');
    } catch (error) {
      this.showError(error);
      try {
        await this.loadBoard(batch);
      } catch {
        /* retain board */
      }
    } finally {
      this.busy.set(false);
    }
  }

  async openCandidateDetail(candidate: TrackingCandidate): Promise<void> {
    const batch = this.selectedBatch();
    if (!batch || this.busy()) return;
    this.busy.set(true);
    try {
      const rounds = await this.api.rounds(batch.id, candidate.id);
      if (this.selectedBatch()?.id === batch.id) {
        this.selectedRounds.set(rounds);
        this.detailCandidate.set(candidate);
        this.detailOpened.set(true);
      }
    } catch (error) {
      this.showError(error);
    } finally {
      this.busy.set(false);
    }
  }

  async updateRounds(rounds: InterviewRound[]): Promise<void> {
    const batch = this.selectedBatch();
    const candidate = this.detailCandidate();
    if (!batch || !candidate || this.busy()) return;
    const previous = this.selectedRounds();
    const changed = rounds.find((round) =>
      previous.some((item) => item.id === round.id && (item.status !== round.status || item.interviewer !== round.interviewer || item.interviewDate !== round.interviewDate)),
    );
    const old = previous.find((item) => item.id === changed?.id);
    if (!old || !changed) return;
    this.busy.set(true);
    try {
      await this.api.updateRound(batch.id, candidate.id, changed.id, old.status, changed.status, changed.interviewer, changed.interviewDate);
      this.selectedRounds.set(rounds);
      await this.loadBoard(batch);
      this.toast.success('Đã cập nhật vòng phỏng vấn.');
    } catch (error) {
      this.showError(error);
      try {
        this.selectedRounds.set(await this.api.rounds(batch.id, candidate.id));
      } catch {
        /* retain data */
      }
    } finally {
      this.busy.set(false);
    }
  }

  closeBatch(): void {
    if (!this.busy()) {
      this.selectedBatch.set(null);
      this.detailOpened.set(false);
    }
  }

  async openBatch(batch: RecruitmentBatch): Promise<void> {
    this.selectedBatch.set(batch);
    this.kanbanLoading.set(true);
    try {
      await this.loadBoard(batch);
    } catch (error) {
      this.showError(error);
      this.selectedBatch.set(null);
    } finally {
      this.kanbanLoading.set(false);
    }
  }

  async updateBoard(next: TrackingStage[]): Promise<void> {
    const batch = this.selectedBatch();
    if (!batch || this.busy()) return;
    const old = this.stages();
    const moved = next
      .flatMap((stage) => stage.candidates.map((candidate) => ({ stage: stage.code, candidate })))
      .find(({ stage, candidate }) =>
        old.some(
          (previous) =>
            previous.code !== stage && previous.candidates.some((item) => item.id === candidate.id),
        ),
      );
    if (!moved) return;
    const previous = old.find((stage) =>
      stage.candidates.some((candidate) => candidate.id === moved.candidate.id),
    );
    if (!previous) return;
    this.busy.set(true);
    this.boards.update((boards) => ({ ...boards, [batch.id]: next }));
    try {
      await this.api.move(batch.id, moved.candidate.id, previous.code, moved.stage);
    } catch (error) {
      this.showError(error);
      try {
        await this.loadBoard(batch);
      } catch {
        this.boards.update((boards) => ({ ...boards, [batch.id]: old }));
      }
    } finally {
      this.busy.set(false);
    }
  }
}

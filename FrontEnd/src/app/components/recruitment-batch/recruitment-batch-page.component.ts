import { Component, signal, computed, OnInit, inject, viewChild } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { RecruitmentBatchHeaderComponent } from './recruitment-batch-header/recruitment-batch-header.component';
import { RecruitmentBatchAddingComponent } from './recruitment-batch-adding/recruitment-batch-adding.component';
import { RecruitmentBatchTableComponent } from './recruitment-batch-table/recruitment-batch-table.component';
import { LibCanvasComponent } from '../libs/lib-canvas/lib-canvas.component';
import { LibTabButtonComponent } from '../libs/lib-command-button/lib-tab-button/lib-tab-button.component';
import { RecruitmentBatchService } from './recruitment-batch.service';
import { LibToastService } from '../libs/lib-toast/lib-toast.service';
import { CreateRecruitmentBatchRequest } from '../../apis/models/create-recruitment-batch-request';
import { columnsConfig } from './recruitment-batch-header/recruitment-batch-header.config';
import {
  ActiveTab,
  BatchTabs,
  ProposalStatuses,
  RecruitmentBatch,
  RecruitmentProposal,
} from './recruitment-batch.model';

@Component({
  selector: 'lib-recruitment-batch',
  standalone: true,
  imports: [
    RecruitmentBatchHeaderComponent,
    RecruitmentBatchAddingComponent,
    RecruitmentBatchTableComponent,
    LibCanvasComponent,
    LibTabButtonComponent,
    FormsModule,
  ],
  templateUrl: './recruitment-batch-page.component.html',
})
export class RecruitmentBatchPageComponent implements OnInit {
  private readonly api = inject(RecruitmentBatchService);
  private readonly toast = inject(LibToastService);
  readonly adding = viewChild(RecruitmentBatchAddingComponent);
  readonly recruitmentBatches = signal<RecruitmentBatch[]>([]);
  readonly recruitmentProposals = signal<RecruitmentProposal[]>([]);
  readonly proposalBatches = computed(() => this.recruitmentProposals());
  readonly pendingProposals = computed(() =>
    this.recruitmentProposals().filter((item) => item.status === ProposalStatuses.pending),
  );
  readonly showAddCanvas = signal(false);
  readonly addMode = signal<'direct' | 'proposal'>('direct');
  readonly showProposalCanvas = signal(false);
  readonly showDetailCanvas = signal(false);
  readonly selectedBatch = signal<RecruitmentBatch[]>([]);
  readonly proposalSelection = signal<RecruitmentBatch[]>([]);
  readonly loading = signal(true);
  readonly busy = signal(false);
  readonly selectedData = signal<RecruitmentBatch[]>([]);
  readonly batchTabs = BatchTabs;
  readonly activeTab = signal<ActiveTab>(BatchTabs.batch);
  readonly columns = columnsConfig;
  batchCode = '';

  ngOnInit(): void {
    void this.load();
  }
  async load(): Promise<void> {
    this.loading.set(true);
    try {
      const [batches, proposals] = await Promise.all([this.api.list(false), this.api.list(true)]);
      this.recruitmentBatches.set(batches);
      this.recruitmentProposals.set(proposals as RecruitmentProposal[]);
    } catch (error) {
      this.showError(error);
    } finally {
      this.loading.set(false);
    }
  }
  private showError(error: unknown): void {
    if (error instanceof HttpErrorResponse && error.status === 401) return;
    if (error instanceof HttpErrorResponse && error.status === 409)
      this.toast.warning('Mã đã tồn tại hoặc đề xuất đã được mở thành đợt.');
    else if (error instanceof HttpErrorResponse && error.status === 403)
      this.toast.error('Tài khoản không có quyền thực hiện thao tác này.');
    else if (error instanceof HttpErrorResponse && error.status === 400)
      this.toast.warning('Dữ liệu không hợp lệ. Vui lòng kiểm tra lại.');
    else this.toast.error('Không thể thực hiện yêu cầu. Vui lòng kiểm tra kết nối backend.');
  }
  onTabChange(tab: ActiveTab): void {
    this.activeTab.set(tab);
    this.selectedData.set([]);
  }
  onAddDirect(): void {
    this.addMode.set('direct');
    this.adding()?.reset();
    this.showAddCanvas.set(true);
  }
  onAddProposal(): void {
    this.addMode.set('proposal');
    this.adding()?.reset();
    this.showAddCanvas.set(true);
  }
  onAddFromProposal(): void {
    this.proposalSelection.set([]);
    this.batchCode = '';
    this.showProposalCanvas.set(true);
  }
  onSelectionChange(selection: RecruitmentBatch[]): void {
    this.selectedData.set(selection);
  }
  onBatchDoubleClick(batch: RecruitmentBatch): void {
    this.selectedBatch.set([batch]);
    this.showDetailCanvas.set(true);
  }
  async create(request: CreateRecruitmentBatchRequest): Promise<void> {
    if (request.startDate && request.endDate && request.startDate > request.endDate) {
      this.toast.warning('Ngày kết thúc phải từ ngày bắt đầu trở đi.');
      return;
    }
    this.busy.set(true);
    try {
      const proposal = this.addMode() === 'proposal';
      await this.api.create(request, proposal);
      this.showAddCanvas.set(false);
      this.activeTab.set(proposal ? BatchTabs.proposal : BatchTabs.batch);
      this.toast.success(proposal ? 'Đã tạo đề xuất tuyển dụng.' : 'Đã mở đợt tuyển dụng.');
      await this.load();
    } catch (error) {
      this.showError(error);
    } finally {
      this.busy.set(false);
    }
  }
  async openSelectedProposal(): Promise<void> {
    const selected = this.proposalSelection();
    if (selected.length !== 1 || !this.batchCode.trim()) {
      this.toast.warning('Chọn một đề xuất và nhập mã đợt tuyển dụng.');
      return;
    }
    this.busy.set(true);
    try {
      await this.api.openFromProposal(selected[0].id, this.batchCode.trim());
      this.showProposalCanvas.set(false);
      this.activeTab.set(BatchTabs.batch);
      this.toast.success('Đã duyệt đề xuất và mở đợt tuyển dụng.');
      await this.load();
    } catch (error) {
      this.showError(error);
    } finally {
      this.busy.set(false);
    }
  }
}

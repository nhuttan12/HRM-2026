import { DatePipe } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { Component, effect, inject, input, signal, untracked } from '@angular/core';
import { RecruitmentBatch } from '../../../recruitment-batch/recruitment-batch.model';
import { LibToastService } from '../../../libs/lib-toast/lib-toast.service';
import { LibCanvasComponent } from '../../../libs/lib-canvas/lib-canvas.component';
import { TrackingCandidate } from '../../recruitment-tracking.model';
import { NegotiationMailPreview, NegotiationStatus, RecruitmentTrackingService } from '../../recruitment-tracking.service';

@Component({ selector: 'app-negotiation', standalone: true, imports: [DatePipe, LibCanvasComponent], templateUrl: './negotiation.component.html' })
export class NegotiationComponent {
  readonly candidate = input.required<TrackingCandidate>();
  readonly batch = input.required<RecruitmentBatch>();
  private readonly api = inject(RecruitmentTrackingService);
  private readonly toast = inject(LibToastService);
  private loadVersion = 0;
  readonly state = signal<NegotiationStatus | null>(null);
  readonly loading = signal(false);
  readonly busy = signal(false);
  readonly previewOpen = signal(false);
  readonly preview = signal<NegotiationMailPreview | null>(null);
  readonly responseOpen = signal(false);
  readonly response = signal<'accepted' | 'declined' | ''>('');
  readonly labels: Record<NegotiationStatus['state'], string> = {
    not_sent: 'Chưa gửi email', sending: 'Đang gửi email', sent: 'Đã gửi · Chờ ứng viên phản hồi',
    accepted: 'Ứng viên đã xác nhận đồng ý', declined: 'Ứng viên đã từ chối',
    failed: 'Không xác nhận được việc gửi', onboarded: 'Đã onboard',
  };
  constructor() {
    effect((onCleanup) => {
      const batch = this.batch().id; const candidate = this.candidate().id;
      let active = true;
      let timer: ReturnType<typeof setTimeout>;
      const poll = async (): Promise<void> => {
        if (!this.busy() && !this.loading()) await this.load(batch, candidate, true);
        if (active) timer = setTimeout(() => void poll(), 15000);
      };
      void untracked(() => this.load(batch, candidate));
      timer = setTimeout(() => void poll(), 15000);
      onCleanup(() => { active = false; clearTimeout(timer); });
    });
  }
  private async load(batchId: number, candidateId: number, silent = false): Promise<void> {
    const version = ++this.loadVersion;
    if (!silent) this.loading.set(true);
    try {
      const data = await this.api.negotiation(batchId, candidateId);
      if (version === this.loadVersion && (!silent || !this.busy()) && this.batch().id === batchId && this.candidate().id === candidateId) this.state.set(data);
    }
    catch {
      if (!silent && version === this.loadVersion && this.batch().id === batchId && this.candidate().id === candidateId) { this.state.set(null); this.toast.error('Không thể tải thông tin đàm phán.'); }
    }
    finally { if (!silent && version === this.loadVersion && this.batch().id === batchId && this.candidate().id === candidateId) this.loading.set(false); }
  }
  chooseResponse(value: string): void {
    if (value === 'accepted' || value === 'declined') { this.response.set(value); this.responseOpen.set(true); }
  }
  async openPreview(): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    try { this.preview.set(await this.api.emailPreview(this.batch().id, this.candidate().id)); this.previewOpen.set(true); }
    catch { this.toast.error('Không thể tải nội dung xem trước email.'); }
    finally { this.busy.set(false); }
  }
  async saveResponse(): Promise<void> {
    const info = this.state(); const selection = this.response();
    if (!info || !selection || this.busy()) return;
    const batchId = this.batch().id; const candidateId = this.candidate().id;
    this.busy.set(true);
    try {
      await this.api.recordResponse(batchId, candidateId, info.state, selection === 'accepted');
      this.responseOpen.set(false); this.response.set('');
      await this.load(batchId, candidateId);
      this.toast.success('Đã ghi nhận phản hồi thủ công.');
    } catch (error) {
      this.toast.error(error instanceof HttpErrorResponse && error.status === 403 ? 'Bạn không có quyền cập nhật phản hồi.' : 'Không thể cập nhật phản hồi. Dữ liệu có thể đã thay đổi; vui lòng thử lại.');
      await this.load(batchId, candidateId);
    } finally { this.busy.set(false); }
  }
  async action(action: 'send' | 'onboard'): Promise<void> {
    if (this.busy() || (action === 'send' && !this.preview())) return;
    this.busy.set(true);
    const batchId = this.batch().id; const candidateId = this.candidate().id;
    try {
      await this.api.negotiationAction(batchId, candidateId, action, this.preview() ?? undefined);
      if (action === 'send') this.previewOpen.set(false);
      await this.load(batchId, candidateId);
      this.toast.success(action === 'send' ? 'Đã gửi email xác nhận.' : 'Đã tạo hồ sơ nhân viên.');
    } catch (error) {
      this.toast.error(error instanceof HttpErrorResponse && error.status === 503 ? 'Chưa cấu hình gửi email và địa chỉ công khai cho ứng dụng.' :
        error instanceof HttpErrorResponse && error.status === 502 ? 'Không xác nhận được việc gửi. Kiểm tra hộp thư trước khi gửi lại.' :
        error instanceof HttpErrorResponse && error.status === 409 ? 'Điều kiện chưa thỏa mãn hoặc dữ liệu đã thay đổi. Vui lòng tải lại.' : 'Không thể thực hiện thao tác. Vui lòng thử lại.');
      await this.load(batchId, candidateId);
    } finally { this.busy.set(false); }
  }
}

import { Component, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { RecruitmentTrackingService } from '../../recruitment-tracking/recruitment-tracking.service';

@Component({
  selector: 'app-offer-response', standalone: true,
  template: `<main class="flex min-h-dvh items-center justify-center bg-slate-50 px-4"><section class="w-full max-w-lg space-y-5 rounded-2xl bg-white p-8 shadow-sm">
    <h1 class="text-2xl font-semibold">Xác nhận nguyện vọng</h1>
    @if (complete()) { <p role="status">Đã ghi nhận phản hồi của bạn. Cảm ơn bạn!</p> }
    @else {
      <p class="text-sm text-slate-600">Vui lòng chọn phản hồi về kết quả phỏng vấn. Liên kết chỉ sử dụng một lần.</p>
      @if (error()) { <p role="alert" class="text-red-700">{{ error() }}</p> }
      <div class="flex flex-wrap gap-3"><button type="button" class="rounded-lg bg-blue-700 px-4 py-3 font-semibold text-white disabled:opacity-40" [disabled]="busy() || !token" (click)="submit(true)">Tôi đồng ý</button>
      <button type="button" class="rounded-lg border border-slate-300 px-4 py-3 disabled:opacity-40" [disabled]="busy() || !token" (click)="submit(false)">Tôi từ chối</button></div>
    }
  </section></main>`,
})
export class OfferResponseComponent {
  private readonly api = inject(RecruitmentTrackingService);
  readonly token = new URLSearchParams(window.location.hash.slice(1)).get('token') ?? '';
  readonly busy = signal(false);
  readonly complete = signal(false);
  readonly error = signal(this.token ? '' : 'Liên kết không hợp lệ. Vui lòng liên hệ bộ phận tuyển dụng.');
  async submit(accept: boolean): Promise<void> {
    if (!this.token || this.busy()) return;
    this.busy.set(true); this.error.set('');
    try { await this.api.respond(this.token, accept); this.complete.set(true); history.replaceState(null, '', location.pathname); }
    catch (error) { this.error.set(error instanceof HttpErrorResponse && error.status === 400 ? 'Liên kết không hợp lệ, đã hết hạn hoặc đã được sử dụng. Vui lòng liên hệ bộ phận tuyển dụng.' : 'Không thể gửi phản hồi. Vui lòng kiểm tra kết nối và thử lại.'); }
    finally { this.busy.set(false); }
  }
}

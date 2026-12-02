import { AfterViewInit, Component, DestroyRef, inject, signal, viewChild } from '@angular/core';
import { ActivatedRoute, NavigationEnd, Router } from '@angular/router';
import { filter } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { CandidateProfileTableComponent } from './candidate-profile-table/candidate-profile-table.component';
import { LibCandidateProfileHeaderComponent } from './candidate-profile-header/candidate-profile-header.component';
import { LibCanvasComponent } from '../libs/lib-canvas/lib-canvas.component';
import { Candidate } from './candidate-profile-table/candidate-profile-table.model';
import { CandidateProfileDetailComponent } from './candidate-profile-detail/candidate-profile-detail.component';
import { FormsModule } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { CandidatesService } from '../../apis/services/candidates.service';
import { AuthService } from '../../apis/services/auth.service';
import { CreateCandidateRequest } from '../../apis/models/create-candidate-request';
import { LibToastService } from '../libs/lib-toast/lib-toast.service';

@Component({
  selector: 'app-candidate-profile',
  standalone: true,
  imports: [
    LibCanvasComponent,
    LibCandidateProfileHeaderComponent,
    CandidateProfileTableComponent,
    CandidateProfileDetailComponent,
    FormsModule,
  ],
  templateUrl: './candidate-profile-page.component.html',
})
export class CandidateProfilePageComponent implements AfterViewInit {
  readonly selectedCandidateCode = signal<string | null>(null);
  readonly canvasOpened = signal(false);
  readonly candidateDetail = viewChild(CandidateProfileDetailComponent);
  readonly candidateTable = viewChild(CandidateProfileTableComponent);
  readonly isClosing = signal(false);
  readonly candidates = signal<Candidate[]>([]);
  readonly loading = signal(false);
  readonly busy = signal(false);
  readonly addOpened = signal(false);
  readonly currentPage = signal(1);
  readonly totalPages = signal(0);
  selectedCandidates: Candidate[] = [];
  keyword = '';
  form: CreateCandidateRequest = this.emptyForm();
  private requestNumber = 0;
  private readonly api = inject(CandidatesService);
  private readonly auth = inject(AuthService);
  private readonly toast = inject(LibToastService);

  private readonly router = inject(Router);
  private readonly route = inject(ActivatedRoute);
  private readonly destroyRef = inject(DestroyRef);

  ngAfterViewInit(): void {
    void this.loadCandidates();
    this.syncCanvasWithUrl();

    this.router.events
      .pipe(
        filter((event): event is NavigationEnd => event instanceof NavigationEnd),
        takeUntilDestroyed(this.destroyRef),
      )
      .subscribe(() => this.syncCanvasWithUrl());
  }

  private emptyForm(): CreateCandidateRequest {
    return {
      candidateCode: '',
      fullName: '',
      email: '',
      phone: '',
      position: '',
      applicationDate: '',
      educationLevel: '',
    };
  }

  private showError(error: unknown): void {
    if (error instanceof HttpErrorResponse && error.status === 401) {
      this.candidates.set([]);
      this.selectedCandidates = [];
      this.candidateTable()?.clearSelection();
      return;
    } else if (error instanceof HttpErrorResponse && error.status === 403) {
      this.toast.error('Tài khoản không có quyền thực hiện thao tác này.');
    } else if (error instanceof HttpErrorResponse && error.status === 409) {
      this.toast.warning('Mã ứng viên đã tồn tại hoặc hồ sơ đã gắn với đợt tuyển dụng.');
    } else if (error instanceof HttpErrorResponse && error.status === 400) {
      this.toast.warning(
        'Dữ liệu không hợp lệ hoặc phiên bảo vệ CSRF đã hết hạn. Vui lòng thử lại.',
      );
    } else {
      this.toast.error(
        'Không thể thực hiện yêu cầu. Vui lòng kiểm tra dữ liệu và kết nối backend.',
      );
    }
  }

  async loadCandidates(page = 1): Promise<void> {
    const requestNumber = ++this.requestNumber;
    this.loading.set(true);
    try {
      const response = await firstValueFrom(
        this.api.apiCandidatesGet({ keyword: this.keyword, page, pageSize: 25 }),
      );
      if (requestNumber !== this.requestNumber) return;
      this.candidates.set((response.data ?? []).map((item) => ({ ...item, id: Number(item.id) })));
      this.currentPage.set(page);
      this.totalPages.set(Number(response.pagination.totalPages ?? 0));
      this.selectedCandidates = [];
      this.candidateTable()?.clearSelection();
    } catch (error) {
      if (requestNumber === this.requestNumber) this.showError(error);
    } finally {
      if (requestNumber === this.requestNumber) this.loading.set(false);
    }
  }

  private async csrf(): Promise<string> {
    const response = await firstValueFrom(this.auth.apiAuthCsrfGet());
    if (!response.data?.requestToken) throw new Error('Missing CSRF token');
    return response.data.requestToken;
  }

  async createCandidate(): Promise<void> {
    this.busy.set(true);
    try {
      const token = await this.csrf();
      await firstValueFrom(this.api.apiCandidatesPost({ 'X-CSRF-TOKEN': token, body: this.form }));
      this.addOpened.set(false);
      this.form = this.emptyForm();
      this.keyword = '';
      await this.loadCandidates();
      this.toast.success('Đã thêm ứng viên.');
    } catch (error) {
      this.showError(error);
    } finally {
      this.busy.set(false);
    }
  }

  async removeCandidate(): Promise<void> {
    if (this.selectedCandidates.length !== 1) {
      this.toast.warning('Vui lòng chọn một ứng viên để xóa.');
      return;
    }
    const candidate = this.selectedCandidates[0];
    if (!window.confirm(`Xóa hồ sơ ${candidate.fullName} (${candidate.candidateCode})?`)) return;
    this.busy.set(true);
    try {
      const token = await this.csrf();
      await firstValueFrom(
        this.api.apiCandidatesIdDelete({ id: candidate.id, 'X-CSRF-TOKEN': token }),
      );
      await this.loadCandidates(this.currentPage());
      if (this.candidates().length === 0 && this.currentPage() > 1)
        await this.loadCandidates(this.currentPage() - 1);
      this.toast.success('Đã xóa hồ sơ ứng viên.');
    } catch (error) {
      this.showError(error);
    } finally {
      this.busy.set(false);
    }
  }

  private syncCanvasWithUrl(): void {
    if (this.isClosing()) {
      return;
    }

    const code = this.route.snapshot.queryParamMap.get('code');

    if (code) {
      this.selectedCandidateCode.set(code);
    }

    this.canvasOpened.set(Boolean(code));
  }

  async onCandidateClick(candidate: Candidate): Promise<void> {
    this.isClosing.set(false);
    this.selectedCandidateCode.set(candidate.candidateCode);
    if (!this.canvasOpened()) {
      this.canvasOpened.set(true);
    }

    await this.router.navigate([], {
      relativeTo: this.route,
      queryParams: { code: candidate.candidateCode },
    });
  }

  async onCanvasClosed(): Promise<void> {
    this.isClosing.set(true);
    this.canvasOpened.set(false);
    this.candidateDetail()?.resetEditState();

    setTimeout(() => {
      this.selectedCandidateCode.set(null);
      this.isClosing.set(false);

      void this.router.navigate([], {
        relativeTo: this.route,
        queryParams: { code: null },
        queryParamsHandling: 'merge',
        replaceUrl: true,
      });
    }, 460);
  }

  onSearch(keyword: string): void {
    this.keyword = keyword;
    void this.loadCandidates();
  }

  onAdd(): void {
    this.form = this.emptyForm();
    this.addOpened.set(true);
  }
}

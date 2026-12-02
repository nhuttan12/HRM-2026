import { Component, HostListener, inject, signal } from '@angular/core';
import { NavigationEnd, NavigationSkipped, Router, RouterOutlet } from '@angular/router';
import { filter, firstValueFrom } from 'rxjs';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthSessionService } from '../core/auth/auth-session.service';
import { LibToastService } from '../components/libs/lib-toast/lib-toast.service';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { LibSidebarComponent } from '../components/libs/lib-sidebar/lib-sidebar.component';

@Component({
  selector: 'app-main-layout',
  imports: [RouterOutlet, LibSidebarComponent],
  templateUrl: './main-layout.html',
  styleUrl: './main-layout.scss',
})
export class MainLayout {
  private readonly auth = inject(AuthSessionService);
  private readonly router = inject(Router);
  private readonly toast = inject(LibToastService);
  readonly desktopSidebarOpen = signal(true);
  readonly mobileSidebarOpen = signal(false);
  readonly loggingOut = signal(false);

  async logout(): Promise<void> {
    if (this.loggingOut()) return;
    this.loggingOut.set(true);
    try {
      await firstValueFrom(this.auth.logout());
      await this.router.navigate(['/login'], { replaceUrl: true });
    } catch (error) {
      if (error instanceof HttpErrorResponse && error.status === 401) {
        await this.router.navigate(['/login'], { replaceUrl: true });
      } else {
        this.toast.error('Không thể đăng xuất. Vui lòng kiểm tra kết nối và thử lại.');
      }
    } finally {
      this.loggingOut.set(false);
    }
  }

  constructor() {
    inject(Router)
      .events.pipe(
        filter((event) => event instanceof NavigationEnd || event instanceof NavigationSkipped),
        takeUntilDestroyed(),
      )
      .subscribe(() => this.mobileSidebarOpen.set(false));
  }

  @HostListener('document:keydown.escape')
  closeMobileSidebar(): void {
    this.mobileSidebarOpen.set(false);
  }

  @HostListener('window:resize')
  onResize(): void {
    if (window.innerWidth >= 1024) this.mobileSidebarOpen.set(false);
  }
}

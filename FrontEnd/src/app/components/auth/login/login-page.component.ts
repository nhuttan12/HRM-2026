import { Component, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { firstValueFrom } from 'rxjs';
import { AuthSessionService } from '../../../core/auth/auth-session.service';

@Component({
  selector: 'app-login-page',
  standalone: true,
  imports: [FormsModule, RouterLink],
  templateUrl: './login-page.component.html',
})
export class LoginPageComponent {
  private readonly auth = inject(AuthSessionService);
  private readonly route = inject(ActivatedRoute);
  private readonly router = inject(Router);
  readonly busy = signal(false);
  readonly error = signal('');
  readonly expired = this.route.snapshot.queryParamMap.get('reason') === 'expired';
  userName = '';
  password = '';

  async login(): Promise<void> {
    if (this.busy()) return;
    this.busy.set(true);
    this.error.set('');
    try {
      await firstValueFrom(this.auth.login(this.userName, this.password));
      this.password = '';
      const returnUrl = this.route.snapshot.queryParamMap.get('returnUrl');
      const safeUrl =
        returnUrl?.startsWith('/') &&
        !returnUrl.startsWith('//') &&
        !returnUrl.startsWith('/login') &&
        !returnUrl.includes('\\')
          ? returnUrl
          : '/candidate-profile';
      await this.router.navigateByUrl(safeUrl, { replaceUrl: true });
    } catch (error) {
      this.error.set(
        error instanceof HttpErrorResponse && error.status === 401
          ? 'Tên đăng nhập hoặc mật khẩu không đúng.'
          : 'Không thể đăng nhập. Vui lòng kiểm tra kết nối và thử lại.',
      );
    } finally {
      this.busy.set(false);
    }
  }
}

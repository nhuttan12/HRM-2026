import { Component, inject, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { FormsModule } from '@angular/forms';
import { RouterLink } from '@angular/router';
import { firstValueFrom } from 'rxjs';
import { AuthSessionService } from '../../../core/auth/auth-session.service';

@Component({
  selector: 'app-register-page',
  standalone: true,
  imports: [FormsModule, RouterLink],
  templateUrl: './register-page.component.html',
})
export class RegisterPageComponent {
  private readonly auth = inject(AuthSessionService);
  readonly busy = signal(false);
  readonly error = signal('');
  readonly registered = signal(false);
  userName = '';
  password = '';
  confirmPassword = '';

  async register(): Promise<void> {
    if (this.busy()) return;
    this.error.set('');
    if (!this.userName.trim() || this.userName.trim().length > 256) {
      this.error.set('Vui lòng nhập tên đăng nhập không quá 256 ký tự.');
      return;
    }
    if (!this.password.trim() || this.password.length < 12 || this.password.length > 1024) {
      this.error.set('Mật khẩu phải có từ 12 đến 1024 ký tự.');
      return;
    }
    if (this.password !== this.confirmPassword) {
      this.error.set('Mật khẩu xác nhận không khớp.');
      return;
    }
    this.busy.set(true);
    try {
      await firstValueFrom(this.auth.register(this.userName, this.password));
      this.password = '';
      this.confirmPassword = '';
      this.registered.set(true);
    } catch (error) {
      this.error.set(
        error instanceof HttpErrorResponse && error.status === 409
          ? 'Tên đăng nhập đã tồn tại. Vui lòng chọn tên khác hoặc liên hệ quản trị viên.'
          : error instanceof HttpErrorResponse && error.status === 400
            ? 'Thông tin đăng ký không hợp lệ. Vui lòng kiểm tra lại.'
            : 'Không thể đăng ký. Vui lòng kiểm tra kết nối và thử lại.',
      );
    } finally {
      this.busy.set(false);
    }
  }
}

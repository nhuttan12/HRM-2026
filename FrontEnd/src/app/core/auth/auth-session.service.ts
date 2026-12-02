import { Injectable, inject } from '@angular/core';
import { HttpContext } from '@angular/common/http';
import { map, Observable, switchMap } from 'rxjs';
import { AuthService } from '../../apis/services/auth.service';
import { SKIP_AUTH_REDIRECT } from './auth.interceptor';

@Injectable({ providedIn: 'root' })
export class AuthSessionService {
  private readonly api = inject(AuthService);

  checkSession(): Observable<void> {
    const context = new HttpContext().set(SKIP_AUTH_REDIRECT, true);
    return this.api.apiAuthMeGet(undefined, context).pipe(map(() => undefined));
  }

  login(userName: string, password: string): Observable<void> {
    return this.api.apiAuthCsrfGet().pipe(
      switchMap(({ data }) => {
        if (!data?.requestToken) throw new Error('Không thể lấy mã bảo vệ phiên.');
        return this.api.apiAuthLoginPost({
          'X-CSRF-TOKEN': data.requestToken,
          body: { userName: userName.trim(), password },
        });
      }),
      switchMap(() => this.api.apiAuthCsrfGet()),
      map(() => undefined),
    );
  }

  register(userName: string, password: string): Observable<void> {
    return this.api.apiAuthCsrfGet().pipe(
      switchMap(({ data }) => {
        if (!data?.requestToken) throw new Error('Không thể lấy mã bảo vệ phiên.');
        return this.api.apiAuthRegisterPost({
          'X-CSRF-TOKEN': data.requestToken,
          body: { userName: userName.trim(), password },
        });
      }),
      map(() => undefined),
    );
  }

  logout(): Observable<void> {
    const context = new HttpContext().set(SKIP_AUTH_REDIRECT, true);
    return this.api.apiAuthCsrfGet().pipe(
      switchMap(({ data }) => {
        if (!data?.requestToken) throw new Error('Không thể lấy mã bảo vệ phiên.');
        return this.api.apiAuthLogoutPost({ 'X-CSRF-TOKEN': data.requestToken }, context);
      }),
      map(() => undefined),
    );
  }
}

import { HttpErrorResponse } from '@angular/common/http';
import { inject } from '@angular/core';
import { CanActivateFn, Router } from '@angular/router';
import { catchError, map, of } from 'rxjs';
import { AuthSessionService } from './auth-session.service';
import { LibToastService } from '../../components/libs/lib-toast/lib-toast.service';

export const authGuard: CanActivateFn = (_route, state) => {
  const auth = inject(AuthSessionService);
  const router = inject(Router);
  const toast = inject(LibToastService);
  return auth.checkSession().pipe(
    map(() => true),
    catchError((error: unknown) => {
      if (error instanceof HttpErrorResponse && error.status === 401) {
        return of(router.createUrlTree(['/login'], { queryParams: { returnUrl: state.url } }));
      }
      toast.error('Không thể kiểm tra phiên đăng nhập. Vui lòng kiểm tra kết nối và thử lại.');
      return of(false);
    }),
  );
};

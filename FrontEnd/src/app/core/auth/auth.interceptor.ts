import { HttpContextToken, HttpErrorResponse, HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { Router } from '@angular/router';
import { catchError, throwError } from 'rxjs';
import { ApiConfiguration } from '../../apis/api-configuration';

// The route guard handles its own 401 so it can preserve the requested URL.
export const SKIP_AUTH_REDIRECT = new HttpContextToken<boolean>(() => false);

export const authInterceptor: HttpInterceptorFn = (request, next) => {
  const router = inject(Router);
  const baseUrl = new URL(inject(ApiConfiguration).rootUrl || '/', document.baseURI);
  const requestUrl = new URL(request.url, document.baseURI);
  const apiPath = `${baseUrl.pathname.replace(/\/$/, '')}/api/`;
  const publicAuthPaths = ['auth/csrf', 'auth/login', 'auth/register'];
  const isApi = requestUrl.origin === baseUrl.origin && requestUrl.pathname.startsWith(apiPath);
  const isPublicAuth = publicAuthPaths.includes(requestUrl.pathname.slice(apiPath.length));

  return next(request).pipe(
    catchError((error: unknown) => {
      if (
        isApi &&
        !isPublicAuth &&
        !request.context.get(SKIP_AUTH_REDIRECT) &&
        error instanceof HttpErrorResponse &&
        error.status === 401 &&
        !router.url.startsWith('/login') &&
        !router.getCurrentNavigation()?.finalUrl?.toString().startsWith('/login')
      ) {
        void router.navigate(['/login'], {
          queryParams: { returnUrl: router.url, reason: 'expired' },
          replaceUrl: true,
        });
      }
      return throwError(() => error);
    }),
  );
};

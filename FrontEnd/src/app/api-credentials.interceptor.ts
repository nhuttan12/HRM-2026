import { HttpInterceptorFn } from '@angular/common/http';
import { inject } from '@angular/core';
import { ApiConfiguration } from './apis/api-configuration';

// The backend authenticates with a cookie; limit credentialed requests to its API.
export const apiCredentialsInterceptor: HttpInterceptorFn = (request, next) => {
  const baseUrl = new URL(inject(ApiConfiguration).rootUrl || '/', document.baseURI);
  const requestUrl = new URL(request.url, document.baseURI);
  const apiPath = `${baseUrl.pathname.replace(/\/$/, '')}/api/`;
  return next(
    requestUrl.origin === baseUrl.origin && requestUrl.pathname.startsWith(apiPath)
      ? request.clone({ withCredentials: true })
      : request,
  );
};

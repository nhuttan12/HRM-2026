import { ApplicationConfig, isDevMode, provideBrowserGlobalErrorListeners } from '@angular/core';
import { provideRouter } from '@angular/router';

import { routes } from './app.routes';
import { providePrimeNG } from 'primeng/config';
import Aura from '@primeuix/themes/aura';
import { provideHttpClient, withInterceptors } from '@angular/common/http';
import { apiCredentialsInterceptor } from './api-credentials.interceptor';
import { authInterceptor } from './core/auth/auth.interceptor';
import { provideApiConfiguration } from './apis/api-configuration';
import { environment } from '../environments/environment.development';

export const appConfig: ApplicationConfig = {
  providers: [
    provideBrowserGlobalErrorListeners(),
    provideRouter(routes),
    provideHttpClient(withInterceptors([apiCredentialsInterceptor, authInterceptor])),
    ...(isDevMode() ? [provideApiConfiguration('')] : []),
    providePrimeNG({
      theme: {
        preset: Aura,
      },
      license: environment.primengLicense,
    }),
  ],
};

import { HttpClient, provideHttpClient, withInterceptors } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { TestBed } from '@angular/core/testing';
import { Router } from '@angular/router';
import { ApiConfiguration } from '../../apis/api-configuration';
import { apiCredentialsInterceptor } from '../../api-credentials.interceptor';
import { authInterceptor } from './auth.interceptor';

describe('authInterceptor', () => {
  let http: HttpClient;
  let backend: HttpTestingController;
  const router = {
    url: '/candidate-profile?code=UV001',
    navigate: vi.fn().mockResolvedValue(true),
    getCurrentNavigation: vi.fn().mockReturnValue(null),
  };

  beforeEach(() => {
    router.navigate.mockClear();
    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(withInterceptors([apiCredentialsInterceptor, authInterceptor])),
        provideHttpClientTesting(),
        { provide: ApiConfiguration, useValue: { rootUrl: '' } },
        { provide: Router, useValue: router },
      ],
    });
    http = TestBed.inject(HttpClient);
    backend = TestBed.inject(HttpTestingController);
  });

  afterEach(() => backend.verify());

  it('redirects an expired authenticated API request and preserves the destination', () => {
    http.get('/api/candidates').subscribe({ error: () => undefined });
    const request = backend.expectOne('/api/candidates');
    expect(request.request.withCredentials).toBe(true);
    request.flush({}, { status: 401, statusText: 'Unauthorized' });
    expect(router.navigate).toHaveBeenCalledWith(['/login'], {
      queryParams: { returnUrl: '/candidate-profile?code=UV001', reason: 'expired' },
      replaceUrl: true,
    });
  });

  it.each([
    ['/api/auth/login', 401],
    ['/api/candidates', 403],
    ['/api/candidates', 500],
    ['https://example.com/api/candidates', 401],
  ])('does not redirect for %s with status %i', (url, status) => {
    http.get(url).subscribe({ error: () => undefined });
    backend.expectOne(url).flush({}, { status, statusText: 'Error' });
    expect(router.navigate).not.toHaveBeenCalled();
  });
});

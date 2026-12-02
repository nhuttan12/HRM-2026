import { HttpErrorResponse } from '@angular/common/http';
import { TestBed } from '@angular/core/testing';
import {
  ActivatedRouteSnapshot,
  GuardResult,
  provideRouter,
  Router,
  RouterStateSnapshot,
  UrlTree,
} from '@angular/router';
import { firstValueFrom, Observable, of, throwError } from 'rxjs';
import { authGuard } from './auth.guard';
import { AuthSessionService } from './auth-session.service';

describe('authGuard', () => {
  const checkSession = vi.fn();
  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideRouter([]), { provide: AuthSessionService, useValue: { checkSession } }],
    });
  });

  async function runGuard(): Promise<GuardResult> {
    const route = {} as ActivatedRouteSnapshot;
    const state = { url: '/candidate-profile?code=UV001' } as RouterStateSnapshot;
    return firstValueFrom(
      TestBed.runInInjectionContext(() => authGuard(route, state)) as Observable<GuardResult>,
    );
  }

  it('allows a valid session', async () => {
    checkSession.mockReturnValue(of(undefined));
    expect(await runGuard()).toBe(true);
  });

  it('redirects an unauthorized session to login with the original URL', async () => {
    checkSession.mockReturnValue(throwError(() => new HttpErrorResponse({ status: 401 })));
    const result = await runGuard();
    expect(result).toBeInstanceOf(UrlTree);
    expect(TestBed.inject(Router).serializeUrl(result as UrlTree)).toBe(
      '/login?returnUrl=%2Fcandidate-profile%3Fcode%3DUV001',
    );
  });

  it('does not report a network failure as an expired session', async () => {
    checkSession.mockReturnValue(throwError(() => new HttpErrorResponse({ status: 0 })));
    expect(await runGuard()).toBe(false);
  });
});

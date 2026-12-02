import { TestBed } from '@angular/core/testing';
import { firstValueFrom, of } from 'rxjs';
import { AuthService } from '../../apis/services/auth.service';
import { AuthSessionService } from './auth-session.service';

describe('AuthSessionService', () => {
  const csrf = vi.fn();
  const login = vi.fn();
  const register = vi.fn();
  const logout = vi.fn();

  beforeEach(() => {
    csrf.mockReset();
    login.mockReset();
    register.mockReset();
    logout.mockReset();
    TestBed.configureTestingModule({
      providers: [
        {
          provide: AuthService,
          useValue: {
            apiAuthCsrfGet: csrf,
            apiAuthLoginPost: login,
            apiAuthRegisterPost: register,
            apiAuthLogoutPost: logout,
          },
        },
      ],
    });
  });

  it('uses a CSRF token for login and refreshes it after authentication', async () => {
    csrf
      .mockReturnValueOnce(of({ data: { requestToken: 'first' } }))
      .mockReturnValueOnce(of({ data: { requestToken: 'second' } }));
    login.mockReturnValue(of(null));

    await firstValueFrom(TestBed.inject(AuthSessionService).login(' admin ', 'password'));

    expect(login).toHaveBeenCalledWith({
      'X-CSRF-TOKEN': 'first',
      body: { userName: 'admin', password: 'password' },
    });
    expect(csrf).toHaveBeenCalledTimes(2);
  });

  it('does not submit credentials if the CSRF token is missing', async () => {
    csrf.mockReturnValue(of({ data: null }));
    await expect(
      firstValueFrom(TestBed.inject(AuthSessionService).login('admin', 'password')),
    ).rejects.toThrow();
    expect(login).not.toHaveBeenCalled();
  });

  it('registers with a CSRF token and a trimmed username', async () => {
    csrf.mockReturnValue(of({ data: { requestToken: 'register-token' } }));
    register.mockReturnValue(of(null));
    await firstValueFrom(
      TestBed.inject(AuthSessionService).register(' employee ', 'long-password'),
    );
    expect(register).toHaveBeenCalledWith({
      'X-CSRF-TOKEN': 'register-token',
      body: { userName: 'employee', password: 'long-password' },
    });
  });

  it('sends a CSRF token when revoking the session', async () => {
    csrf.mockReturnValue(of({ data: { requestToken: 'logout-token' } }));
    logout.mockReturnValue(of(null));
    await firstValueFrom(TestBed.inject(AuthSessionService).logout());
    expect(logout).toHaveBeenCalledWith({ 'X-CSRF-TOKEN': 'logout-token' }, expect.anything());
  });
});

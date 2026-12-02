import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { ApiConfiguration } from '../../apis/api-configuration';
import { AuthService } from '../../apis/services/auth.service';
import { PermissionGrant } from './role-permissions.model';

@Injectable({ providedIn: 'root' })
export class RolePermissionsService {
  private readonly http = inject(HttpClient);
  private readonly config = inject(ApiConfiguration);
  private readonly auth = inject(AuthService);

  async list(): Promise<PermissionGrant[]> {
    const response = await firstValueFrom(
      this.http.get<{ data: PermissionGrant[] }>(`${this.config.rootUrl}/api/role-permissions`),
    );
    return response.data;
  }

  async set(grant: PermissionGrant, granted: boolean): Promise<void> {
    const token = (await firstValueFrom(this.auth.apiAuthCsrfGet())).data?.requestToken;
    if (!token) throw new Error('Missing CSRF token');
    await firstValueFrom(
      this.http.put(
        `${this.config.rootUrl}/api/role-permissions/${grant.roleId}`,
        { permissionId: grant.permissionId, granted },
        { headers: { 'X-CSRF-TOKEN': token } },
      ),
    );
  }
}

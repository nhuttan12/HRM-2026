import { Component, computed, inject, OnInit, signal } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { LibSkeletonComponent } from '../libs/lib-skeleton/lib-skeleton.component';
import { LibModalComponent } from '../libs/lib-modal/lib-modal.component';
import { LibToastService } from '../libs/lib-toast/lib-toast.service';
import { permissionLabels } from './role-permissions.config';
import { PermissionGrant } from './role-permissions.model';
import { RolePermissionsService } from './role-permissions.service';

@Component({
  selector: 'app-role-permissions',
  standalone: true,
  imports: [LibSkeletonComponent, LibModalComponent],
  templateUrl: './role-permissions-page.component.html',
})
export class RolePermissionsPageComponent implements OnInit {
  private readonly api = inject(RolePermissionsService);
  private readonly toast = inject(LibToastService);
  readonly grants = signal<PermissionGrant[]>([]);
  readonly loading = signal(true);
  readonly saving = signal(false);
  readonly failed = signal(false);
  readonly labels = permissionLabels;
  readonly roles = computed(() =>
    Array.from(
      new Map(this.grants().map((g) => [g.roleId, { id: g.roleId, name: g.roleName }])).values(),
    ),
  );
  readonly selectedRole = signal<number | null>(null);
  readonly rolePickerOpen = signal(false);
  readonly selectedRoleName = computed(
    () => this.roles().find((role) => role.id === this.selectedRole())?.name ?? 'Chọn vai trò',
  );
  readonly selectedGrants = computed(() =>
    this.grants().filter((g) => g.roleId === this.selectedRole()),
  );

  ngOnInit(): void {
    void this.load();
  }
  selectRole(id: number): void {
    this.selectedRole.set(id);
    this.rolePickerOpen.set(false);
  }
  async load(): Promise<void> {
    this.loading.set(true);
    this.failed.set(false);
    try {
      this.grants.set(await this.api.list());
      if (!this.roles().some((r) => r.id === this.selectedRole()))
        this.selectedRole.set(this.roles()[0]?.id ?? null);
    } catch (error) {
      this.failed.set(true);
      if (!(error instanceof HttpErrorResponse && error.status === 401))
        this.toast.error(
          error instanceof HttpErrorResponse && error.status === 403
            ? 'Chỉ quản trị viên được quản lý phân quyền.'
            : 'Không thể tải danh sách phân quyền.',
        );
    } finally {
      this.loading.set(false);
    }
  }
  async toggle(grant: PermissionGrant, event: Event): Promise<void> {
    const checkbox = event.target as HTMLInputElement;
    const value = checkbox.checked;
    this.saving.set(true);
    try {
      await this.api.set(grant, value);
      this.grants.update((items) =>
        items.map((item) =>
          item.roleId === grant.roleId && item.permissionId === grant.permissionId
            ? { ...item, granted: value }
            : item,
        ),
      );
      this.toast.success('Đã cập nhật quyền.');
    } catch (error) {
      checkbox.checked = grant.granted;
      if (!(error instanceof HttpErrorResponse && error.status === 401))
        this.toast.error('Không thể cập nhật quyền. Vui lòng thử lại.');
    } finally {
      this.saving.set(false);
    }
  }
}

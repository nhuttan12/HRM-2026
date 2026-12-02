export interface PermissionGrant {
  roleId: number;
  roleName: string;
  permissionId: number;
  code: string;
  description: string | null;
  granted: boolean;
  editable: boolean;
}

export interface PermissionRole {
  id: number;
  name: string;
}

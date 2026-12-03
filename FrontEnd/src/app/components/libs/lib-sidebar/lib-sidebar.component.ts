import { Component, input, output } from '@angular/core';
import { RouterModule } from '@angular/router';
import { PanelMenuModule } from 'primeng/panelmenu';
import { MenuItem } from 'primeng/api';
import { LibTextComponent } from '../lib-text/lib-text.component';

@Component({
  selector: 'lib-sidebar',
  standalone: true,
  imports: [RouterModule, PanelMenuModule, LibTextComponent],
  templateUrl: './lib-sidebar.component.html',
})
export class LibSidebarComponent {
  readonly showClose = input(false);
  readonly loggingOut = input(false);
  readonly closeRequested = output<void>();
  readonly logoutRequested = output<void>();
  readonly menuItems: MenuItem[] = [
    {
      label: 'Ứng viên',
      icon: 'pi pi-user',
      routerLink: '/candidate-profile',
    },
    {
      label: 'Đợt tuyển dụng',
      icon: 'pi pi-briefcase',
      routerLink: '/recruitment-batch',
    },
    {
      label: 'Theo dõi tuyển dụng',
      icon: 'pi pi-chart-line',
      routerLink: '/recruitment-tracking',
    },
    {
      label: 'Phân quyền',
      icon: 'pi pi-shield',
      routerLink: '/role-permissions',
    },
  ];
}

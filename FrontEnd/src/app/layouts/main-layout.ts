import { Component, HostListener, inject, signal } from '@angular/core';
import { NavigationEnd, NavigationSkipped, Router, RouterOutlet } from '@angular/router';
import { filter } from 'rxjs';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';
import { LibSidebarComponent } from '../components/libs/lib-sidebar/lib-sidebar.component';

@Component({
  selector: 'app-main-layout',
  imports: [RouterOutlet, LibSidebarComponent],
  templateUrl: './main-layout.html',
  styleUrl: './main-layout.scss',
})
export class MainLayout {
  readonly desktopSidebarOpen = signal(true);
  readonly mobileSidebarOpen = signal(false);

  constructor() {
    inject(Router)
      .events.pipe(
        filter((event) => event instanceof NavigationEnd || event instanceof NavigationSkipped),
        takeUntilDestroyed(),
      )
      .subscribe(() => this.mobileSidebarOpen.set(false));
  }

  @HostListener('document:keydown.escape')
  closeMobileSidebar(): void {
    this.mobileSidebarOpen.set(false);
  }

  @HostListener('window:resize')
  onResize(): void {
    if (window.innerWidth >= 1024) this.mobileSidebarOpen.set(false);
  }
}

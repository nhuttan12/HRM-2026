import { Component, input, output, ViewEncapsulation } from '@angular/core';
import { DialogModule } from 'primeng/dialog';

@Component({
  selector: 'lib-modal',
  standalone: true,
  imports: [DialogModule],
  templateUrl: './lib-modal.component.html',
  styleUrl: './lib-modal.component.css',
  encapsulation: ViewEncapsulation.None,
})
export class LibModalComponent {
  readonly title = input.required<string>();
  readonly opened = input(false);
  readonly closed = output<void>();

  onVisibleChange(visible: boolean): void {
    if (!visible) this.closed.emit();
  }
}

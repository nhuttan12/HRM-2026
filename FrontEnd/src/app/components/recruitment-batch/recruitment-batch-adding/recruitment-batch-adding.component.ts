import { Component, input, output, signal } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { LibCanvasComponent } from '../../libs/lib-canvas/lib-canvas.component';
import { CreateRecruitmentBatchRequest } from '../../../apis/models/create-recruitment-batch-request';

@Component({
  selector: 'lib-recruitment-batch-adding',
  standalone: true,
  imports: [LibCanvasComponent, FormsModule],
  templateUrl: './recruitment-batch-adding.component.html',
})
export class RecruitmentBatchAddingComponent {
  readonly opened = input(false);
  readonly proposal = input(false);
  readonly busy = input(false);
  readonly closed = output<void>();
  readonly saved = output<CreateRecruitmentBatchRequest>();
  readonly form = signal<CreateRecruitmentBatchRequest>(this.empty());

  private empty(): CreateRecruitmentBatchRequest {
    return {
      code: '',
      name: '',
      position: '',
      quantity: 1,
      startDate: '',
      endDate: '',
      experienceYears: null,
    };
  }

  reset(): void {
    this.form.set(this.empty());
  }

  submit(): void {
    const value = this.form();
    this.saved.emit({
      ...value,
      quantity: Number(value.quantity),
      experienceYears:
        value.experienceYears == null || value.experienceYears === ''
          ? null
          : Number(value.experienceYears),
    });
  }
}

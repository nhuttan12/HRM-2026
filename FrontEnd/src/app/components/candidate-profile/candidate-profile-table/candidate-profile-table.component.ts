import { Component, input, output } from '@angular/core';
import { LibHrmTableComponent } from '../../libs/lib-hrm-table/lib-hrm-table.component';
import { LibSkeletonComponent } from '../../libs/lib-skeleton/lib-skeleton.component';
import { Candidate, hrmTableColumns } from './candidate-profile-table.model';

@Component({
  selector: 'app-candidate-profile-table',
  standalone: true,
  imports: [LibHrmTableComponent, LibSkeletonComponent],
  templateUrl: './candidate-profile-table.component.html',
})
export class CandidateProfileTableComponent {
  readonly loading = input(false);

  readonly skeletonRows = Array.from({ length: 7 });
  readonly columns = hrmTableColumns;
  readonly candidates = input<Candidate[]>([]);

  selectedCandidates: Candidate[] = [];

  clearSelection(): void {
    this.selectedCandidates = [];
  }

  readonly selectionAction = output<Candidate[]>();
  readonly candidateClick = output<Candidate>();

  onSelectionChange(selected: Candidate[]): void {
    this.selectedCandidates = selected;

    this.selectionAction.emit(selected);
  }

  onCandidateClick(candidate: Candidate): void {
    this.candidateClick.emit(candidate);
  }
}

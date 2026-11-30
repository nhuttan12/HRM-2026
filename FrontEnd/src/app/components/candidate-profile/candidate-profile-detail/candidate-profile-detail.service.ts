import { Injectable, inject } from '@angular/core';
import { map, Observable } from 'rxjs';
import { CandidatesService } from '../../../apis/services/candidates.service';
import { CandidateProfileDetail } from './candidate-profile-detail.model';

@Injectable({ providedIn: 'root' })
export class CandidateDetailService {
  private readonly api = inject(CandidatesService);

  getByCode(code: string): Observable<CandidateProfileDetail> {
    return this.api.apiCandidatesCodeGet({ code }).pipe(
      map(({ data }) => {
        if (!data) throw new Error('Không tìm thấy hồ sơ ứng viên.');
        const gender = data.gender;
        return {
          ...data,
          gender: gender === 'male' || gender === 'female' || gender === 'other' ? gender : null,
          experienceYears: data.experienceYears == null ? null : Number(data.experienceYears),
          expectedSalary: data.expectedSalary == null ? null : Number(data.expectedSalary),
          skills: data.skills.map((row) => ({
            ...row,
            yearsOfExperience: Number(row.yearsOfExperience),
          })),
          degrees: data.degrees.map((row) => ({
            ...row,
            studyYear: row.studyYear == null ? null : Number(row.studyYear),
            graduationYear: row.graduationYear == null ? null : Number(row.graduationYear),
          })),
          relatives: data.relatives.map((row) => ({
            ...row,
            birthYear: row.birthYear == null ? null : Number(row.birthYear),
          })),
          socialLinks: data.socialLinks ?? {
            facebook: null,
            linkedin: null,
            github: null,
            portfolio: null,
          },
        };
      }),
    );
  }
}

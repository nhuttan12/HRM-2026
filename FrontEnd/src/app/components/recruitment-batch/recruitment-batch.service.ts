import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { ApiConfiguration } from '../../apis/api-configuration';
import { AuthService } from '../../apis/services/auth.service';
import { RecruitmentBatchesService } from '../../apis/services/recruitment-batches.service';
import { CreateRecruitmentBatchRequest } from '../../apis/models/create-recruitment-batch-request';
import { RecruitmentBatch } from './recruitment-batch.model';

interface ListResponse {
  data: RecruitmentBatch[];
}

@Injectable({ providedIn: 'root' })
export class RecruitmentBatchService {
  private readonly http = inject(HttpClient);
  private readonly config = inject(ApiConfiguration);
  private readonly auth = inject(AuthService);
  private readonly api = inject(RecruitmentBatchesService);

  async list(proposals: boolean): Promise<RecruitmentBatch[]> {
    const result = await firstValueFrom(
      this.http.get<ListResponse>(
        `${this.config.rootUrl}/api/recruitment-batches${proposals ? '/proposals' : ''}`,
      ),
    );
    return result.data;
  }

  private async csrf(): Promise<string> {
    const token = (await firstValueFrom(this.auth.apiAuthCsrfGet())).data?.requestToken;
    if (!token) throw new Error('Missing CSRF token');
    return token;
  }

  async create(body: CreateRecruitmentBatchRequest, proposal: boolean): Promise<void> {
    const token = await this.csrf();
    if (proposal) {
      await firstValueFrom(
        this.http.post(`${this.config.rootUrl}/api/recruitment-batches/proposals`, body, {
          headers: { 'X-CSRF-TOKEN': token },
        }),
      );
    } else {
      await firstValueFrom(this.api.apiRecruitmentBatchesPost({ body, 'X-CSRF-TOKEN': token }));
    }
  }

  async openFromProposal(proposalId: number, code: string): Promise<void> {
    const token = await this.csrf();
    await firstValueFrom(
      this.http.post(
        `${this.config.rootUrl}/api/recruitment-batches/from-proposal`,
        { proposalId, code },
        { headers: { 'X-CSRF-TOKEN': token } },
      ),
    );
  }
}

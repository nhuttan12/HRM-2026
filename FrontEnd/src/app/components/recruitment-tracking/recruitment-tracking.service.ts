import { HttpClient } from '@angular/common/http';
import { Injectable, inject } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { ApiConfiguration } from '../../apis/api-configuration';
import { AuthService } from '../../apis/services/auth.service';
import { Candidate } from '../candidate-profile/candidate-profile-table/candidate-profile-table.model';
import {
  InterviewRound,
  RecruitmentStatus,
  TrackingCandidate,
  TrackingStageCode,
} from './recruitment-tracking.model';

interface Envelope<T> {
  data: T;
  pagination: { totalPages: number };
}
export interface BoardCandidate extends TrackingCandidate {
  stageCode: TrackingStageCode;
}
interface RoundDto {
  id: number;
  name: string;
  interviewer: string;
  interviewDate: string | null;
  status: RecruitmentStatus;
}
export interface NegotiationStatus {
  state: 'not_sent' | 'sending' | 'sent' | 'accepted' | 'declined' | 'failed' | 'onboarded';
  sentAtUtc: string | null;
  respondedAtUtc: string | null;
  employeeCode: string | null;
  eligible: boolean;
  responseSource: 'link' | 'manual' | null;
  respondedBy: string | null;
}
export interface NegotiationMailPreview { recipient: string; subject: string; body: string }

@Injectable({ providedIn: 'root' })
export class RecruitmentTrackingService {
  private readonly http = inject(HttpClient);
  private readonly root = inject(ApiConfiguration).rootUrl;
  private readonly auth = inject(AuthService);
  private base(batchId: number): string {
    return `${this.root}/api/recruitment-batches/${batchId}/tracking`;
  }
  private async token(): Promise<string> {
    const token = (await firstValueFrom(this.auth.apiAuthCsrfGet())).data?.requestToken;
    if (!token) throw new Error('Missing CSRF token');
    return token;
  }
  async board(batchId: number): Promise<BoardCandidate[]> {
    return (
      await firstValueFrom(
        this.http.get<Envelope<BoardCandidate[]>>(`${this.base(batchId)}/candidates`),
      )
    ).data;
  }
  async search(keyword: string, page: number): Promise<Envelope<Candidate[]>> {
    return firstValueFrom(
      this.http.get<Envelope<Candidate[]>>(`${this.root}/api/candidates`, {
        params: { keyword, page, pageSize: 25 },
      }),
    );
  }
  async add(batchId: number, candidateIds: number[]): Promise<void> {
    const token = await this.token();
    await firstValueFrom(
      this.http.post(
        `${this.base(batchId)}/candidates`,
        { candidateIds },
        { headers: { 'X-CSRF-TOKEN': token } },
      ),
    );
  }
  async move(
    batchId: number,
    candidateId: number,
    previousStage: TrackingStageCode,
    stage: TrackingStageCode,
  ): Promise<void> {
    const token = await this.token();
    await firstValueFrom(
      this.http.put(
        `${this.base(batchId)}/candidates/${candidateId}/stage`,
        { previousStage, stage },
        { headers: { 'X-CSRF-TOKEN': token } },
      ),
    );
  }
  async rounds(batchId: number, candidateId: number): Promise<InterviewRound[]> {
    const result = await firstValueFrom(
      this.http.get<Envelope<RoundDto[]>>(`${this.base(batchId)}/candidates/${candidateId}/rounds`),
    );
    return result.data.map((round) => ({
      ...round,
      id: String(round.id),
      interviewer: round.interviewer || 'Chưa cập nhật',
      interviewDate: round.interviewDate || 'Chưa cập nhật',
    }));
  }
  async updateRound(
    batchId: number,
    candidateId: number,
    roundId: string,
    previousStatus: RecruitmentStatus,
    status: RecruitmentStatus,
    interviewer: string,
    interviewDate: string,
  ): Promise<void> {
    const token = await this.token();
    await firstValueFrom(
      this.http.put(
        `${this.base(batchId)}/candidates/${candidateId}/rounds/${roundId}`,
        { previousStatus, status, updateSchedule: true, interviewer: interviewer === 'Chưa cập nhật' ? '' : interviewer, interviewDate: interviewDate === 'Chưa cập nhật' || !interviewDate ? null : interviewDate },
        { headers: { 'X-CSRF-TOKEN': token } },
      ),
    );
  }
  async negotiation(batchId: number, candidateId: number): Promise<NegotiationStatus> {
    return (await firstValueFrom(this.http.get<Envelope<NegotiationStatus>>(`${this.base(batchId)}/candidates/${candidateId}/negotiation`))).data;
  }
  async emailPreview(batchId: number, candidateId: number): Promise<NegotiationMailPreview> {
    return (await firstValueFrom(this.http.get<Envelope<NegotiationMailPreview>>(`${this.base(batchId)}/candidates/${candidateId}/negotiation/email-preview`))).data;
  }
  async recordResponse(batchId: number, candidateId: number, previousState: NegotiationStatus['state'], accept: boolean): Promise<void> {
    const token = await this.token();
    await firstValueFrom(this.http.put(`${this.base(batchId)}/candidates/${candidateId}/negotiation/response`, { previousState, accept }, { headers: { 'X-CSRF-TOKEN': token } }));
  }
  async negotiationAction(batchId: number, candidateId: number, action: 'send' | 'onboard', preview?: NegotiationMailPreview): Promise<void> {
    const token = await this.token();
    await firstValueFrom(this.http.post(`${this.base(batchId)}/candidates/${candidateId}/negotiation/${action}`, action === 'send' ? preview : {}, { headers: { 'X-CSRF-TOKEN': token } }));
  }
  async respond(token: string, accept: boolean): Promise<void> {
    const csrf = await this.token();
    await firstValueFrom(this.http.post(`${this.root}/api/offer-response`, { token, accept }, { headers: { 'X-CSRF-TOKEN': csrf } }));
  }
}

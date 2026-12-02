export const CandidateDetailSections = { overview: 'overview', interviews: 'interviews', negotiation: 'negotiation' } as const;
export type CandidateDetailSection =
  (typeof CandidateDetailSections)[keyof typeof CandidateDetailSections];

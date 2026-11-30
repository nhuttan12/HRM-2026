using BackEnd.Data.Configurations;
using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;

namespace BackEnd.Data.Context;

public partial class HrmDbContext : DbContext
{
    public HrmDbContext(DbContextOptions<HrmDbContext> options)
        : base(options)
    {
    }

    public virtual DbSet<BatchCandidate> BatchCandidates { get; set; }

    public virtual DbSet<BatchCertificateRequirement> BatchCertificateRequirements { get; set; }

    public virtual DbSet<BatchDegreeRequirement> BatchDegreeRequirements { get; set; }

    public virtual DbSet<BatchSkillRequirement> BatchSkillRequirements { get; set; }

    public virtual DbSet<Candidate> Candidates { get; set; }

    public virtual DbSet<CandidateCertificate> CandidateCertificates { get; set; }

    public virtual DbSet<CandidateDegree> CandidateDegrees { get; set; }

    public virtual DbSet<CandidateRelative> CandidateRelatives { get; set; }

    public virtual DbSet<CandidateSkill> CandidateSkills { get; set; }

    public virtual DbSet<CandidateSocialLink> CandidateSocialLinks { get; set; }

    public virtual DbSet<CandidateWorkHistory> CandidateWorkHistories { get; set; }

    public virtual DbSet<InterviewRound> InterviewRounds { get; set; }

    public virtual DbSet<RecruitmentBatch> RecruitmentBatches { get; set; }

    public virtual DbSet<RecruitmentProposal> RecruitmentProposals { get; set; }

    public virtual DbSet<TrackingStage> TrackingStages { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.ApplyConfiguration(new BatchCandidateConfiguration());

        modelBuilder.ApplyConfiguration(new BatchCertificateRequirementConfiguration());

        modelBuilder.ApplyConfiguration(new BatchDegreeRequirementConfiguration());

        modelBuilder.ApplyConfiguration(new BatchSkillRequirementConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateCertificateConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateDegreeConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateRelativeConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateSkillConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateSocialLinkConfiguration());

        modelBuilder.ApplyConfiguration(new CandidateWorkHistoryConfiguration());

        modelBuilder.ApplyConfiguration(new InterviewRoundConfiguration());

        modelBuilder.ApplyConfiguration(new RecruitmentBatchConfiguration());

        modelBuilder.ApplyConfiguration(new RecruitmentProposalConfiguration());

        modelBuilder.ApplyConfiguration(new TrackingStageConfiguration());

        OnModelCreatingPartial(modelBuilder);
    }

    partial void OnModelCreatingPartial(ModelBuilder modelBuilder);
}

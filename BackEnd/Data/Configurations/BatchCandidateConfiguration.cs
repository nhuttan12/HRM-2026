using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class BatchCandidateConfiguration : IEntityTypeConfiguration<BatchCandidate>
{
    public void Configure(EntityTypeBuilder<BatchCandidate> entity)
    {
        entity.ToTable("BatchCandidate");

        entity.HasIndex(e => e.CandidateId, "IX_BatchCandidate_CandidateId");

        entity.HasIndex(e => e.StageCode, "IX_BatchCandidate_StageCode");

        entity.HasIndex(e => new { e.BatchId, e.CandidateId }, "UQ_BatchCandidate_BatchId_CandidateId").IsUnique();

        entity.Property(e => e.RecruitmentStatus).HasMaxLength(255);
        entity.Property(e => e.StageCode).HasMaxLength(255);

        entity.HasOne(d => d.Batch).WithMany(p => p.BatchCandidates)
            .HasForeignKey(d => d.BatchId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchCandidate_RecruitmentBatch");

        entity.HasOne(d => d.Candidate).WithMany(p => p.BatchCandidates)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchCandidate_Candidate");

        entity.HasOne(d => d.StageCodeNavigation).WithMany(p => p.BatchCandidates)
            .HasForeignKey(d => d.StageCode)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchCandidate_TrackingStage");
    }
}

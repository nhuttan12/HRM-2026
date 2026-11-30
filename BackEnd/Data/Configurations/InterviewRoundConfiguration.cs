using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class InterviewRoundConfiguration : IEntityTypeConfiguration<InterviewRound>
{
    public void Configure(EntityTypeBuilder<InterviewRound> entity)
    {
        entity.ToTable("InterviewRound");

        entity.HasIndex(e => e.BatchCandidateId, "IX_InterviewRound_BatchCandidateId");

        entity.Property(e => e.InterviewDate).HasPrecision(0);
        entity.Property(e => e.Interviewer).HasMaxLength(255);
        entity.Property(e => e.Name).HasMaxLength(255);
        entity.Property(e => e.RoundCode).HasMaxLength(255);
        entity.Property(e => e.Status).HasMaxLength(255);

        entity.HasOne(d => d.BatchCandidate).WithMany(p => p.InterviewRounds)
            .HasForeignKey(d => d.BatchCandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_InterviewRound_BatchCandidate");
    }
}

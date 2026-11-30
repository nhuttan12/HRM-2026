using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateWorkHistoryConfiguration : IEntityTypeConfiguration<CandidateWorkHistory>
{
    public void Configure(EntityTypeBuilder<CandidateWorkHistory> entity)
    {
        entity.ToTable("CandidateWorkHistory");

        entity.HasIndex(e => e.CandidateId, "IX_CandidateWorkHistory_CandidateId");

        entity.Property(e => e.CompanyName).HasMaxLength(255);
        entity.Property(e => e.JobTitle).HasMaxLength(255);

        entity.HasOne(d => d.Candidate).WithMany(p => p.CandidateWorkHistories)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateWorkHistory_Candidate");
    }
}

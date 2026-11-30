using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateRelativeConfiguration : IEntityTypeConfiguration<CandidateRelative>
{
    public void Configure(EntityTypeBuilder<CandidateRelative> entity)
    {
        entity.ToTable("CandidateRelative");

        entity.HasIndex(e => e.CandidateId, "IX_CandidateRelative_CandidateId");

        entity.Property(e => e.CurrentOccupation).HasMaxLength(255);
        entity.Property(e => e.FullName).HasMaxLength(255);
        entity.Property(e => e.Relationship).HasMaxLength(255);

        entity.HasOne(d => d.Candidate).WithMany(p => p.CandidateRelatives)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateRelative_Candidate");
    }
}

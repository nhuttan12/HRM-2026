using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateDegreeConfiguration : IEntityTypeConfiguration<CandidateDegree>
{
    public void Configure(EntityTypeBuilder<CandidateDegree> entity)
    {
        entity.ToTable("CandidateDegree");

        entity.HasIndex(e => e.CandidateId, "IX_CandidateDegree_CandidateId");

        entity.Property(e => e.GraduationType).HasMaxLength(255);
        entity.Property(e => e.Major).HasMaxLength(255);
        entity.Property(e => e.SchoolName).HasMaxLength(255);

        entity.HasOne(d => d.Candidate).WithMany(p => p.CandidateDegrees)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateDegree_Candidate");
    }
}

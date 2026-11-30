using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class BatchDegreeRequirementConfiguration : IEntityTypeConfiguration<BatchDegreeRequirement>
{
    public void Configure(EntityTypeBuilder<BatchDegreeRequirement> entity)
    {
        entity.ToTable("BatchDegreeRequirement");

        entity.HasIndex(e => e.BatchId, "IX_BatchDegreeRequirement_BatchId");

        entity.Property(e => e.GraduationType).HasMaxLength(255);
        entity.Property(e => e.Major).HasMaxLength(255);
        entity.Property(e => e.SchoolName).HasMaxLength(255);

        entity.HasOne(d => d.Batch).WithMany(p => p.BatchDegreeRequirements)
            .HasForeignKey(d => d.BatchId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchDegreeRequirement_RecruitmentBatch");
    }
}

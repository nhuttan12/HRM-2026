using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class BatchSkillRequirementConfiguration : IEntityTypeConfiguration<BatchSkillRequirement>
{
    public void Configure(EntityTypeBuilder<BatchSkillRequirement> entity)
    {
        entity.ToTable("BatchSkillRequirement");

        entity.HasIndex(e => e.BatchId, "IX_BatchSkillRequirement_BatchId");

        entity.Property(e => e.CompanyName).HasMaxLength(255);
        entity.Property(e => e.Skill).HasMaxLength(255);
        entity.Property(e => e.YearsOfExperience).HasColumnType("decimal(9, 2)");

        entity.HasOne(d => d.Batch).WithMany(p => p.BatchSkillRequirements)
            .HasForeignKey(d => d.BatchId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchSkillRequirement_RecruitmentBatch");
    }
}

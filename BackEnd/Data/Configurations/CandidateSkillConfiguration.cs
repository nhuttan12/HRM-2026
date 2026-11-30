using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateSkillConfiguration : IEntityTypeConfiguration<CandidateSkill>
{
    public void Configure(EntityTypeBuilder<CandidateSkill> entity)
    {
        entity.ToTable("CandidateSkill");

        entity.HasIndex(e => e.CandidateId, "IX_CandidateSkill_CandidateId");

        entity.Property(e => e.CompanyName).HasMaxLength(255);
        entity.Property(e => e.Skill).HasMaxLength(255);
        entity.Property(e => e.YearsOfExperience).HasColumnType("decimal(9, 2)");

        entity.HasOne(d => d.Candidate).WithMany(p => p.CandidateSkills)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateSkill_Candidate");
    }
}

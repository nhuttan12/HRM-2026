using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class RecruitmentProposalConfiguration : IEntityTypeConfiguration<RecruitmentProposal>
{
    public void Configure(EntityTypeBuilder<RecruitmentProposal> entity)
    {
        entity.ToTable("RecruitmentProposal");

        entity.HasIndex(e => e.Code, "UQ_RecruitmentProposal_Code").IsUnique();

        entity.Property(e => e.ApprovedBy).HasMaxLength(255);
        entity.Property(e => e.Code).HasMaxLength(255);
        entity.Property(e => e.ExperienceYears).HasColumnType("decimal(9, 2)");
        entity.Property(e => e.Name).HasMaxLength(255);
        entity.Property(e => e.Position).HasMaxLength(255);
        entity.Property(e => e.Status).HasMaxLength(255);
    }
}

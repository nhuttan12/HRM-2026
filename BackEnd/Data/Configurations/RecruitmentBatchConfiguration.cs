using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class RecruitmentBatchConfiguration : IEntityTypeConfiguration<RecruitmentBatch>
{
    public void Configure(EntityTypeBuilder<RecruitmentBatch> entity)
    {
        entity.ToTable("RecruitmentBatch");

        entity.HasIndex(e => e.ProposalId, "IX_RecruitmentBatch_ProposalId");

        entity.HasIndex(e => e.Code, "UQ_RecruitmentBatch_Code").IsUnique();

        entity.Property(e => e.ApprovedBy).HasMaxLength(255);
        entity.Property(e => e.Code).HasMaxLength(255);
        entity.Property(e => e.CreatedBy).HasMaxLength(255);
        entity.Property(e => e.Department).HasMaxLength(255);
        entity.Property(e => e.ExperienceYears).HasColumnType("decimal(9, 2)");
        entity.Property(e => e.HiringManager).HasMaxLength(255);
        entity.Property(e => e.HrOwner).HasMaxLength(255);
        entity.Property(e => e.Location).HasMaxLength(255);
        entity.Property(e => e.Name).HasMaxLength(255);
        entity.Property(e => e.OpenedBy).HasMaxLength(255);
        entity.Property(e => e.Position).HasMaxLength(255);
        entity.Property(e => e.Priority).HasMaxLength(255);
        entity.Property(e => e.SalaryRange).HasMaxLength(255);
        entity.Property(e => e.Status).HasMaxLength(255);
        entity.Property(e => e.UpdatedBy).HasMaxLength(255);

        entity.HasOne(d => d.Proposal).WithMany(p => p.RecruitmentBatches)
            .HasForeignKey(d => d.ProposalId)
            .HasConstraintName("FK_RecruitmentBatch_RecruitmentProposal");
    }
}

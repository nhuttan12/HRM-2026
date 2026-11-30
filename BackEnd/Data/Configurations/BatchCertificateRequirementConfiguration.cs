using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class BatchCertificateRequirementConfiguration : IEntityTypeConfiguration<BatchCertificateRequirement>
{
    public void Configure(EntityTypeBuilder<BatchCertificateRequirement> entity)
    {
        entity.ToTable("BatchCertificateRequirement");

        entity.HasIndex(e => e.BatchId, "IX_BatchCertificateRequirement_BatchId");

        entity.Property(e => e.CertificateName).HasMaxLength(255);
        entity.Property(e => e.CertificateType).HasMaxLength(255);
        entity.Property(e => e.IssuingOrganization).HasMaxLength(255);

        entity.HasOne(d => d.Batch).WithMany(p => p.BatchCertificateRequirements)
            .HasForeignKey(d => d.BatchId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_BatchCertificateRequirement_RecruitmentBatch");
    }
}

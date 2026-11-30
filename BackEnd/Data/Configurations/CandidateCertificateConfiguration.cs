using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateCertificateConfiguration : IEntityTypeConfiguration<CandidateCertificate>
{
    public void Configure(EntityTypeBuilder<CandidateCertificate> entity)
    {
        entity.ToTable("CandidateCertificate");

        entity.HasIndex(e => e.CandidateId, "IX_CandidateCertificate_CandidateId");

        entity.Property(e => e.CertificateName).HasMaxLength(255);
        entity.Property(e => e.CertificateType).HasMaxLength(255);
        entity.Property(e => e.IssuingOrganization).HasMaxLength(255);

        entity.HasOne(d => d.Candidate).WithMany(p => p.CandidateCertificates)
            .HasForeignKey(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateCertificate_Candidate");
    }
}

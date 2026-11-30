using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateSocialLinkConfiguration : IEntityTypeConfiguration<CandidateSocialLink>
{
    public void Configure(EntityTypeBuilder<CandidateSocialLink> entity)
    {
        entity.HasKey(e => e.CandidateId);

        entity.ToTable("CandidateSocialLink");

        entity.Property(e => e.CandidateId).ValueGeneratedNever();
        entity.Property(e => e.Facebook).HasMaxLength(2048);
        entity.Property(e => e.Github).HasMaxLength(2048);
        entity.Property(e => e.Linkedin).HasMaxLength(2048);
        entity.Property(e => e.Portfolio).HasMaxLength(2048);

        entity.HasOne(d => d.Candidate).WithOne(p => p.CandidateSocialLink)
            .HasForeignKey<CandidateSocialLink>(d => d.CandidateId)
            .OnDelete(DeleteBehavior.ClientSetNull)
            .HasConstraintName("FK_CandidateSocialLink_Candidate");
    }
}

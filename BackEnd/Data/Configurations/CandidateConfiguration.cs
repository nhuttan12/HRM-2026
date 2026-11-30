using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class CandidateConfiguration : IEntityTypeConfiguration<Candidate>
{
    public void Configure(EntityTypeBuilder<Candidate> entity)
    {
        entity.ToTable("Candidate");

        entity.HasIndex(e => e.CandidateCode, "UQ_Candidate_CandidateCode").IsUnique();

        entity.Property(e => e.CandidateCode).HasMaxLength(255);
        entity.Property(e => e.CurrentCompany).HasMaxLength(255);
        entity.Property(e => e.CvUrl).HasMaxLength(2048);
        entity.Property(e => e.EducationLevel).HasMaxLength(255);
        entity.Property(e => e.Email).HasMaxLength(255);
        entity.Property(e => e.ExpectedSalary).HasColumnType("decimal(18, 2)");
        entity.Property(e => e.ExperienceYears).HasColumnType("decimal(9, 2)");
        entity.Property(e => e.FullName).HasMaxLength(255);
        entity.Property(e => e.Gender).HasMaxLength(255);
        entity.Property(e => e.NoticePeriod).HasMaxLength(255);
        entity.Property(e => e.Phone).HasMaxLength(255);
        entity.Property(e => e.Position).HasMaxLength(255);
    }
}

using BackEnd.Data.Entities;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace BackEnd.Data.Configurations;

public class TrackingStageConfiguration : IEntityTypeConfiguration<TrackingStage>
{
    public void Configure(EntityTypeBuilder<TrackingStage> entity)
    {
        entity.HasKey(e => e.Code);

        entity.ToTable("TrackingStage");

        entity.Property(e => e.Code).HasMaxLength(255);
        entity.Property(e => e.Label).HasMaxLength(255);
    }
}

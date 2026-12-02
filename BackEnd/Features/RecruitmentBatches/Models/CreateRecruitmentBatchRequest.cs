using System.ComponentModel.DataAnnotations;

namespace BackEnd.Features.RecruitmentBatches;

public sealed class CreateRecruitmentBatchRequest : IValidatableObject
{
    [Required, StringLength(255, MinimumLength = 1)] public string Code { get; init; } = "";
    [Required, StringLength(255, MinimumLength = 1)] public string Name { get; init; } = "";
    [Required, StringLength(255, MinimumLength = 1)] public string Position { get; init; } = "";
    [Range(1, int.MaxValue)] public int Quantity { get; init; }
    [Required] public DateOnly? StartDate { get; init; }
    [Required] public DateOnly? EndDate { get; init; }
    [Range(typeof(decimal), "0", "9999999.99")] public decimal? ExperienceYears { get; init; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (StartDate > EndDate)
            yield return new ValidationResult("End date must not precede start date.", [nameof(EndDate)]);
        if (ExperienceYears is decimal years && decimal.Round(years, 2) != years)
            yield return new ValidationResult("Experience must have at most two decimal places.", [nameof(ExperienceYears)]);
    }
}

public sealed record CreatedRecruitmentBatch(long Id, string Code, string Name, string Position,
    int Quantity, DateOnly StartDate, DateOnly EndDate, string Status, decimal? ExperienceYears);

public sealed record RecruitmentItem(long Id, string Code, string Name, string Position,
    int Quantity, DateOnly StartDate, DateOnly EndDate, string Status, decimal? ExperienceYears);

public sealed class OpenFromProposalRequest
{
    [Range(1, long.MaxValue)] public long ProposalId { get; init; }
    [Required, StringLength(255)] public string Code { get; init; } = "";
}

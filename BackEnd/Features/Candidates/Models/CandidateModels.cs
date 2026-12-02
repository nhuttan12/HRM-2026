using System.ComponentModel.DataAnnotations;

namespace BackEnd.Features.Candidates;

/// <summary>Basic information required to create a candidate profile.</summary>
public sealed class CreateCandidateRequest
{
    /// <example>UV001</example>
    [Required, StringLength(255)] public string CandidateCode { get; init; } = "";
    /// <example>Nguyen Van An</example>
    [Required, StringLength(255)] public string FullName { get; init; } = "";
    /// <example>an@example.com</example>
    [Required, EmailAddress, StringLength(255)] public string Email { get; init; } = "";
    /// <example>0901234567</example>
    [Required, StringLength(255)] public string Phone { get; init; } = "";
    /// <example>Frontend Developer</example>
    [Required, StringLength(255)] public string Position { get; init; } = "";
    /// <example>2026-12-01</example>
    [Required] public DateOnly? ApplicationDate { get; init; }
    /// <example>University</example>
    [Required, StringLength(255)] public string EducationLevel { get; init; } = "";
}

public sealed record CandidateSummary(long Id, string CandidateCode, string FullName, string Email, string Phone, string Position);
/// <summary>Basic profile fields to replace; related sections remain unchanged.</summary>
public sealed class UpdateCandidateRequest
{
    [Required, StringLength(255)] public string FullName { get; init; } = "";
    [Required, EmailAddress, StringLength(255)] public string Email { get; init; } = "";
    [Required, StringLength(255)] public string Phone { get; init; } = "";
    [Required, StringLength(255)] public string Position { get; init; } = "";
    [Required] public DateOnly? ApplicationDate { get; init; }
    [Required, StringLength(255)] public string EducationLevel { get; init; } = "";
}
public sealed record CreatedCandidate(long Id, string CandidateCode);
public sealed record CandidateSkill(string Skill, decimal YearsOfExperience, string CompanyName);
public sealed record CandidateWorkHistory(string JobTitle, string CompanyName, DateOnly StartDate, DateOnly? EndDate, string? Description);
public sealed record CandidateDegree(string SchoolName, string GraduationType, int? StudyYear, int? GraduationYear, string? Major);
public sealed record CandidateCertificate(string CertificateName, string CertificateType, DateOnly IssueDate, DateOnly? ExpiryDate, string? IssuingOrganization);
public sealed record CandidateRelative(string FullName, string Relationship, int? BirthYear, string? CurrentOccupation);
public sealed record CandidateSocialLinks(string? Facebook, string? Linkedin, string? Github, string? Portfolio);
public sealed record CandidateDetail(string CandidateCode, string FullName, string Email, string Phone, string Position,
    DateOnly ApplicationDate, DateOnly? DateOfBirth, string? Gender, string? Address, string EducationLevel,
    decimal? ExperienceYears, string? CurrentCompany, decimal? ExpectedSalary, string? NoticePeriod, string? CvUrl,
    string? Note, List<CandidateSkill> Skills, List<CandidateWorkHistory> WorkHistories,
    List<CandidateDegree> Degrees, List<CandidateCertificate> Certificates, List<CandidateRelative> Relatives,
    CandidateSocialLinks? SocialLinks);

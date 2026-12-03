namespace EgitimUssu.Shared.Contracts;

public sealed record ParentPaymentLine(
    Guid Id,
    string Description,
    string Currency,
    decimal ExpectedAmount,
    decimal CollectedAmount,
    DateTime DueDateUtc,
    string Status,
    // Kayıttaki en son veli beyanı (Declared/Confirmed/Rejected) ve zamanı; beyan yoksa null.
    // Kayıt başına tek bekleyen beyan olduğundan hangi velinin verdiğine bakılmaz (Ödemeler ÖM5).
    string? DeclarationStatus = null,
    DateTime? DeclaredOnUtc = null);

// Payments uygular; veli paneli öğrencinin ödeme kalemlerini (satır düzeyi) canlı okur (Veli V-F).
public interface IStudentPaymentDigestDirectory
{
    Task<IReadOnlyCollection<ParentPaymentLine>> GetLinesAsync(Guid studentId, int take, CancellationToken cancellationToken);
}

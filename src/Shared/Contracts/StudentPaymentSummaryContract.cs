namespace EgitimUssu.Shared.Contracts;

public sealed record StudentPaymentCurrencySummary(string Currency, decimal ExpectedTotal, decimal CollectedTotal, decimal OutstandingTotal);

public interface IStudentPaymentSummaryDirectory
{
    Task<IReadOnlyCollection<StudentPaymentCurrencySummary>> GetByCurrencyAsync(Guid studentId, CancellationToken cancellationToken);
}

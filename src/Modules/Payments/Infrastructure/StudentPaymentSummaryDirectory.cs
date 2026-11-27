using EgitimUssu.Modules.Payments.Domain;
using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Payments.Infrastructure;

internal sealed class StudentPaymentSummaryDirectory(PaymentsDbContext db) : IStudentPaymentSummaryDirectory
{
    public async Task<IReadOnlyCollection<StudentPaymentCurrencySummary>> GetByCurrencyAsync(Guid studentId, CancellationToken cancellationToken)
        => await db.PaymentRecords.AsNoTracking()
            .Where(p => p.StudentId == studentId && p.Status != PaymentStatus.Cancelled)
            .GroupBy(p => p.Currency)
            .OrderBy(g => g.Key)
            .Select(g => new StudentPaymentCurrencySummary(g.Key, g.Sum(p => p.ExpectedAmount), g.Sum(p => p.CollectedAmount),
                g.Sum(p => p.ExpectedAmount > p.CollectedAmount ? p.ExpectedAmount - p.CollectedAmount : 0m)))
            .ToArrayAsync(cancellationToken);
}

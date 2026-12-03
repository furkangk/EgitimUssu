using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Payments.Infrastructure;

/// <summary>Veli paneli için öğrencinin ödeme kalemlerini (en yeni vade önce) canlı döner (Veli V-F).</summary>
internal sealed class StudentPaymentDigestDirectory : IStudentPaymentDigestDirectory
{
    private readonly PaymentsDbContext _dbContext;

    public StudentPaymentDigestDirectory(PaymentsDbContext dbContext) => _dbContext = dbContext;

    public async Task<IReadOnlyCollection<ParentPaymentLine>> GetLinesAsync(Guid studentId, int take, CancellationToken cancellationToken)
    {
        // En son beyan kayıt başına alt sorguyla okunur; enum adı bellekte üretilir (SQL çevirisine bırakılmaz).
        var rows = await _dbContext.PaymentRecords
            .Where(p => p.StudentId == studentId)
            .OrderByDescending(p => p.DueDateUtc)
            .Take(take)
            .Select(p => new
            {
                p.Id,
                p.Description,
                p.Currency,
                p.ExpectedAmount,
                p.CollectedAmount,
                p.DueDateUtc,
                p.Status,
                Declaration = _dbContext.ParentPaymentDeclarations
                    .Where(d => d.PaymentRecordId == p.Id)
                    .OrderByDescending(d => d.CreatedOnUtc).ThenByDescending(d => d.Id)
                    .Select(d => new { d.Status, d.CreatedOnUtc })
                    .FirstOrDefault()
            })
            .ToArrayAsync(cancellationToken);

        return rows
            .Select(r => new ParentPaymentLine(
                r.Id,
                r.Description,
                r.Currency,
                r.ExpectedAmount,
                r.CollectedAmount,
                r.DueDateUtc,
                r.Status.ToString(),
                r.Declaration?.Status.ToString(),
                r.Declaration?.CreatedOnUtc))
            .ToArray();
    }
}

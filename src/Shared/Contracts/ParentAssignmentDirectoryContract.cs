namespace EgitimUssu.Shared.Contracts;

// Veli Ödevler VÖ1 (2026-12-03): Assignments uygular; Parents (çocuk paneli) tüketir. Veli ödevleri tek tek, salt
// okunur görür. Teslim dosyası / öğretmen eki bu sözleşmede YOKTUR (depolama bağlantısı ayrı yetki işi).

/// <summary>
/// Veliye görünür bir ödev satırı. <paramref name="Status"/> Assignments durum adıdır: <c>Pending</c>,
/// <c>InProgress</c>, <c>Completed</c>, <c>Approved</c>, <c>ReturnedForRevision</c> (<c>Cancelled</c> hiç gelmez).
/// </summary>
/// <param name="Id">Ödev kimliği.</param>
/// <param name="TeacherUserId">Ödevi veren öğretmenin kullanıcı kimliği.</param>
/// <param name="Title">Başlık.</param>
/// <param name="Description">Açıklama (yoksa <c>null</c>).</param>
/// <param name="CreatedOnUtc">Verildiği an.</param>
/// <param name="DueDateUtc">Son gün (yoksa <c>null</c>).</param>
/// <param name="Status">Durum adı.</param>
/// <param name="SubmittedOnUtc">Son teslim anı (yoksa <c>null</c>).</param>
/// <param name="IsLate">Son teslim son günden sonra mı.</param>
/// <param name="Score">Puan (0–100; puanlanmadıysa <c>null</c>).</param>
/// <param name="GradedOnUtc">Puanlandığı an.</param>
/// <param name="TeacherFeedback">Öğretmenin notu (onay ya da düzeltme notu).</param>
public sealed record ParentVisibleAssignment(
    Guid Id,
    Guid TeacherUserId,
    string Title,
    string? Description,
    DateTime CreatedOnUtc,
    DateTime? DueDateUtc,
    string Status,
    DateTime? SubmittedOnUtc,
    bool IsLate,
    int? Score,
    DateTime? GradedOnUtc,
    string? TeacherFeedback);

public interface IParentAssignmentDirectory
{
    /// <summary>
    /// Öğrencinin veliye görünür ödevleri. <b>Öğrenci profil kimliği</b> beklenir (Assignments öğrenciyi ders
    /// oturumundaki profil kimliğiyle tutar; profil birleşmesi de bu kimliği taşır). İptal edilenler hiç dönmez; açık, öğretmende ve düzeltme istenenlerin hepsi döner;
    /// onaylananlar yalnız son 30 gün. Satır sayısı <paramref name="take"/> ile sınırlıdır: önce açık/öğretmende/düzeltme
    /// (son güne göre artan, tarihsiz sonda), kalan kontenjana en yeni onaylananlar.
    /// </summary>
    /// <param name="studentId">Öğrenci profil kimliği (kullanıcı kimliği değil).</param>
    /// <param name="nowUtc">Şimdiki an (30 gün penceresi buna göre).</param>
    /// <param name="take">En çok satır.</param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    /// <returns>Önce açıklar, sonra onaylananlar (en yeni önce).</returns>
    Task<IReadOnlyCollection<ParentVisibleAssignment>> GetForParentAsync(
        Guid studentId, DateTime nowUtc, int take, CancellationToken cancellationToken);
}

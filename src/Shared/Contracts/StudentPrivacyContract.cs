namespace EgitimUssu.Shared.Contracts;

// Modüller-arası salt-okunur gizlilik sözleşmesi. Settings uygular; Parents, Reporting, ProgressTracking
// öğrencinin verisini paylaşıp paylaşmadığını okumak için tüketir. Paylaşım veri türüne göre ayrıdır:
// çalışma verisi (süre, seri, ders dağılımı) ve deneme verisi (deneme/test neti, konu hâkimiyeti); her tür
// kişi başına (veli / öğretmen) açılıp kapanır. Ayar kaydı yoksa hepsi KAPALI.
public sealed record StudentPrivacy(
    bool ShareStudyDataWithParent,
    bool ShareStudyDataWithTeacher,
    bool ShareTestsWithParent = false,
    bool ShareTestsWithTeacher = false);

public interface IStudentPrivacyDirectory
{
    // userId: öğrencinin login kullanıcı kimliği. Ayar kaydı veya geçerli amaç rızası yoksa paylaşım KAPALI.
    Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken cancellationToken);
}

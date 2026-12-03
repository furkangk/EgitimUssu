using System.Reflection;
using EgitimUssu.Modules.Study.Application;
using EgitimUssu.Modules.Study.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

/// <summary>
/// Çalışma verisinin sahipliği (2026-12-03, karar 1A). Öğrenci Çalışma'yı hiç kullanmamışken (bağ yok)
/// eskiden <b>ilk gelen</b> girişli kullanıcı sahip olarak kaydediliyordu: bağlı öğretmen ya da veli öğrencinin
/// yerine geçip sahte kayıt girebilir, gerçek öğrenci kendi ekranlarından 403 alırdı. Artık ilk erişimde
/// öğrenci profilinin hesabı şarttır; Admin dahil hiç kimse hesabı olmayan profile sahip olamaz.
/// </summary>
public sealed class StudyOwnershipGuardTests
{
    private static readonly Guid Student = Guid.Parse("11111111-0000-0000-0000-000000000001");
    private static readonly Guid Owner = Guid.Parse("22222222-0000-0000-0000-000000000002");
    private static readonly Guid Stranger = Guid.Parse("33333333-0000-0000-0000-000000000003");
    private static readonly Guid AdminUser = Guid.Parse("44444444-0000-0000-0000-000000000004");
    private static readonly DateTime Now = new(2026, 12, 3, 9, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task First_Access_By_Profile_Owner_Is_Allowed()
    {
        var result = await Guard(Owner, owner: Owner).AuthorizeAsync(Student, default);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task First_Access_By_Someone_Else_Is_Forbidden()
    {
        var result = await Guard(Stranger, owner: Owner).AuthorizeAsync(Student, default);

        Assert.True(result.IsFailure);
        Assert.Equal("shared.forbidden", result.Error.Code);
    }

    [Fact]
    public async Task Profile_Without_Account_Cannot_Be_Claimed_Even_By_Admin()
    {
        Assert.True((await Guard(Stranger, owner: null).AuthorizeAsync(Student, default)).IsFailure);
        Assert.True((await Guard(AdminUser, owner: null, admin: true).AuthorizeAsync(Student, default)).IsFailure);
    }

    [Fact]
    public async Task Existing_Link_Still_Decides()
    {
        var links = new LinkStore();
        links.Add(new StudyStudent(Student, Owner, Now));

        Assert.True((await Guard(Owner, owner: Owner, links).AuthorizeAsync(Student, default)).IsSuccess);
        Assert.True((await Guard(Stranger, owner: Owner, links).AuthorizeAsync(Student, default)).IsFailure);
        Assert.True((await Guard(AdminUser, owner: Owner, links, admin: true).AuthorizeAsync(Student, default)).IsSuccess);
    }

    [Fact]
    public async Task First_Write_Links_The_Profile_Owner_Not_The_Caller()
    {
        // Admin (kapıyı geçer) ilk kaydı yazsa bile sahip öğrencinin hesabı olmalı; yoksa öğrenci kilitlenir.
        // Çözücü oturum kullanıcısını artık hiç almaz: sahibi yalnız profil belirler.
        var links = new LinkStore();
        var resolver = new StudyLinkResolver(links.Repository, new OwnerDirectory(Owner), new FixedClock());

        var link = await resolver.EnsureAsync(Student, default);

        Assert.Equal(Owner, link.UserId);
        Assert.Equal(Owner, links.Get(Student)!.UserId);
    }

    private static StudyOwnershipGuard Guard(Guid caller, Guid? owner, LinkStore? links = null, bool admin = false) =>
        new(User(caller, admin), (links ?? new LinkStore()).Repository, new OwnerDirectory(owner));

    private static ICurrentUser User(Guid id, bool admin = false) =>
        new FakeUser(id.ToString(), admin ? ["Admin"] : ["Student"]);

    private sealed record FakeUser(string? UserId, IReadOnlyCollection<string> Roles) : ICurrentUser
    {
        public string? Email => null;
        public bool IsAuthenticated => true;
    }

    private sealed class FixedClock : IClock
    {
        public DateTime UtcNow => Now;
    }

    private sealed class OwnerDirectory(Guid? owner) : IStudentDirectory
    {
        public Task<IReadOnlyCollection<Guid>> GetStudentIdsForUserAsync(Guid userId, CancellationToken ct) =>
            Task.FromResult<IReadOnlyCollection<Guid>>([]);
        public Task<Guid?> GetOwnerUserIdAsync(Guid studentId, CancellationToken ct) => Task.FromResult(owner);
        public Task<AgreedLessonRate?> GetAgreedLessonRateAsync(Guid teacher, Guid studentId, CancellationToken ct) =>
            Task.FromResult<AgreedLessonRate?>(null);
        public Task<bool> IsLinkedTeacherOfStudentAsync(Guid teacher, Guid studentId, CancellationToken ct) =>
            Task.FromResult(false);
        public Task<string?> GetDisplayNameAsync(Guid studentId, CancellationToken ct) => Task.FromResult<string?>(null);
    }

    /// <summary>Yalnız bağ okuma/yazma; <see cref="IStudyRepository"/>'nin geri kalanı çağrılırsa test düşer.</summary>
    private sealed class LinkStore
    {
        private readonly Dictionary<Guid, StudyStudent> _links = [];

        public LinkStore() => Repository = LinkRepositoryProxy.Create(_links);

        public IStudyRepository Repository { get; }

        public void Add(StudyStudent link) => _links[link.Id] = link;

        public StudyStudent? Get(Guid studentId) => _links.GetValueOrDefault(studentId);
    }

    public class LinkRepositoryProxy : DispatchProxy
    {
        private Dictionary<Guid, StudyStudent> _links = [];

        public static IStudyRepository Create(Dictionary<Guid, StudyStudent> links)
        {
            var proxy = Create<IStudyRepository, LinkRepositoryProxy>();
            ((LinkRepositoryProxy)(object)proxy)._links = links;
            return proxy;
        }

        protected override object? Invoke(MethodInfo? targetMethod, object?[]? args)
        {
            switch (targetMethod?.Name)
            {
                case nameof(IStudyRepository.GetLinkAsync):
                    return Task.FromResult(_links.GetValueOrDefault((Guid)args![0]!));
                case nameof(IStudyRepository.AddLinkAsync):
                    var link = (StudyStudent)args![0]!;
                    _links[link.Id] = link;
                    return Task.CompletedTask;
                default:
                    throw new NotSupportedException(targetMethod?.Name);
            }
        }
    }
}

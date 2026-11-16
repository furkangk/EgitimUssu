using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Scheduling.Application;

public sealed class CreateLessonScheduleCommandValidator : ICommandValidator<CreateLessonScheduleCommand>
{
    private static readonly Error InvalidRequest = new("scheduling.invalid_request", "Ders planı bilgileri eksik veya hatalı.");

    public Task<Result> Validate(CreateLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var isValid = command.TeacherUserId != Guid.Empty
            && command.StudentId != Guid.Empty
            && !string.IsNullOrWhiteSpace(command.Subject)
            && !string.IsNullOrWhiteSpace(command.TimeZone)
            && command.ReminderOffsetMinutes >= 0;

        return Task.FromResult(isValid ? Result.Success() : Result.Failure(InvalidRequest));
    }
}

public sealed class UpdateLessonScheduleCommandValidator : ICommandValidator<UpdateLessonScheduleCommand>
{
    private static readonly Error InvalidRequest = new("scheduling.invalid_request", "Ders planı bilgileri eksik veya hatalı.");

    public Task<Result> Validate(UpdateLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var isValid = command.LessonId != Guid.Empty
            && !string.IsNullOrWhiteSpace(command.Subject)
            && !string.IsNullOrWhiteSpace(command.TimeZone)
            && command.ReminderOffsetMinutes >= 0;

        return Task.FromResult(isValid ? Result.Success() : Result.Failure(InvalidRequest));
    }
}

public sealed class LessonScheduleCommandAuthorizer :
    ICommandAuthorizer<CreateLessonScheduleCommand>,
    ICommandAuthorizer<UpdateLessonScheduleCommand>,
    ICommandAuthorizer<CancelLessonScheduleCommand>,
    ICommandAuthorizer<RescheduleLessonScheduleCommand>,
    ICommandAuthorizer<DeleteLessonScheduleCommand>,
    IQueryAuthorizer<GetLessonScheduleByIdQuery>,
    IQueryAuthorizer<ListLessonSchedulesForTeacherQuery>
{
    private static readonly Error Forbidden = new("shared.forbidden", "Bu işlemi yapma yetkiniz yok.");
    private static readonly Error NotLinked = new("shared.forbidden", "Bu öğrenciyle aktif bir özel ders bağınız yok.");
    private static readonly Error NotFound = new("scheduling.lesson_not_found", "Ders planı bulunamadı.");
    private readonly ICurrentUser _currentUser;
    private readonly ILessonScheduleRepository _repository;
    private readonly ITeacherStudentAccess _access;
    private readonly IStudentDirectory _studentDirectory;

    public LessonScheduleCommandAuthorizer(
        ICurrentUser currentUser,
        ILessonScheduleRepository repository,
        ITeacherStudentAccess access,
        IStudentDirectory studentDirectory)
    {
        _currentUser = currentUser;
        _repository = repository;
        _access = access;
        _studentDirectory = studentDirectory;
    }

    // P15 T2 / N-08: öğrencinin takvimine yazan uçlar (oluştur/güncelle/ertele) yaşayan özel ders bağı ister.
    // İptal/silme/tamamlama ve okumalar bilerek yalnız sahipliğe bakar: bağı biten öğretmen eski kaydını temizleyebilir.
    public Task<Result> Authorize(CreateLessonScheduleCommand command, CancellationToken cancellationToken)
        => AuthorizeStudentWrite(command.TeacherUserId, command.StudentId, cancellationToken);

    public async Task<Result> Authorize(UpdateLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var lesson = await _repository.GetByIdAsync(command.LessonId, cancellationToken);
        return lesson is null
            ? Result.Failure(NotFound)
            : await AuthorizeStudentWrite(lesson.TeacherUserId, lesson.StudentId, cancellationToken);
    }

    public async Task<Result> Authorize(CancelLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var lesson = await _repository.GetByIdAsync(command.LessonId, cancellationToken);
        return lesson is null
            ? Result.Failure(NotFound)
            : (CanManageTeacher(lesson.TeacherUserId) ? Result.Success() : Result.Failure(Forbidden));
    }

    public async Task<Result> Authorize(RescheduleLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var lesson = await _repository.GetByIdAsync(command.LessonId, cancellationToken);
        return lesson is null
            ? Result.Failure(NotFound)
            : await AuthorizeStudentWrite(lesson.TeacherUserId, lesson.StudentId, cancellationToken);
    }

    public async Task<Result> Authorize(DeleteLessonScheduleCommand command, CancellationToken cancellationToken)
    {
        var lesson = await _repository.GetByIdAsync(command.LessonId, cancellationToken);
        return lesson is null
            ? Result.Failure(NotFound)
            : (CanManageTeacher(lesson.TeacherUserId) ? Result.Success() : Result.Failure(Forbidden));
    }

    public async Task<Result> Authorize(GetLessonScheduleByIdQuery query, CancellationToken cancellationToken)
    {
        var lesson = await _repository.GetByIdAsync(query.LessonId, cancellationToken);
        if (lesson is null)
            return Result.Failure(NotFound);

        if (CanManageTeacher(lesson.TeacherUserId))
            return Result.Success();

        // Detail uses the same profile ownership as the student's lesson list.
        // This read permission does not grant any teacher mutation permissions.
        if (_currentUser.IsAuthenticated && _currentUser.Roles.Contains("Student") &&
            Guid.TryParse(_currentUser.UserId, out var userId) &&
            await _studentDirectory.GetOwnerUserIdAsync(lesson.StudentId, cancellationToken) == userId)
            return Result.Success();

        return Result.Failure(Forbidden);
    }

    public Task<Result> Authorize(ListLessonSchedulesForTeacherQuery query, CancellationToken cancellationToken)
    {
        return Task.FromResult(CanManageTeacher(query.TeacherUserId) ? Result.Success() : Result.Failure(Forbidden));
    }

    /// <summary>Sahiplik + (Admin değilse) öğretmenin öğrenciyle yaşayan özel ders bağı.</summary>
    private async Task<Result> AuthorizeStudentWrite(Guid? teacherUserId, Guid studentId, CancellationToken cancellationToken)
    {
        if (!CanManageTeacher(teacherUserId))
        {
            return Result.Failure(Forbidden);
        }

        if (_currentUser.Roles.Contains("Admin"))
        {
            return Result.Success();
        }

        // CanManageTeacher Admin olmayanda öğretmen kimliğini zorunlu kılar; burada değer kesin vardır.
        // Class kapsamı (P22) özel ders yazma yetkisi vermez (K-18) — bu yüzden "== Private".
        var scope = await _access.GetScopeAsync(teacherUserId!.Value, studentId, cancellationToken);
        return scope == TeacherAccessScope.Private ? Result.Success() : Result.Failure(NotLinked);
    }

    private bool CanManageTeacher(Guid? teacherUserId)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return false;
        }

        var isAdmin = _currentUser.Roles.Contains("Admin");
        if (isAdmin)
        {
            return true;
        }

        // Öğretmensiz (self) ders bu yetkilendiriciye düşmez; öğretmen kimliği yoksa öğretmen rolü yönetemez.
        if (teacherUserId is not { } ownerTeacherId)
        {
            return false;
        }

        var isTeacher = _currentUser.Roles.Contains("Teacher");
        return isTeacher && Guid.TryParse(_currentUser.UserId, out var currentUserId) && currentUserId == ownerTeacherId;
    }
}

/// <summary>
/// Öğrenci-kapsamlı ders listesini koruyan yetkilendirici. Admin her zaman;
/// aksi halde StudentId oturum açan kullanıcıya ait olmalı. Sahiplik, Students'ın
/// yayınladığı <see cref="IStudentDirectory"/> sözleşmesinden okunur (modül izolasyonu,
/// IDOR koruması) — Scheduling, Students'a doğrudan referans vermez.
/// </summary>
public sealed class StudentLessonQueryAuthorizer : IQueryAuthorizer<ListLessonSchedulesForStudentQuery>
{
    private static readonly Error Forbidden = new("shared.forbidden", "Bu derslere erişim yetkiniz yok.");
    private readonly ICurrentUser _currentUser;
    private readonly IStudentDirectory _studentDirectory;

    public StudentLessonQueryAuthorizer(ICurrentUser currentUser, IStudentDirectory studentDirectory)
    {
        _currentUser = currentUser;
        _studentDirectory = studentDirectory;
    }

    public async Task<Result> Authorize(ListLessonSchedulesForStudentQuery query, CancellationToken cancellationToken)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return Result.Failure(Forbidden);
        }

        if (_currentUser.Roles.Contains("Admin"))
        {
            return Result.Success();
        }

        if (!Guid.TryParse(_currentUser.UserId, out var userId))
        {
            return Result.Failure(Forbidden);
        }

        var ownerUserId = await _studentDirectory.GetOwnerUserIdAsync(query.StudentId, cancellationToken);
        return ownerUserId == userId ? Result.Success() : Result.Failure(Forbidden);
    }
}

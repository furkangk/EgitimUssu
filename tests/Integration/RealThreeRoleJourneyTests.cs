using EgitimUssu.Modules.ProgressTracking.Infrastructure;
using EgitimUssu.Modules.Teachers.Infrastructure;
using Microsoft.EntityFrameworkCore;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Shared.Infrastructure.Messaging;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;
[Collection("containers")]
public sealed class RealThreeRoleJourneyTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Invitation_Claim_Parent_Code_Lesson_And_Declaration_Form_One_Http_Journey()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        using var teacher=Client(app,1); using var student=Client(app,2); using var parent=Client(app,3);
        var tid=await Register(teacher,2,"Ogretmen");var sid=await Register(student,3,"Ogrenci");var pid=await Register(parent,4,"Veli");
        await Json(await teacher.PostAsJsonAsync("/api/teachers/profiles",new {userId=tid,fullName="Yolculuk Ogretmeni",subject="Matematik",city="İstanbul",district="Kadıköy",lessonFormat=2,experienceYears=1,educationLevel="Lisans",hourlyRateAmount=1500.25m,currency="EUR",availabilitySlots=Array.Empty<object>(),subjects=Array.Empty<string>(),certificates=Array.Empty<object>()}));
        var child=await Child(teacher,tid);
        try
        {
        var invitation=await Json(await teacher.PostAsJsonAsync($"/api/students/teachers/{tid}/students/{child}/invite",new {targetUserId=sid}));
        Assert.Equal(HttpStatusCode.NoContent,(await student.PostAsJsonAsync("/api/students/links/claim",new {inviteCode=invitation.GetProperty("inviteCode").GetString()})).StatusCode);
        Assert.Equal(child,(await Json(await student.GetAsync($"/api/students/profiles/by-user/{sid}"))).GetProperty("id").GetGuid());
        var code=await Json(await student.PostAsync($"/api/students/profiles/{child}/self-parent-invite",null));
        var link=await Json(await parent.PostAsJsonAsync("/api/parents/children/claim-invite",new {inviteCode=code.GetProperty("inviteCode").GetString()}));
        Assert.Equal("Approved",link.GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.NoContent,(await teacher.PutAsJsonAsync($"/api/students/teachers/{tid}/students/{child}/rate",new {agreedRateAmount=1500.25m,currency="EUR"})).StatusCode);
        await Drain(app);
        var start=DateTime.UtcNow.AddHours(-2);start=start.AddTicks(-(start.Ticks%TimeSpan.TicksPerSecond));
        var lesson=await Json(await teacher.PostAsJsonAsync("/api/scheduling/lessons",new {teacherUserId=tid,studentId=child,subject="Matematik",lessonFormat=2,startAtUtc=start,endAtUtc=start.AddHours(1),timeZone="Europe/Istanbul",recurrenceRule="FREQ=WEEKLY;COUNT=2",reminderOffsetMinutes=15}));
        var lessonId=lesson.GetProperty("id").GetGuid();
        var session=await Json(await teacher.PostAsJsonAsync("/api/lesson-sessions/from-schedule",new {lessonScheduleId=lessonId,occurrenceStartAtUtc=start}));
        var sessionId=session.GetProperty("id").GetGuid();
        await Json(await teacher.PostAsJsonAsync($"/api/lesson-sessions/{sessionId}/complete",new {actualStartAtUtc=start,actualEndAtUtc=start.AddHours(1),attendanceStatus=2,topicTitle="Kesirler",teacherNotes="P21 yolculuk",isChargeable=true}));
        await Drain(app);
        var payments=await Json(await teacher.GetAsync($"/api/payments/teachers/{tid}/records?outstandingOnly=false"));
        var payment=Assert.Single(payments.EnumerateArray());var paymentId=payment.GetProperty("id").GetGuid();
        Assert.Equal(1500.25m,payment.GetProperty("expectedAmount").GetDecimal());Assert.Equal("EUR",payment.GetProperty("currency").GetString());
        var declaration=await Json(await parent.PostAsJsonAsync($"/api/payments/records/{paymentId}/declare-paid",new {declaredAmount=1500.25m,note="Banka havalesi"}));
        var declarationId=declaration.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.OK,(await teacher.PostAsync($"/api/payments/payment-declarations/{declarationId}/confirm",null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict,(await teacher.PostAsync($"/api/payments/payment-declarations/{declarationId}/confirm",null)).StatusCode);
        var paid=await Json(await teacher.GetAsync($"/api/payments/records/{paymentId}"));
        Assert.Equal(1500.25m,paid.GetProperty("collectedAmount").GetDecimal());Assert.Single(paid.GetProperty("transactions").EnumerateArray());
        // Veli Ödevler VÖ1: öğretmenin verdiği ödev veli panelinde öğretmen adı ve dersiyle tek tek görünür.
        var followUp=await teacher.PostAsJsonAsync($"/api/assignments/lesson-sessions/{sessionId}/follow-up",new {summary="Kesirler tekrarı",assignments=new[]{new {title="VÖ1 kesir alıştırması",description="10 soru",dueDateUtc=DateTime.UtcNow.AddDays(2)}}});
        Assert.True(followUp.IsSuccessStatusCode,await followUp.Content.ReadAsStringAsync());
        var dashboard=await Json(await parent.GetAsync($"/api/parents/{pid}/children/{child}/dashboard"));Assert.Equal(child,dashboard.GetProperty("studentId").GetGuid());
        var assignmentItem=Assert.Single(dashboard.GetProperty("assignmentItems").EnumerateArray());
        Assert.Equal("VÖ1 kesir alıştırması",assignmentItem.GetProperty("title").GetString());Assert.Equal("Pending",assignmentItem.GetProperty("status").GetString());
        Assert.Equal("Yolculuk Ogretmeni",assignmentItem.GetProperty("teacherName").GetString());Assert.Equal("Matematik",assignmentItem.GetProperty("subject").GetString());
        foreach(var client in new[]{teacher,student,parent}) {var me=await Json(await client.GetAsync("/api/identity/me"));Assert.NotEqual(default,me.GetProperty("createdOnUtc").GetDateTime());}
        }
        finally
        {
            await Drain(app);
            await using var cleanup = app.Services.CreateAsyncScope();
            await cleanup.ServiceProvider.GetRequiredService<ProgressTrackingDbContext>().TopicMasteries.Where(x => x.StudentId == child).ExecuteDeleteAsync();
            await cleanup.ServiceProvider.GetRequiredService<TeachersDbContext>().TeacherProfiles.Where(x => x.UserId == tid).ExecuteDeleteAsync();
        }
    }
    [SkippableFact]
    public async Task Teacher_Link_Is_Pending_Student_Decides_And_Revocation_Closes_New_Messages()
    {
        Skip.IfNot(fixture.Available,"Docker gerekli.");using var infra=RealInfrastructure.Use(fixture);await using var app=new WebApplicationFactory<Program>();
        using var teacher=Client(app,11);using var student=Client(app,12);using var parent=Client(app,13);
        var tid=await Register(teacher,2,"Ogretmen");var sid=await Register(student,3,"Ogrenci");var pid=await Register(parent,4,"Veli");
        var child=await Child(teacher,tid);
        var invitation=await Json(await teacher.PostAsJsonAsync($"/api/students/teachers/{tid}/students/{child}/invite",new {targetUserId=sid}));
        Assert.Equal(HttpStatusCode.NoContent,(await student.PostAsJsonAsync("/api/students/links/claim",new {inviteCode=invitation.GetProperty("inviteCode").GetString()})).StatusCode);
        await Json(await parent.PostAsJsonAsync("/api/parents/profiles",new {userId=pid,fullName="Yolculuk Velisi"}));await Drain(app);
        (await teacher.PostAsJsonAsync($"/api/students/profiles/{child}/link-parent",new {parentUserId=pid})).EnsureSuccessStatusCode();
        var links=await Json(await student.GetAsync($"/api/parents/students/{child}/links"));var link=Assert.Single(links.EnumerateArray());var id=link.GetProperty("id").GetGuid();Assert.Equal("Pending",link.GetProperty("status").GetString());
        var dashboard=$"/api/parents/{pid}/children/{child}/dashboard";
        Assert.Equal(HttpStatusCode.Forbidden,(await parent.GetAsync(dashboard)).StatusCode);
        await Json(await student.PostAsync($"/api/parents/children/{id}/approve",null));
        Assert.Equal(HttpStatusCode.OK,(await parent.GetAsync(dashboard)).StatusCode);
        var chat=await Json(await parent.PostAsJsonAsync("/api/messaging/conversations",new {counterpartUserId=tid,counterpartRole="Teacher",studentId=child}));var chatId=chat.GetProperty("id").GetGuid();
        await Json(await parent.PostAsJsonAsync($"/api/messaging/conversations/{chatId}/messages",new {body="Ders hakkında"}));
        await Json(await student.PostAsync($"/api/parents/children/{id}/revoke",null));
        Assert.Equal(HttpStatusCode.Forbidden,(await parent.GetAsync(dashboard)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden,(await parent.PostAsJsonAsync($"/api/messaging/conversations/{chatId}/messages",new {body="İptal sonrası"})).StatusCode);
        Assert.Single((await Json(await parent.GetAsync($"/api/messaging/conversations/{chatId}/messages"))).EnumerateArray());
        (await teacher.PostAsJsonAsync($"/api/students/profiles/{child}/link-parent",new {parentUserId=pid})).EnsureSuccessStatusCode();
        var pending=(await Json(await student.GetAsync($"/api/parents/students/{child}/links"))).EnumerateArray().Single(x=>x.GetProperty("status").GetString()=="Pending");
        var pendingId=pending.GetProperty("id").GetGuid();await Json(await student.PostAsync($"/api/parents/children/{pendingId}/reject",null));
        Assert.Equal(HttpStatusCode.Conflict,(await student.PostAsync($"/api/parents/children/{pendingId}/approve",null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden,(await parent.GetAsync(dashboard)).StatusCode);
    }
    private static HttpClient Client(WebApplicationFactory<Program> app,int n) {var c=app.CreateClient();c.DefaultRequestHeaders.Add("X-Forwarded-For",$"10.219.0.{n}");return c;}
    private static async Task<Guid> Register(HttpClient c,int role,string name) {var j=await Json(await c.PostAsJsonAsync("/api/identity/register",new {email=$"journey-{Guid.NewGuid():N}@test.com",password="Passw0rd!",firstName=name,lastName="P21",roles=new[]{role},noticeVersion="v0-taslak",shareWithTeacher=false,shareWithParent=false}));c.DefaultRequestHeaders.Authorization=new AuthenticationHeaderValue("Bearer",j.GetProperty("accessToken").GetString());return j.GetProperty("userId").GetGuid();}
    private static async Task<Guid> Child(HttpClient c,Guid tid)=>(await Json(await c.PostAsJsonAsync("/api/students/profiles",new {createdByTeacherUserId=tid,fullName="Yolculuk Ogrencisi",gradeLevel="8",origin=1,subjects=Array.Empty<object>()}))).GetProperty("id").GetGuid();
    private static async Task<JsonElement> Json(HttpResponseMessage r) {Assert.True(r.IsSuccessStatusCode,$"{r.StatusCode}: {await r.Content.ReadAsStringAsync()}");return await r.Content.ReadFromJsonAsync<JsonElement>();}
    private static async Task Drain(WebApplicationFactory<Program> app) {for(var i=0;i<10;i++){await using var scope=app.Services.CreateAsyncScope();await scope.ServiceProvider.GetRequiredService<IOutboxProcessor>().DispatchPendingAsync();}}
}

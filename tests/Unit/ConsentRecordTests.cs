using EgitimUssu.Modules.Identity.Application;
using EgitimUssu.Modules.Identity.Domain;
using EgitimUssu.Shared.Contracts;
namespace EgitimUssu.Tests.Unit;
public sealed class ConsentRecordTests
{
    [Theory]
    [InlineData("privacy_notice","account_notice","acknowledged",true)]
    [InlineData("privacy_notice","account_notice","granted",false)]
    [InlineData("study_sharing","study_teacher","granted",true)]
    [InlineData("study_sharing","study_parent","withdrawn",true)]
    [InlineData("study_sharing","marketing","granted",false)]
    [InlineData("study_sharing","study_teacher","acknowledged",false)]
    public void Purpose_Decision_And_Document_Are_Not_Interchangeable(string document,string purpose,string decision,bool expected)
        =>Assert.Equal(expected,ConsentRules.Valid(document,purpose,ConsentDocuments.Version,decision,"mobile"));
    [Fact]
    public void Record_Preserves_Version_Channel_And_Server_Time()
    {
        var time=new DateTime(2026,11,17,0,0,0,DateTimeKind.Utc);
        var row=new ConsentRecord(Guid.NewGuid(),Guid.NewGuid(),ConsentDocuments.Notice,ConsentDocuments.Account,ConsentDocuments.Version,"acknowledged","mobile",time);
        var dto=ConsentRules.Response(row);Assert.Equal(time,dto.RecordedOnUtc);Assert.Equal("acknowledged",dto.Decision);Assert.Equal(ConsentDocuments.Version,dto.Version);
        Assert.False(ConsentRules.Valid(row.DocumentType,row.Purpose,"next",row.Decision,row.Channel));Assert.False(ConsentRules.Valid(row.DocumentType,row.Purpose,row.Version,row.Decision,"forged"));
    }
}

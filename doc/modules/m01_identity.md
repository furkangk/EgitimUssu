---
title: "M01 — Kimlik ve Erişim (Identity)"
summary: "Kullanıcı kimlik/oturum çekirdeği (kayıt/giriş/JWT/refresh/parola) uçtan uca çalışır; refresh tek kazananlı, oturum iptali erişim token'ını da keser; anahtar rotasyonu açık"
tags: [modul, identity, kimlik, jwt, faz-0]
status: "🟢"
authority: code
code_refs:
  - src/Modules/Identity/**
updated: 2026-11-17
---

# 🔐 Kimlik ve Erişim (Identity) Modülü (M01) — Detaylı Tasarım Dokümanı

> **PRD: M01 Kullanıcı & Rol** · **Faz: 0 — Temel Altyapı** · **Durum: 🟢 Yazıldı (kimlik çekirdeği uçtan uca çalışıyor; mobil refresh akışı ve anahtar yönetimi açık)**
>
> **Amaç:** EğitimÜssü platformundaki **tüm rollerin** (Admin, Öğretmen, Öğrenci, Veli) tek bir hesapla
> güvenli biçimde kayıt olması, giriş yapması ve oturumlarını yönetmesidir. Identity, diğer tüm modüllerin
> (Teachers, Students, Scheduling, Payments…) üzerine inşa edildiği **güven temelidir**: her korunan endpoint,
> bu modülün ürettiği JWT erişim token'ıyla `RequireAuthorization("AuthenticatedUser")` üzerinden doğrulanır.
>
> İlgili: [`../roles/ogretmen.md`](../roles/ogretmen.md) · [`../roles/ogrenci.md`](../roles/ogrenci.md) · [`../roles/veli.md`](../roles/veli.md) · [`m02_teachers.md`](m02_teachers.md) · [`m03_students.md`](m03_students.md) · [`m09_parents.md`](m09_parents.md) · [`m15_settings.md`](m15_settings.md) · [`mimari_inceleme.md`](mimari_inceleme.md) · [`veri_modeli.md`](veri_modeli.md) · [`00_genel_bakis.md`](00_genel_bakis.md) · [`../ozel_ders_platformu_PRD_v2.md`](../ozel_ders_platformu_PRD.md)

---

## 1. Mevcut Durum (Koddan Doğrulanmış)

`src/Modules/Identity/` altındaki **API / Application / Domain / Infrastructure** katmanları incelenerek aşağıdaki tablo çıkarılmıştır.

| Yetenek | Durum | Kanıt (kod) |
|---------|-------|-------------|
| Kullanıcı kaydı (çok rollü) | ✅ var | `RegisterUserCommandHandler` |
| E-posta + şifre ile giriş | ✅ var | `LoginUserCommandHandler` |
| JWT erişim token'ı üretimi (HMAC-SHA256) | ✅ var | `ITokenIssuer.Issue` |
| Refresh token (rotation + hash'li saklama) | ✅ var | `RefreshTokenCommandHandler`, `RefreshTokenSession`. **2026-11-14 (P15 T7 / N-30):** rotasyon **koşullu** (`IUserAccountRepository.SaveRotationAsync`: `UPDATE … WHERE "RevokedOnUtc" IS NULL`, etkilenen satır 1) — aynı token'la eşzamanlı isteklerden yalnız biri kazanır; **N-29:** iptal nedeni saklanır, yeniden kullanım (A-15) yalnız `Rotated` token 30 sn'den sonra gelirse |
| Oturum kapatma (refresh iptal + token blacklist) | ✅ var | `LogoutCommandHandler` (refresh iptal) + **2026-07-01 (Y4):** logout, mevcut erişim token'ını `jti` ile `RedisTokenBlacklist`'e ekler → JWT `OnTokenValidated`'da reddedilir (**anlık iptal**, erken erişim token'ı iptali). **2026-11-14 (P15 T7):** oturumun `sid`'i de iptal kümesine yazılır |
| **Erişim token'ı iptali (oturum + hesap durumu)** | ✅ var | **2026-11-14 (P15 T7 / N-31):** cihaz iptali, "diğerlerini kapat" ve girişte "diğerlerini sonlandır" kapatılan oturumların `sid`'ini Redis iptal kümesine yazar (`ITokenRevocationService.RevokeSessionsAsync`); `OnTokenValidated` `jti` + kullanıcı damgası (artık **ms**, `iat_ms` talebi — N-32) + `sid`'i tek Redis turunda, ardından hesap durumunu (`IAccountStatusReader`, 60 sn Redis önbellekli) denetler. KVKK silme işlemcisi hesabı kapatınca kullanıcı damgasını yazar |
| Şifre sıfırlama isteği + onayı | ✅ var | `RequestPasswordResetCommandHandler`, `ResetPasswordCommandHandler` |
| E-posta doğrulama isteği + onayı | ✅ var | `RequestEmailVerificationCommandHandler`, `ConfirmEmailVerificationCommandHandler` |
| Kullanıcı detayını getirme (self/admin) | ✅ var | `GetUserByIdQueryHandler` + `GetUserByIdQueryAuthorizer` |
| PBKDF2 parola hash'leme | ✅ var | `IPasswordHasher` (Infrastructure) |
| Rol üyelikleri (UserRoleMembership) | ✅ var | `UserAccount.RoleMemberships` |
| Rate limiting (kimlik politikaları) | ✅ var | **Yol tabanlı, dağıtık (2026-07-01, Y4):** `DistributedRateLimitMiddleware`. **2026-11-14 (P15 T7 / N-32)** üçe ayrıldı: kimlik bilgisi alan uçlar (`/login`, `/register`, `/password-reset/*`, `/email-verification/*`) → `auth` (10/dk, **IP**); `/refresh` → `refresh` (60/dk, **IP** — uç anonim, kullanıcı bilinemez); diğer kimlik uçları (`/me`, `/sessions*`, `/logout`, `/account/*`, `/users/*`) → `session` (60/dk, **kullanıcı**, oturum yoksa IP). Redis, fail-open |
| Kaba kuvvet (brute-force) hesap kilidi | ✅ var | **2026-07-01 (Y4):** `RedisLoginAttemptThrottle` — 5 başarısız girişte 15 dk hesap kilidi; `identity.too_many_attempts` → **429**. Redis yoksa fail-open |
| Outbox üzerinden domain event yayını | ✅ var | `UserRegisteredDomainEvent` + `ModuleDbContext` |
| **Mobil refresh token akışı (otomatik yenileme)** | ✅ var | `mobile/lib/core/network/token_refresh_interceptor.dart` (Y3, 2026-07). **2026-11-14 (P15 T7 / N-63, N-67):** tek uçuş (paralel 401'ler tek yenilemeyi bekler; `AuthRepositoryImpl.refreshSession` de tekilleştirir), token değiştiyse yenilemeden tekrar, çıkış **yalnız** refresh 400/401 dönerse — bkz. `doc/architecture/mobile_flutter.md` |
| **JWT imza anahtarının güvenli yönetimi** | 🔴 risk | mimari_inceleme **Y2** — imza anahtarı repoda/`appsettings`'te düz metin |
| Admin tarafı kullanıcı yönetimi (askıya alma/kapatma uçları) | 🔴 eksik | `Suspended`/`Closed` durumlarına geçiş için endpoint yok |
| Rol atama/kaldırma uçları | 🔴 eksik | Roller yalnızca kayıt anında belirleniyor |
| Telefon (SMS/OTP) doğrulama | 🔴 eksik | Yalnızca e-posta doğrulama var |

> **Özet:** Kimlik çekirdeği (kayıt → giriş → token → sıfırlama/doğrulama) **sunucu tarafında tamamdır**.
> Açık noktalar: (1) mobilde sessiz token yenileme, (2) imza anahtarının gizli yönetimi, (3) admin/operasyon uçları.

---

### Mobil çıkış temizliği (P20 T3 / N-70)

`AuthRepositoryImpl.logout` mevcut bearer ve refresh token ile `POST /api/identity/logout` çağırır. Refresh döngüsüne girmemek için interceptor'sız Dio kullanılır. Sunucu hatası yalnız türüyle loglanır; token, profil oturum kaydı, tüm veri cache'leri ve bekleyen idempotent yazma gövdeleri yerelde temizlenir. Ağ yokken sunucu iptali doğrulanamaz; yerel çıkış yine tamamlanır. Login/refresh yazımları kuyruk ve oturum kuşağıyla korunur; çıkıştan sonra gelen yanıt token'ı geri yazamaz. Sunucuda rotasyonu tamamlanmış geç refresh yanıtının yeni tokenı ayrıca logout ile iptal edilir (ağ hatası loglanır). Eski isteğin 401 tekrarı veya unauthorized olayı yeni kullanıcıya taşınmaz. AuthCubit geç restore/login yanıtını oturum açmak için kullanmaz.

## 2. Domain Modeli

Tüm kaynak: `src/Modules/Identity/Domain/IdentityDomainModel.cs`. Şema: **`identity`** (`IdentityDbContext.SchemaName`).
Tablolar: `user_accounts`, `user_role_memberships`, `refresh_token_sessions`, `user_security_tokens`, **`account_deletion_requests`** (E-07).

### 2.1 🟢 Mevcut (koddan) — `UserAccount` (AggregateRoot&lt;Guid&gt;)

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | Guid | Kullanıcı kimliği (tüm modüllerde `UserId` referansı) |
| `Email` | string | Orijinal e-posta (trim'lenmiş) |
| `NormalizedEmail` | string | `Email.Trim().ToUpperInvariant()` — benzersizlik/arama anahtarı |
| `PasswordHash` | string | PBKDF2 hash (düz parola asla saklanmaz) |
| `FirstName`, `LastName` | string | Ad / soyad |
| `PhoneNumber` | string? | Telefon (opsiyonel) |
| `Status` | enum `UserAccountStatus` | Hesap durumu |
| `IsEmailConfirmed` | bool | E-posta doğrulandı mı |
| `IsProfileVerified` | bool | Profil/kimlik doğrulandı mı (rozet — admin akışı için ayrılmış) |
| `CreatedOnUtc`, `UpdatedOnUtc` | DateTime | Oluşturma / güncelleme zamanı (UTC) |
| `RoleMemberships` | List&lt;`UserRoleMembership`&gt; | Kullanıcının rolleri |
| `RefreshSessions` | List&lt;`RefreshTokenSession`&gt; | Aktif/iptal refresh oturumları |
| `SecurityTokens` | List&lt;`UserSecurityToken`&gt; | E-posta doğrulama / şifre sıfırlama token'ları |

**Davranışlar:** `ConfirmEmail(now)` → `IsEmailConfirmed=true`; `UpdatePassword(passwordHash, now)` → parola hash'ini günceller. Yapıcıda `UserRegisteredDomainEvent` yayılır.

### 2.2 🟢 Mevcut (koddan) — `UserRoleMembership` (Entity&lt;Guid&gt;)

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | Guid | Üyelik kimliği |
| `UserAccountId` | Guid | Sahip kullanıcı |
| `Role` | enum `UserRole` | Atanan rol |
| `AssignedOnUtc` | DateTime | Atama zamanı |

> Bir kullanıcı **birden fazla role** sahip olabilir (örn. hem `Teacher` hem `Parent`). Kayıtta `Roles` koleksiyonu `Distinct()` ile tekilleştirilir.

### 2.3 🟢 Mevcut (koddan) — `RefreshTokenSession` (Entity&lt;Guid&gt;)

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | Guid | Oturum kimliği |
| `UserAccountId` | Guid | Sahip kullanıcı |
| `RefreshTokenHash` | string | Refresh token'ın **hash'i** (düz token saklanmaz) |
| `DeviceName` | string? | Cihaz adı (çoklu cihaz oturumu) |
| `CreatedOnUtc` | DateTime | Oluşturma |
| `ExpiresOnUtc` | DateTime | Son geçerlilik (kayıt/giriş anında **+30 gün**) |
| `RevokedOnUtc` | DateTime? | İptal zamanı (logout / rotation / şifre sıfırlama) |
| `RevocationReason` | `SessionRevocationReason?` | **P15 T7 / N-29:** iptal nedeni (metin olarak saklanır): `Rotated`, `UserLogout`, `DeviceRevoked`, `OtherSessionsRevoked`, `PasswordReset`, `AccountClosed` (ayrılmış — anonimleştirme satırları siler; askıya alma P12), `ReuseDetected`. Migration `AddSessionRevocationReason` var olan iptalleri `Rotated` kabul eder |

**Davranışlar:** `IsActive(now)` → `RevokedOnUtc is null && ExpiresOnUtc > now`; `Revoke(revokedOnUtc, reason)` → ilk iptal kazanır, zaman ve neden bir daha değişmez; kapattıysa `true`. `IsReplayOfRotatedToken(now, grace)` → `Rotated` **ve** rotasyondan `grace`'ten (varsayılan 30 sn, `Identity:RefreshReuseGraceSeconds`) fazla geçmiş. `UserAccount.RevokeOtherSessions(keep, now, reason)` kapattığı oturumların kimliklerini döndürür (çağıran `sid`'lerini iptal kümesine yazar).

### 2.4 🟢 Mevcut (koddan) — `UserSecurityToken` (Entity&lt;Guid&gt;)

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | Guid | Token kimliği |
| `UserAccountId` | Guid | Sahip kullanıcı |
| `Purpose` | enum `SecurityTokenPurpose` | Token amacı |
| `TokenHash` | string | Token'ın **hash'i** |
| `CreatedOnUtc` | DateTime | Oluşturma |
| `ExpiresOnUtc` | DateTime | Son geçerlilik (e-posta doğrulama **+24 saat**, şifre sıfırlama **+1 saat**) |
| `UsedOnUtc` | DateTime? | Kullanıldığı an |

**Davranışlar:** `IsUsable(now)` → `UsedOnUtc is null && ExpiresOnUtc > now`; `MarkUsed(usedOnUtc)` → tek kullanımlık tüketim.

### 2.5 🟢 Mevcut (koddan) — Enum'lar (BİREBİR koddan)

| Enum | Değerler |
|------|----------|
| `UserRole` | `Admin = 1`, `Teacher = 2`, `Student = 3`, `Parent = 4` |
| `UserAccountStatus` | `PendingActivation = 1`, `Active = 2`, `Suspended = 3`, `Closed = 4` |
| `SecurityTokenPurpose` | `EmailVerification = 1`, `PasswordReset = 2` |

### 2.6 🟢 Mevcut (koddan) — Domain Event

```
UserRegisteredDomainEvent(Guid UserId, string Email, DateTime RegisteredOnUtc)
```
`UserAccount` yapıcısında yayılır; Outbox üzerinden integration event'e dönüşerek (gelecekte) Notifications gibi modüllerce dinlenebilir.

### 2.7 ⚠️ Önerilen (henüz kodda yok)

| Öneri | Gerekçe |
|-------|---------|
| `UserStatusChangedDomainEvent` | Admin askıya alma/kapatma akışında diğer modüllere (örn. Scheduling iptal) sinyal vermek için |
| `LastLoginOnUtc` alanı (UserAccount) | Güvenlik/aktivite izleme |
| ~~`FailedLoginCount` + kilitlenme~~ | ✅ **Yapıldı (2026-07-01, Y4):** Redis tabanlı `RedisLoginAttemptThrottle` (hesap-bazlı, DB alanı gerektirmez). Rate limiting'i tamamlar |
| `PhoneNumberConfirmed` + `SecurityTokenPurpose.PhoneVerification` | SMS/OTP doğrulama için |

---

### 2.5 🟢 `AccountDeletionRequest` (E-07, AggregateRoot&lt;Guid&gt;)

KVKK "hesabımı sil" talebi. **Bir zamanlayıcıdır, silmenin kendisi değildir**: `ScheduledForUtc`
gelene kadar hiçbir veri değişmez ve talep iptal edilebilir.

| Alan | Tip | Açıklama |
|------|-----|----------|
| `UserAccountId` | Guid | Talebi açan kullanıcı |
| `RequestedOnUtc` | DateTime | Talep anı |
| `ScheduledForUtc` | DateTime | `RequestedOnUtc + AccountDeletionPolicy.WaitingPeriod` (**30 gün**) |
| `Status` | enum | `Pending` / `Cancelled` / `Completed` |
| `CancelledOnUtc`, `CompletedOnUtc` | DateTime? | Sonuç damgaları |

Davranış: `IsDue(now)` · `Cancel(now)` · `Complete(now)` — üçü de idempotent.

`UserAccount.Anonymize(surrogateEmail, unusablePasswordHash, now)` hesabı kimliksizleştirir:
ad/e-posta/telefon üzerine yazılır, oturum ve güvenlik jetonları **silinir**, `Status = Closed`.
Vekil e-posta silinen adresten **türetilmez** (hash kullanılmaz — bkz.
[`../architecture/kvkk.md`](../architecture/kvkk.md) §3).


### 2.6 🟢 Cihaz oturumları (M01-4)

`RefreshTokenSession` bir **cihaz oturumudur**. Erişim jetonu, hangi oturumdan geldiğini `sid`
talebiyle taşır (`JwtTokenIssuer`); `ICurrentUser.SessionId` bunu okur ve "bu cihaz" rozeti ile
"diğerlerini kapat" kararı buna dayanır.

| Alan | Not |
|------|-----|
| `CreatedOnUtc` | Cihazın **ilk** bağlandığı an — jeton yenilendiğinde yeni satıra **devredilir** |
| `LastUsedOnUtc` | Jetonun en son yenilendiği an (E-07 sonrası eklendi; migration mevcut satırlara `CreatedOnUtc`'yi kopyalar) |
| `RevokedOnUtc` | İptal anı; `IsActive(now)` bunu ve süreyi birlikte değerlendirir |

> **Neden iki tarih?** Refresh akışı jetonu **döndürüyor**: eski satır iptal edilip yenisi
> açılıyor. Başlangıç anı devralınmasaydı 30 gün boyunca her yenilemede oturum "az önce açılmış"
> görünür ve kullanıcı cihazı ne zaman bağladığını asla göremezdi.

> **Listede yalnız aktif oturumlar var.** Rotasyon her yenilemede bir "ölü" satır bırakıyor;
> hepsi gösterilseydi tek cihaz onlarca oturum olarak görünürdü.

> ⚠️ **M01-5 (telefon/SMS doğrulama) ertelendi — karar bekliyor.** SMS sağlayıcı sözleşmesi ve
> maliyet kararı gerektiriyor; hiçbir akış buna bağlı değil (kimlik doğrulama e-posta üzerinden
> çalışıyor). Karar verilince ayrı bir plan açılır (master tasarım §5.1).


## 3. API Sözleşmesi

Tüm uçlar `RoutePrefix = /api/identity` altında ve `DistributedRateLimitMiddleware` tarafından yol tabanlı sınırlandırılır (2026-07-01, Y4; 2026-11-14 P15 T7 / N-32 ile üç politika: kimlik bilgisi uçları `auth` IP 10/dk, `/refresh` → `refresh` IP 60/dk, oturum açmış kimlik uçları → `session` kullanıcı başına 60/dk; Redis, fail-open).
Yanıtlar `Result<T>` döner; hata kodları HTTP statüsüne `IdentityModule.ToHttpResult` ile eşlenir.

### 3.1 Mevcut Endpoint'ler ✅

| Yetenek | Method + Route | Auth | İstek DTO | Yanıt |
|---------|----------------|------|-----------|-------|
| Kayıt | `POST /register` | herkese açık | `RegisterUserRequest` | `AuthResponse` |
| Giriş | `POST /login` | herkese açık | `LoginUserRequest` | `AuthResponse` |
| Token yenile | `POST /refresh` | herkese açık | `RefreshTokenRequest` | `AuthResponse` |
| Şifre sıfırlama isteği | `POST /password-reset/request` | herkese açık | `PasswordResetRequest` | `200 OK` |
| Şifre sıfırlama onayı | `POST /password-reset/confirm` | herkese açık | `PasswordResetConfirmRequest` | `200 OK` |
| E-posta doğrulama isteği | `POST /email-verification/request` | herkese açık | `EmailVerificationRequest` | `200 OK` |
| E-posta doğrulama onayı | `POST /email-verification/confirm` | herkese açık | `EmailVerificationConfirmRequest` | `200 OK` |
| **Hesap silme talebi (E-07)** | `POST /account/deletion-request` | oturum | — | `AccountDeletionResponse` |
| **Silme talebini iptal (E-07)** | `DELETE /account/deletion-request` | oturum | — | `200 OK` · yoksa `404` |
| **Silme talebini oku (E-07)** | `GET /account/deletion-request` | oturum | — | `AccountDeletionResponse` |
| **Cihaz oturumları (M01-4)** | `GET /sessions` | oturum | — | `DeviceSessionResponse[]` |
| **Oturum kapat (M01-4)** | `POST /sessions/{sessionId}/revoke` | oturum | — | `200 OK` · başkasınınki `403` |
| **Diğerlerini kapat (M01-4)** | `POST /sessions/revoke-all` | oturum | — | `{ revokedCount }` · `sid` yoksa `409` |
| Oturum açmış kullanıcı | `GET /me` | **AuthenticatedUser** | — | `CurrentUserResponse` |
| Oturum kapat | `POST /logout` | **AuthenticatedUser** | `LogoutRequest` | `200 OK` |
| Kullanıcı getir | `GET /users/{userId:guid}` | **AuthenticatedUser** | — | `UserAccountResponse` |
| Rol ata (yalnız Admin) | `POST /users/{userId:guid}/roles` | **AuthenticatedUser** + `AssignRolesCommandAuthorizer` (Admin) | `AssignRolesRequest` | `UserAccountResponse` |

> **K1 (2026-07-01):** `POST /register` yalnızca **self-servis roller** (`Teacher`, `Student`, `Parent`) kabul eder; istemci `Admin` gönderirse `identity.role_not_self_assignable` (400) döner. Yükseltilmiş rol ataması yalnızca yukarıdaki Admin-korumalı `POST /users/{id}/roles` ucuyla yapılır (varsayılan-deny). Bu, "anonim kayıtla anında Admin" açığını (denetim K1) kapatır.

**İstek/yanıt sözleşmeleri (koddan):**

```
RegisterUserRequest(string Email, string Password, string FirstName, string LastName,
                    string? PhoneNumber, IReadOnlyCollection<UserRole> Roles)
LoginUserRequest(string Email, string Password, string? DeviceName)
RefreshTokenRequest(string RefreshToken, string? DeviceName)
LogoutRequest(string RefreshToken)
PasswordResetRequest(string Email)
PasswordResetConfirmRequest(string Email, string Token, string NewPassword)
EmailVerificationRequest(string Email)
EmailVerificationConfirmRequest(string Email, string Token)

AuthResponse(Guid UserId, string Email, string FullName, IReadOnlyCollection<string> Roles,
             string AccessToken, DateTime ExpiresAtUtc, string RefreshToken)
CurrentUserResponse(Guid UserId, string Email, string FullName, IReadOnlyCollection<string> Roles,
                    bool IsEmailConfirmed, string Status)
UserAccountResponse(Guid UserId, string Email, string FirstName, string LastName, string? PhoneNumber,
                    string Status, bool IsEmailConfirmed, bool IsProfileVerified,
                    IReadOnlyCollection<string> Roles, DateTime CreatedOnUtc, DateTime UpdatedOnUtc)
```

> **Not:** `Roles`, istek/yanıtta string olarak taşınır (`UserRole.ToString()`), ham sayısal enum değil.

### 3.2 Hata Kodları → HTTP Eşleme (koddan)

| Hata kodu | HTTP | Mesaj |
|-----------|------|-------|
| `identity.duplicate_email` | **409** | Bu e-posta ile kayıtlı bir kullanıcı zaten var. |
| `identity.user_not_found` | **404** | Kullanıcı bulunamadı. |
| `identity.invalid_refresh_token` | **401** | Refresh token geçersiz veya süresi dolmuş. |
| `shared.forbidden` | **403** | Bu kaynağa erişim yetkiniz yok. |
| `identity.invalid_credentials` | 400 | E-posta veya şifre hatalı. |
| `identity.invalid_password` | 400 | Şifre en az 8 karakter olmalıdır. |
| `identity.missing_role` | 400 | En az bir kullanıcı rolü seçilmelidir. |
| `identity.user_inactive` | 400 | Kullanıcı hesabı aktif değil. |
| `identity.invalid_password_reset_token` | 400 | Şifre sıfırlama tokeni geçersiz. |
| `identity.invalid_email_verification_token` | 400 | E-posta doğrulama tokeni geçersiz. |
| `identity.invalid_request` | 400 | (Validator) Alanlar eksik veya hatalı. |

### 3.3 Eksik / Önerilen Endpoint'ler ⚠️

- [ ] `POST /refresh` için mobilde **otomatik yenileme** (dio interceptor) — sunucu ucu var, istemci akışı yok (**Y3**).
- [x] `GET /me` — token'daki `sub`'a göre o anki kullanıcı **eklendi (2026-09-02, P02/M01-1)**; `GetCurrentUserQuery` + `GetCurrentUserQueryAuthorizer` (kimlik doğrulanmamışsa 401).
- [ ] `PUT /users/{userId}/status` (admin) — `Active`/`Suspended`/`Closed` geçişi.
- [x] `POST /users/{userId}/roles` (admin) — rol atama **eklendi (2026-07-01)**. `DELETE /users/{userId}/roles/{role}` (rol kaldırma) hâlâ önerilen.
- [ ] `POST /sessions/revoke-all` — kullanıcının tüm cihaz oturumlarını kapatma.
- [ ] `GET /sessions` — aktif cihaz oturumlarını listeleme (DeviceName ile).
- [ ] Telefon doğrulama uçları (SMS/OTP).

---

## 4. İş Kuralları

1. **Parola politikası:** En az **8 karakter** (`identity.invalid_password`). Kayıtta ve şifre sıfırlamada uygulanır.
2. **En az bir rol:** Kayıtta `Roles` boş olamaz (`identity.missing_role`); eksik veya `null` roller doğrulamada `identity.invalid_request` ile reddedilir (500 oluşmaz); roller `Distinct()` ile tekilleştirilir.
3. **E-posta normalizasyonu:** Tüm aramalar `Email.Trim().ToUpperInvariant()` ile yapılır; benzersizlik `NormalizedEmail` üzerinden.
4. **Mükerrer e-posta:** Aynı normalize e-posta varsa kayıt `identity.duplicate_email` (409) ile reddedilir.
5. **Kayıt sonrası durum:** Yeni kullanıcı `Status = Active`, `IsEmailConfirmed = false`, `IsProfileVerified = false` ile oluşur; **24 saatlik** e-posta doğrulama token'ı üretilir ve doğrulama e-postası gönderilir.
   > **2026-09-02:** Bu e-posta artık gerçekten gönderiliyor (`EmailIdentityNotificationService`). Ayrıca aynı turda bir EF tuzağı kapatıldı: `UserSecurityToken`/`RefreshTokenSession`/`UserRoleMembership` yapılandırmalarına `ValueGeneratedNever()` eklendi — izlenen bir `UserAccount`'a yeni token eklenince EF satırı UPDATE etmeye çalışıyor ve `password-reset/request` ile `email-verification/request` uçları **500** dönüyordu.
6. **Giriş koşulu:** Parola PBKDF2 ile doğrulanır; hesap yalnızca `Active` **veya** `PendingActivation` ise giriş yapılabilir (`Suspended`/`Closed` → `identity.user_inactive`). Hatalı e-posta/şifre tek tip `identity.invalid_credentials` döner (kullanıcı sayımı/enumeration engeli).
7. **Refresh rotation:** `/refresh` çağrısında eski oturum `Revoke(now, Rotated)` edilir ve **yeni** bir refresh token üretilir (token rotation). Süre dolmuş/iptal edilmiş token ve `Suspended`/`Closed` hesaplar `identity.invalid_refresh_token` (401) verir; hesap durumu giriş koşuluyla aynı şekilde denetlenir.
   - **Tek kazanan (P15 T7 / N-30):** kapatma koşullu güncellemeyle yazılır ve yeni oturumla aynı transaction'dadır; aynı token'la eşzamanlı ikinci istek 0 satır görür → düz 401, yetim oturum kalmaz. Gerçek Postgres'te 5 paralel istekle kanıtlı (eski kodda 4 kazanan çıktı).
   - **Yeniden kullanım (A-15 + N-29):** iptal edilmiş token yalnız `Rotated` ise **ve** rotasyondan 30 sn'den fazla geçmişse toplu iptal tetikler (tüm oturumlar `ReuseDetected` + kullanıcı damgası). Pencere içinde (eşzamanlı yarışın kaybedeni, zaman aşımından sonra yeniden deneme) ve diğer nedenlerde (çıkış, cihaz iptali, "diğerlerini kapat", şifre sıfırlama) düz 401 — kullanıcının bilerek kapattığı tablet telefonun yeni oturumunu artık öldürmez.
   - ⚠️ Bilinen ödünleşim: sunucu rotasyonu yazıp yanıt istemciye ulaşmazsa (ağ koptu) istemci eski token'la kalır; 30 sn'den **sonra** denerse bu toplu iptal sayılır. Ayrıntı ILERLEME Öğrenilenler.
8. **Refresh ömrü:** Tüm refresh oturumları **30 gün** geçerlidir.
9. **Şifre sıfırlama gizliliği:** `password-reset/request`, kullanıcı **bulunsa da bulunmasa da** `200 OK` döner (e-posta enumeration engeli). Token **1 saat** geçerlidir.
10. **Şifre sıfırlama yan etkisi:** Başarılı sıfırlamada hesaba ait **tüm kullanılabilir şifre sıfırlama token’ları** "kullanıldı" işaretlenir (önceki e-postalar yeni parolayı değiştiremez), e-posta doğrulama token’ları korunur, parola güncellenir ve **tüm aktif refresh oturumları iptal edilir** (tüm cihazlardan çıkış).
11. **E-posta doğrulama gizliliği:** `email-verification/request`, kullanıcı yoksa veya zaten doğrulanmışsa sessizce `200 OK` döner; aksi halde **24 saatlik** yeni token üretir.
12. **Token tek kullanımlık:** `UserSecurityToken` `MarkUsed` ile bir kez tüketilir; tekrar kullanım `IsUsable` kontrolünde başarısız olur.
13. **GetUserById yetkisi:** Yalnızca **admin** veya **kendi kaydı** (`isSelf`) erişebilir (`GetUserByIdQueryAuthorizer`); aksi halde `shared.forbidden` (403).
14. **Rate limiting + kilit (2026-07-01, Y4; 2026-11-14 P15 T7):** Kimlik bilgisi alan uçlar `"auth"` (IP başına 10/dk), `/refresh` `"refresh"` (IP başına 60/dk), oturum açmış kullanıcının kimlik uçları `"session"` (kullanıcı başına 60/dk) politikasıyla sınırlandırılır (Redis-dağıtık, fail-open). Eskiden hepsi tek IP kovasındaydı; okul NAT'ı arkasında `/me` ve `/refresh` birbirini kilitliyordu. Ek olarak `LoginUserCommandHandler` hesap-bazlı kilit uygular: 5 ardışık başarısız girişte hesap 15 dk kilitlenir → `identity.too_many_attempts` (**429**); başarılı girişte sayaç sıfırlanır.
15. **Token blacklist / anlık iptal (2026-07-01, Y4):** Erişim token'ları artık benzersiz `jti` claim'i taşır. Logout, `jti`'yi kalan ömrü boyunca `RedisTokenBlacklist`'e ekler; JWT `OnTokenValidated` her istekte blacklist'i kontrol eder ve iptal edilmiş token'ı `401` ile reddeder. Redis erişilemezse fail-open (token geçerli sayılır).
16. **Oturum ve hesap iptali erişim token'ını keser (2026-11-14, P15 T7 / N-31, N-32):**
   - Cihaz iptali (`DeviceRevoked`), "diğerlerini kapat" ve girişte "diğerlerini sonlandır" (`OtherSessionsRevoked`), çıkış (`UserLogout`) kapatılan oturumların `sid`'ini `session-revoked:{sid}` anahtarına yazar (TTL = erişim token'ı ömrü + 5 dk). Şifre sıfırlama, rol değişimi, toplu iptal (`ReuseDetected`) ve **KVKK hesap kapanışı** kullanıcı damgasını yazar (tüm `sid`'leri kapsar).
   - Kullanıcı damgası **milisaniye** çözünürlüğündedir; token veriliş anını `iat_ms` talebiyle taşır (`iat` standart gereği saniye — yoksa eski token'da ona düşülür). Eskiden iptalle aynı saniyede verilmiş token geçiyordu.
   - `OnTokenValidated` ardından `IAccountStatusReader.IsActiveAsync` sorar (Identity uygulaması 60 sn Redis önbellekli, Redis yoksa veritabanı): `Suspended`/`Closed` ya da bilinmeyen hesap → 401. Önbellek bayatlığın üst sınırıdır; durum değiştiren akış ayrıca damgayı yazar.
   - `sid` her rotasyonda değişir: engellenen, cihazın **güncel** satırıdır. Önceki satırdan verilmiş token'lar genelde zaten süresi dolmuştur (rotasyon 401 üzerine olur); kalan pay en çok birkaç dakikadır.
17. **Giriş zamanlaması (P15 T7 / N-32):** Var olmayan e-postayla giriş de bir parola özetini doğrular (süreç başına bir kez üretilen eşleşmeyen özet); "kullanıcı yok" yolu artık PBKDF2 kadar sürer. Kayıttaki `duplicate_email` (409) ve parola politikası (≥ 8 karakter) **açık** kaldı (N-32 kısmi).
18. **Tek bekleyen silme talebi (P15 T7 / N-32):** `account_deletion_requests` üzerinde kısmi benzersiz indeks `IX_account_deletion_requests_UserAccountId_pending` (`"Status" = 'Pending'`); migration önce fazla bekleyenleri iptal eder (en eski kalır). Eşzamanlı çift dokunuşta kaybeden istek 23505'i depoda (`AddPendingAsync`) çevirip **var olan** talebi döndürür.
19. **HSTS (P15 T7 / N-32):** Development dışında `Strict-Transport-Security: max-age=31536000` (includeSubDomains/preload yok — alan adı Q14). Render TLS'i proxy'de sonlandırdığı için şema `X-Forwarded-Proto`'dan okunur (yalnız şema; istemci IP'si `ClientIpResolver`'da).
20. **Hesap silme turu kiralı (P15 T8 / A-07, N-41):** `AccountDeletionService` artık `LeasedBackgroundService` (iş adı `account-deletion`, kira `identity.job_leases`'te, tur 6 sa, kira 12 sa). Düz `BackgroundService` iken ikinci bir uygulama örneği aynı talebi eşzamanlı işleyebiliyordu. Kirayı tutan örnek her turda yeniler; yeniden başlayan süreç eski kiranın dolmasını (en çok 12 sa) bekler — 30 günlük bekleme süresi yanında önemsiz. Ayrıntı: `../architecture/backend.md` §7.3.

### 🔐 Güvenlik Notları (iyi yönler / riskler)

- ✅ **PBKDF2** ile parola hash'leme (`IPasswordHasher`) — düz parola hiçbir yerde saklanmaz.
- ✅ **HMAC-SHA256** imzalı JWT erişim token'ı (`ITokenIssuer`).
- ✅ Refresh ve güvenlik token'ları **hash'lenerek** saklanır (`ITokenProtector.Hash`); DB sızıntısında ham token ele geçmez.
- ✅ Token rotation (tek kazananlı) + şifre sıfırlamada toplu oturum iptali; oturum/hesap iptali erişim token'ını da keser (P15 T7).
- 🔴 **Y2 (mimari_inceleme):** JWT imza anahtarı repoda/`appsettings`'te düz metin — gizli yönetimi (env/secret store) gerekli, anahtar rotasyonu yok.
- ✅ ~~**Y3 (mimari_inceleme):** Mobilde refresh akışı yok~~ — 2026-07 interceptor; 2026-11-14 (P15 T7) tek uçuş + ağ hatasında oturum korunur.

---

## 5. Olay Akışı (Event-Driven)

```
Kayıt başarılı            → UserRegisteredDomainEvent (UserId, Email, RegisteredOnUtc)
                            → Outbox → (gelecek) Notifications: hoş geldin / doğrulama e-postası takibi
                            → (öneri) Teachers/Students: profil oluşturma için davet/yönlendirme
E-posta doğrulama token'ı  → IIdentityNotificationService.SendEmailVerificationAsync (kayıt + istek anında)
Şifre sıfırlama token'ı    → IIdentityNotificationService.SendPasswordResetAsync
Şifre sıfırlandı           → tüm aktif RefreshTokenSession.Revoke(PasswordReset) + kullanıcı damgası (toplu çıkış)
Giriş başarılı             → (M15-3) ISessionPolicyDirectory: TerminateOtherSessions ise
                             UserAccount.RevokeOtherSessions(yeniOturum.Id, now, OtherSessionsRevoked)
                             → kapatılanların sid'i iptal kümesine (P15 T7) → tek cihaz
Hesap kapandı (KVKK)       → AccountDeletionProcessor: Anonymize + kullanıcı damgası (P15 T7)
```

> Olaylar **Outbox pattern** ile güvenilir biçimde yayılır (`Shared/Infrastructure/Messaging`).
> Bildirim gönderimi `IIdentityNotificationService` arayüzü üzerinden soyutlanmıştır. **2026-09-02 (P02/A-03):** `NullIdentityNotificationService` kaldırıldı; yerine `EmailIdentityNotificationService` geldi — `EmailTemplates` ile HTML+metin gövde üretir ve `Shared/Infrastructure/Email`'deki `IEmailSender`'a verir. Sağlayıcı `Email:Provider` ile seçilir (`Logging` = göndermez, `Smtp` = MailKit relay). **2026-11-14 (P15 T6 / N-24):** `Logging` yalnız Development/Staging'de açılır (üretimde açılış durur) ve gövdeyi — dolayısıyla sıfırlama/doğrulama kodunu — **hiçbir ortamda** log'a yazmaz; log satırı maskeli alıcı (`a***@g***.com`) + konu taşır. Yerelde kodu okumak için Development'ta `Email__Logging__IncludeBodyInDevelopment=true` ([`environments.md` §3.1](../architecture/environments.md)). Staging'de sıfırlama/doğrulama akışı bu yüzden log'dan tamamlanamaz. E-postadaki derin bağlantı `egitimussu://password-reset?token=…` / `egitimussu://verify-email?token=…` biçimindedir; token base64 olduğu için bağlantıda **URL-kodlanır**, elle yapıştırma için ham kod da metin gövdede yer alır.

---

## 6. Mobil Ekranlar (mevcut + planlanan)

`mobile/lib/features/auth/` (flutter_bloc/Cubit + go_router + dio + get_it).

| Route | Sayfa | Durum | Açıklama |
|-------|-------|-------|----------|
| `/` | `WelcomePage` | ✅ | Karşılama; birincil renk `0xFF082B4F` |
| `/role-selection` | `RoleSelectionPage` | ✅ | Kayıt öncesi rol seçimi (`UserRole`) |
| `/login` | `LoginPage` | ✅ | E-posta + şifre girişi → `AuthResponse` saklanır |
| `/register` | `RegisterPage` | ✅ | Kayıt; seçilen rol(ler) `Roles` olarak gönderilir |

### Eksik / planlanan mobil ekranlar ⚠️
- [x] **Şifremi unuttum** akışı (request + confirm ekranları) — **eklendi (2026-09-02, P02/D-01)**: `/password-reset`, `/password-reset/confirm` · [`../pages/auth_password_reset.md`](../pages/auth_password_reset.md)
- [x] **E-posta doğrulama** ekranı / derin bağlantı — **eklendi (2026-09-02, P02/D-02)**: `/verify-email` + `egitimussu://` şeması (Android manifest + iOS `CFBundleURLTypes`) · [`../pages/auth_email_verification.md`](../pages/auth_email_verification.md)
- [x] **Token yenileme interceptor'ı** (dio): 401 → `/refresh` → tekrar dene; başarısızsa `/login`'e yönlendir — ✅ 2026-07 (Y3), `mobile/lib/core/network/token_refresh_interceptor.dart`.
- [x] **Güvenli depolama:** access + refresh token `flutter_secure_storage` ile saklanıyor — ✅ 2026-07 (Y7), `mobile/lib/core/storage/token_storage.dart`.
- [ ] **Cihaz oturumları** ekranı (aktif `DeviceName` listesi + uzaktan çıkış).

---

## 7. Kabul Kriterleri

- [x] Kullanıcı bir veya birden çok rolle kayıt olabilir; mükerrer e-posta 409 ile engellenir.
- [x] Geçerli kimlikle giriş JWT erişim token'ı + refresh token döndürür; pasif hesap girişi engellenir.
- [x] Refresh token rotation ile yenilenir; iptal/süre dolumu 401 verir.
- [x] Şifre sıfırlama uçtan uca çalışır ve tüm oturumları iptal eder; e-posta enumeration sızdırılmaz.
- [x] E-posta doğrulama token'ı tek kullanımlık ve 24 saat geçerlidir.
- [x] `GET /users/{id}` yalnızca admin veya kendi kaydı için erişilebilir.
- [x] **Self-register yalnız `Teacher`/`Student`/`Parent` kabul eder; `Admin` reddedilir** (denetim K1 kapandı).
- [x] **Rol ataması yalnızca Admin'e açık `POST /users/{id}/roles` ucundadır** (varsayılan-deny).
- [ ] **Mobilde sessiz token yenileme uçtan uca** çalışır (Y3 kapanır).
- [ ] **JWT imza anahtarı gizli yönetimine taşınır** (Y2 kapanır).
- [ ] Admin, kullanıcıyı `Suspended`/`Closed` durumuna geçirebilir.

---

## 8. Eksikler ve Yapılacaklar (öncelik sırasıyla)

1. **Mobil refresh akışı (Y3)** — dio interceptor + güvenli token depolama; en yüksek kullanıcı etkisi.
2. **JWT imza anahtarı gizli yönetimi (Y2)** — secret store/env, anahtar rotasyonu, üretim öncesi zorunlu.
3. ~~**`GET /me` ucu**~~ — **2026-09-02'de eklendi** (P02/M01-1).
4. **Admin kullanıcı yönetimi** — durum geçişi (`PUT /users/{id}/status`) + `UserStatusChangedDomainEvent`.
5. **Rol yönetimi uçları** — kayıt sonrası rol ekle/çıkar (örn. öğretmen aynı zamanda veli olduğunda).
6. **Oturum yönetimi** — `GET /sessions`, `POST /sessions/revoke-all`. (Kısmen: "diğer oturumları sonlandır" P05/M15-3 ile girişte otomatik uygulanıyor; kullanıcıya oturum **listesi** hâlâ yok.)
7. ✅ **Kaba kuvvet sertleştirme (2026-07-01, Y4)** — Redis tabanlı hesap kilidi (`RedisLoginAttemptThrottle`) + dağıtık rate limiting; DB alanı gerektirmedi.
8. **Telefon (SMS/OTP) doğrulama** — `PhoneNumberConfirmed` + yeni `SecurityTokenPurpose`.

---

## 9. İlişkili Dokümanlar

- Rollerin uçtan uca yolculuğu → [`../roles/ogretmen.md`](../roles/ogretmen.md), [`../roles/ogrenci.md`](../roles/ogrenci.md), [`../roles/veli.md`](../roles/veli.md)
- Profil katmanları (kayıt sonrası) → [`m02_teachers.md`](m02_teachers.md), [`m03_students.md`](m03_students.md), [`m09_parents.md`](m09_parents.md)
- Kullanıcı ayarları & güvenlik → [`m15_settings.md`](m15_settings.md)
- Bildirim teslimatı (e-posta/SMS token) → [`m11_notifications.md`](m11_notifications.md)
- Güvenlik açıkları ve öncelikli düzeltmeler (Y2, Y3) → [`mimari_inceleme.md`](mimari_inceleme.md)
- Aggregate ER şeması ve modüller arası referanslar → [`veri_modeli.md`](veri_modeli.md)
- Genel durum ve endpoint envanteri → [`00_genel_bakis.md`](00_genel_bakis.md)
- Ürün gereksinimleri → [`../ozel_ders_platformu_PRD_v2.md`](../ozel_ders_platformu_PRD.md)

---

*Kimlik ve Erişim (Identity) Modülü (M01) — Detaylı Tasarım | Güncelleme: 2026-11-17 (P15 Task 8 / A-07, N-41: `AccountDeletionService` kiraya alındı; kayıt/şifre sıfırlama e-postası kuyruğu artık 15 sn'de bir boşalır — önce ~5 dk) · 2026-11-14 (P15 Task 7 / N-29…N-32: iptal nedeni + koşullu rotasyon + `sid`/hesap durumu kontrolü + ms damga + üç hız sınırı politikası + tek bekleyen silme talebi + HSTS) · 2026-11-14 (P15 Task 6 / N-24: `Logging` e-posta sağlayıcısı üretimde reddedilir, gövde/kod log'a yazılmaz, alıcı maskeli) · 2026-10-16 (denetim: pasif hesapta refresh engeli, eski şifre sıfırlama bağlantılarının birlikte tüketilmesi, eksik kayıt rollerinde 500 engeli; `IdentityRecoveryBoundaryTests`) · 2026-09-05 (P13 Task 7 / M01-4+D-03: cihaz oturumları — 3 uç (`/sessions`), erişim jetonuna `sid` talebi, `RefreshTokenSession.LastUsedOnUtc` + rotasyonda başlangıç anının devralınması; mobil `/account/sessions`. **M01-5 ertelendi**) · 2026-09-05 (P13 Task 5 / E-07: KVKK hesap silme — `account_deletion_requests` tablosu + `AccountDeletionRequest` aggregate + 3 uç (`/account/deletion-request`) + `UserAccount.Anonymize`; 30 gün bekleme, `AccountDeletionService` 11 modülü anonimleştiriyor. Teknik: `../architecture/kvkk.md`, hukuki: `../legal/`) · 2026-09-03 (P05/M15-3: girişte `ISessionPolicyDirectory` kapısı + `UserAccount.RevokeOtherSessions`) · 2026-09-02 (P02: gerçek e-posta gönderimi, EF token kalıcılık düzeltmesi, `GET /me`, mobil şifre sıfırlama + e-posta doğrulama) · 2026-07-01*


### P19 Task 8 — Kapanış sözleşmesi

Identity EF modeli öğrenci profil kimliğiyle anahtarlanmış tablo içermez. Hesap silme akışı StudentId listesini `IStudentDirectory` üzerinden alır; StudentProfilesMerged tüketicisi gerekmez (#189 ölçümü).

*Güncelleme: 2026-11-15 — P19 Task 8.*


**P19 T8 CI bağımlılık kapısı (Güncelleme: 2026-11-15):** MailKit/MimeKit üzerinden gelen Pkcs8.0.1, Shared.Infrastructure'da açık `System.Security.Cryptography.Pkcs 8.0.2` referansıyla güvenlik düzeltmesine yükseltilir ([Microsoft advisory](https://github.com/advisories/GHSA-846f-f764-76mx), [ikinci advisory](https://github.com/advisories/GHSA-2fmv-rv2c-59x7)). Testcontainers'ın geçişli SSH.NET sürümü yalnız integration projesinde `2026.0.0` olarak sabitlenir ([SCP yol advisory](https://github.com/advisories/GHSA-mggc-4xg6-vcxf), [SCP indirme advisory](https://github.com/advisories/GHSA-q939-rpr3-3284)). Üst paketlerin API/sürümü değiştirilmez; `dotnet list package --vulnerable` çıkış kodu tek başına yeterli değildir, JSON'da advisoryurl bulunmamalıdır.

*Güncelleme: 2026-11-15 — P20 Task 3.*


### P20 Task 5 — Yaşam döngüsü ve gönderim süresi

AuthCubit, PasswordResetCubit ve EmailVerificationCubit `SafeEmit` kullanır; gecikmiş başarı/hata kapanan ekrana state göndermez. Login/register/restore beklenmeyen repository hatasıyla loading’de kalmaz: session taşımayan unauthenticated durumu ve mevcut genel ARB hata metni kullanılır. Log yalnız hata türünü içerir. Restore ağ fallback kararı repository’de kalır; iptalsiz yeni Future.timeout eklenmez. Push kayıt hatası başarılı kimlik oturumunu düşürmez. T3 oturum kuşağı korunur.

Güncelleme: 2026-11-15

### 16 Kasım 2026 — Canlı giriş kontrolü

Güncelleme: 2026-11-16. macOS Debug/Profile ve Release sandbox ağ istemcisi izni taşır. Geliştirme sertifikası olmayan debug/profile derlemeler tokenları sistem login Keychain içinde saklar; Release Data Protection Keychain ve keychain entitlement kullanır, imzalama sertifikası ister. Sandbox ve şifreli depolama korunur.

Web güvenli depolama ilk şifreleme anahtarını oluştururken yarış oluşmaması için access/refresh token yazımları sırayla beklenir. Oturum profili bu yazımlar tamamlanınca kaydedilir. API interceptor güvenli depolama okuma hatasında isteği reddederek sonsuz yüklemeyi önler. Anonim login/register eski tokenı okumaz; bozuk eski oturumdan yeniden giriş mümkündür. Backend endpoint sözleşmeleri değişmez.


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Yeni `GET/POST /api/identity/consents` yalnız hesabın kendisine açıktır (Admin başkası adına rıza veremez). Kayıt `documentType/purpose/version/decision/channel` ve sunucu `recordedOnUtc` taşır. Sürüm `v0-taslak`; aydınlatma `privacy_notice/account_notice/acknowledged`, ayrı amaçlar `study_sharing/study_teacher|study_parent/granted|withdrawn`; kanallar api/mobile. Geçersiz eşleşme 400, yabancı kullanıcı 403. Kayıt DTO’sunda opsiyonel noticeVersion/shareWithTeacher/shareWithParent/channel vardır; iki seçim kapalıyken kayıt başarılıdır. Hesap, rıza ve doğrulama e-postası aynı Identity SaveChanges transaction’ında yazılır. Eski istemci sürüm göndermezse sahte gösterim/rıza kaydı üretilmez. NormalizedEmail benzersizliğinin yalnız doğru constraint ihlali identity.duplicate_email/409 olur; diğer DB hataları saklanmaz. `/me` gerçek createdOnUtc döner. Hesap silmede consent kayıtları da temizlenir.

Güncelleme: 2026-11-17


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.


## P21 T9 — Üç rol kapanış doğrulaması

Güncelleme: 2026-11-17

Gerçek PostgreSQL/Redis HTTP senaryosu: öğretmen profili → öğrenci daveti/kodla claim ve kanonik profil → öğrencinin koduyla veli doğrudan Approved → seçili tekrar oluşumundan tamamlanan ders/tek ücret → veli Ödedim → öğretmen onayı/tek tahsilat (tekrar onay 409). Ayrı senaryoda öğretmenin kayıtlı veli bağı Pending gelir; öğrenci onay/ret/iptal eder, iptal sonrası panel ve yeni mesaj 403 olur, sohbet geçmişi okunur. Davet kodu ve bağ kimlikleri API yanıtından alınır. T6 testleri kaynak erişimi, orijinal oluşum ve öğretmen onaylı erteleme/iptali kapsar.

Mobil gerçek router/cubit ağacında üç rolün davet, Velim, takvim, ödeme, talep, sohbet ve hesap girişleri; çıkışta önbellek/bildirim temizliği doğrulandı. Kayıt ekranından girişe geçiş seçilen öğrenci/veli rolünü korur. Bu fake testleri gerçek cihaz kanıtı değildir. Hukuk/yayın onayı P27, fiziksel cihaz/FCM ve mağaza işleri P25, IAP P28 açıktır. İsteğe bağlı paylaşım olmadan kayıt açılır; öğrenci dersi doğrudan iptal edemez.

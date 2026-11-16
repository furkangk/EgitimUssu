---
title: "Kayıt / Register Ekranı"
summary: "Öğretmen kayıt formu; AuthCubit üzerinden gerçek /api/identity/register backend'ine bağlı"
tags: [sayfa, auth, register]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/auth/presentation/pages/register_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-17
---

# Kayıt / Register (`/register`)

> **Feature:** `auth` · **Dosya:** `mobile/lib/features/auth/presentation/pages/register_page.dart`
> **State:** `AuthCubit` / `AuthState` · **Veri:** Gerçek API · **Güncelleme:** 2026-10-16

## Amaç
Öğretmen kaydı: ad, soyad, telefon, e-posta, şifre (tümü zorunlu).

## State / API
- `context.read<AuthCubit>().register(email, password, firstName, lastName, phoneNumber)` → `POST /api/identity/register`.
- Backend: Identity modülü (`UserRole.Teacher`).

## Ana bileşenler
- Ad/soyad alanları, telefon, e-posta, şifre (görünürlük toggle), kayıt butonu.

## Layout / kaydırma
- İçerik `LayoutBuilder` + `SingleChildScrollView` + `ConstrainedBox(minHeight: viewport)` + `Center` ile sarılır; kart `Flexible` **değildir** (içeriğe göre boyutlanır). Böylece dar/uzun ekranlarda (ör. Honor 400 Pro) veya klavye açıkken form **taşmaz/üst üste binmez**, gerekince kaydırılır. Önceki `Flexible` + kaydırmasız `Center` düzeninde "Kayıt Ol" butonu alttaki "Zaten hesabın var mı?" ile çakışıyordu — düzeltildi.

## İlgili
- Modül: [`../modules/m01_identity.md`](../modules/m01_identity.md) (M01)

## 2026-10-16 ekran düzeltmesi

Ad/soyad alanları dar ekranlarda metni kesmemesi için tam genişliktedir. Kayıt alanları demo kişi ve parola ile önceden doldurulmaz. Şifre girildiği biçimde gönderilir; başındaki/sonundaki boşluklar korunur. 320 px ekran ve iki kat metin ölçeğinde form taşması regresyon testiyle kontrol edilir.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Aydınlatma metni gösterilir; öğrenci için çalışma verisini öğretmenle ve veliyle paylaşma ayrı/varsayılan kapalı seçimlerdir. İkisi kapalıyken Kayıt ol çalışır. NoticeVersion ve seçimler aynı register isteğine gider; sonradan consent POST başarısızlığıyla hesap oluşturmayı başarısız gösterme yolu yoktur. Paylaşım seçilmişse hesap oluşturulduktan sonra Settings kurulumu denenir; başarısızlık hesabı kapatmaz, Gizlilik ekranında ayrı mesaj gösterilir. Tüm kayıt ekranı metinleri tr/en ARB içindedir.

Güncelleme: 2026-11-17

# Supabase & Free Email OTP Setup Guide

By default, the app runs in **Mock Mode** (`BACKEND=mock`) with zero credentials so all Phase 2 flows (Auth Gate, Register/Forgot Password with OTP `123456`, Guest Note Migration, Sync, and Share Codes) can be tested immediately on a single emulator.

Follow these steps whenever you are ready to switch to the **free live Supabase backend**.

---

## 1. Create Free Supabase Project (No Credit Card)
1. Sign in at https://supabase.com and create a new project on the **Free** plan.
2. Open **SQL Editor** → paste and run [supabase/migrations/0001_phase2.sql](../supabase/migrations/0001_phase2.sql).
3. Go to **Project Settings → API** and copy:
   - **Project URL** (`SUPABASE_URL`)
   - **Publishable / anon key** (`SUPABASE_ANON_KEY`)

---

## 2. Configure Free Custom SMTP (Brevo — 300 emails/day free)
Supabase's built-in emailer has strict hourly rate limits. Use **Brevo** (free, no credit card):
1. Create a free account at https://www.brevo.com → **SMTP & API → SMTP**.
2. In Supabase Dashboard → **Authentication → Notifications → SMTP Settings**, enable **Custom SMTP** and enter your Brevo SMTP host, port (`587`), login email, and SMTP key.

---

## 3. Enable 6-Digit Email OTP Templates
In Supabase Dashboard → **Authentication → Email Templates**:
1. Open **Confirm signup** and include `{{ .Token }}` (the 6-digit OTP code) in the message body so users enter the code in-app instead of clicking a web link.
2. Open **Reset password** and include `{{ .Token }}` in the message body.

> **Note on SMS OTP:** Live carrier SMS is deferred (paid gateway required). In live Supabase mode, the UI clearly disables the SMS OTP channel and directs users to Email OTP.

---

## 4. Run the App Against Live Supabase
```powershell
flutter run `
  --dart-define=BACKEND=supabase `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

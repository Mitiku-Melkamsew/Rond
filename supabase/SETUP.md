# Rond backend: Supabase setup

Everything here follows the SRS. The SQL and Edge Functions were written to match it but have
NOT been run yet: run the tests locally (step 3) before deploying.

## 1. Create the project
1. Create a free Supabase project (pick the region closest to your community).
2. In the dashboard open Settings > API Keys. If you see "Create new API keys", click it. Note the
   **Project URL** and the **publishable key** (`sb_publishable_...`). The Flutter app uses only these two.
   The **secret key** (`sb_secret_...`) stays on the server: never put it in the app or in git.
   (Older `anon` and `service_role` keys still work for now but are being retired.)
3. In the Auth settings turn **off** "Allow new users to sign up" (AUTH-3: no self-registration).
   Leave anonymous sign-ins off.

## 2. Install tools
- Supabase CLI and Docker (Docker is needed only for running the local database and tests).

## 3. Run everything locally first
```
supabase init            # skip if a supabase/ folder already exists
# copy this folder's migrations/, functions/ and tests/ into your supabase/ folder
supabase start
supabase db reset        # applies the four migrations
supabase test db         # runs tests/security.test.sql (11 tests, should all pass)
```
If a test fails, fix the SQL (or the test) before going any further.

## 4. Deploy to your project
```
supabase login
supabase link --project-ref <your-project-ref>
supabase db push                        # applies the migrations
supabase functions deploy create-user
supabase functions deploy reset-password
supabase functions deploy update-user
```

## 5. Create the first general admin
Follow `first_admin.sql.example` (one login in the dashboard, then one SQL statement).
Then set the community time zone once (A-1), using your own IANA name:
`update public.app_settings set time_zone = 'Africa/Nairobi';  -- East Africa Time, UTC+3 (already the default)`
After that, everything else (places, users, coordinators) is done from the app.

## 6. App contract
- Login: phone number + password. The app signs in with `<digits>@rond.local`.
- Sync: one RPC call, `get_snapshot()`, returns all data as a single JSON document
  (app_settings, users, places, place_slots, memberships, shifts, shift_guards, announcements).
- Shift edits: RPC `save_shift` (new times plus the full guard list, marked manual) and
  `replace_generated_shifts` (the result of Generate for one place). Both are atomic.
- Admin actions needing privileges call the Edge Functions `create-user` and `reset-password`. They read the new key variables automatically, with a fallback to the legacy ones.
- Everything else uses normal table reads and writes; row-level security decides what is allowed.

## 7. Free-tier care (SRS NFR-REL)
- A free project is paused after a week of low activity. Daily use by guards should prevent that,
  but check the Supabase dashboard occasionally.
- The free plan has no daily backups: export regularly, for example
  `supabase db dump --linked -f backup.sql`, and keep the file somewhere safe.

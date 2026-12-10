# DebateSphere

A React + TypeScript + Vite student debate platform starter with Supabase authentication/database/storage and a real Claude-backed Edge Function.

## Important status

This ZIP contains the application source and backend setup. It is **not a pre-connected hosted website**: you must create a Supabase project, add its credentials, run the SQL migration, deploy the Edge Function, and add your own Anthropic API key. Until those steps are completed, database-backed features and AI replies will show configuration errors rather than fake success.

The current UI implements six main areas: Landing, Login/Sign up, Dashboard, Explore/Create Debates, Discussion Room, and Profile/Activities. The schema also includes comments, replies, favorites, notifications, and participation. Some of those schema features are not yet surfaced as complete UI workflows in this starter; see “Implementation notes”.

## Requirements

- Node.js 20+
- A Supabase project
- An Anthropic API key for the Claude chatbot

## Run locally

1. Extract the ZIP and open the `DebateSphere` folder in VS Code.
2. Install dependencies:

   ```bash
   npm install
   ```
3. Copy `.env.example` to `.env` and fill in your Supabase Project URL and anon/public key.
4. Start the development server:

   ```bash
   npm run dev
   ```

5. Open the local URL printed by Vite.

Never put a Supabase service-role key or an Anthropic key in `.env` variables prefixed with `VITE_`.

## Supabase setup

1. Create a project at https://supabase.com.
2. In Project Settings → API, copy the Project URL and anon/public key into `.env`.
3. Open SQL Editor and run `supabase/migrations/0001_initial_schema.sql`.
4. In Authentication → URL Configuration, add your local Vite URL (usually `http://localhost:5173`) and your deployed website URL to allowed redirect URLs.
5. Email confirmation may be enabled by default. Confirm the registration email before logging in.
6. Create/deploy the Edge Function:

   ```bash
   npm install -g supabase
   supabase login
   supabase link --project-ref YOUR_PROJECT_REF
   supabase functions deploy debatesphere-ai
   supabase secrets set ANTHROPIC_API_KEY=YOUR_ANTHROPIC_KEY
   # Optional:
   supabase secrets set ANTHROPIC_MODEL=claude-3-5-haiku-latest
   ```

   The function source is `supabase/functions/debatesphere-ai/index.ts`.
7. In Supabase Dashboard → Edge Functions → `debatesphere-ai`, verify the function is deployed and secrets are present.

## Build

```bash
npm run build
```

Deploy the generated `dist/` folder to Netlify, Vercel, or another static host. Configure the same `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` values in the hosting provider's environment settings. Deploy the Edge Function separately through Supabase.

## Current implementation notes

- Authentication: Supabase email/password sign-up and sign-in, session persistence, logout, profile auto-creation trigger.
- Debates: create, search, category filter, list and open debate rooms.
- Discussion: post supporting/opposing/neutral arguments and upvote (unique per user/argument).
- Dashboard: profile greeting and live database counts for joined/created debates.
- Profile: edit name/bio and upload avatar to the `avatars` bucket.
- AI: Edge Function calls the Anthropic Messages API; no canned fallback response is returned.
- SQL includes tables and RLS policies for comments, replies, favorites, notifications and activities. The initial UI does not yet expose every one of these workflows; edit/delete debate and argument controls, comment/reply UI, join/leave, favorite controls, live subscriptions, and notifications UI are follow-on implementation tasks.
- The “Popular” sort currently falls back to newest because a participant/vote aggregate view has not been added yet.
- This source has not been connected to your private Supabase/Anthropic accounts or live-tested against your credentials. Run the setup and `npm run build`, then test with two separate student accounts before treating it as production-ready.

## Security

RLS is enabled for all application tables. The browser uses only the Supabase anon key; row access is enforced by policies. The Claude API key is read only inside the Edge Function from Supabase secrets. Review and extend policies, add abuse/rate controls, and consider moderation/reporting before a public production launch.

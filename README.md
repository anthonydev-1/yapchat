# YapChat

**Chat. Snap. Share. Repeat.**

YapChat is a responsive social messaging website with an orange accent, dark/light themes, profiles, friend requests, direct messages, and a 24-hour stories foundation.

## Current build

- Responsive desktop and mobile interface
- Email/password sign-up and sign-in through Supabase Auth
- Automatic public profile creation with a generated username
- Username search and friend requests
- Friend list and private one-to-one text messaging
- Live message updates through Supabase Realtime
- Stories feed foundation (24-hour expiry)
- Light and dark appearance preference
- Row Level Security policies for all app tables

Camera capture, media uploads, snap timers, push notifications, and full story posting are not implemented yet.

## Setup

### 1. Supabase connection

YapChat is connected to the existing **YapGuard** Supabase project. Its database tables are namespaced with `yapchat_` so the existing YapGuard, DeviceIndicator, and Vidora tables are left untouched. YapChat has its own profiles, friend requests, friendships, messages, and stories tables. The schema enables Row Level Security on all five tables.

The database schema has already been applied. Keep `supabase/schema.sql` in the repository as the setup reference.

### 2. Browser client configuration

`config.js` is already connected with the project's URL and publishable key. A publishable key is intended for browser use; never replace it with a `service_role` or secret key. Keep RLS enabled.

### 3. Configure Auth

In Supabase Authentication → URL Configuration, add your deployed website URL to the allowed redirect/site URLs. For local preview, add the local address you use.

For a first test, create two accounts with separate email addresses, send a friend request from one account, accept it from the other, then exchange messages.

### 4. Deploy on Render

1. In Render, create a Static Site and connect anthonydev-1/yapchat.
2. Use the repository root as the publish directory.
3. Make sure `config.js` is included in the published site; it contains only the Supabase URL and publishable key.
4. Deploy.

The included render.yaml is a starting blueprint. Render's static hosting is suitable for this frontend; Supabase provides the authentication, database, and realtime services.

## Free-tier note

Supabase and Render have free-tier limits and may pause or restrict projects after inactivity or quota use. Photo/video storage and bandwidth can grow quickly, so this first version focuses on text messaging and a lightweight stories data model.

## Safety and privacy

- Use a unique password and do not share it.
- Do not put phone numbers, home addresses, school details, or other private information in your public profile.
- Only share photos or stories you have permission to post.
- Block/report tools and media moderation are planned before opening this to a wider audience.

## Tech

- HTML, CSS, vanilla JavaScript
- Supabase Auth, Postgres, Realtime
- Render Static Site

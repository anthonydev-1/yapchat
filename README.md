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

### 1. Create a Supabase project

Create a free Supabase project, then open SQL Editor and run the complete contents of supabase/schema.sql.

The schema enables Row Level Security on every app table. Do not disable RLS.

### 2. Configure the browser client

1. Copy config.example.js to a new file named config.js.
2. In Supabase, open Project Settings → API.
3. Copy the Project URL and the publishable key into config.js.
4. Do not use a service_role key or secret key in browser code.
5. Keep config.js out of Git; it is already listed in .gitignore.

The website will show a setup message until config.js is present.

### 3. Configure Auth

In Supabase Authentication → URL Configuration, add your deployed website URL to the allowed redirect/site URLs. For local preview, add the local address you use.

For a first test, create two accounts with separate email addresses, send a friend request from one account, accept it from the other, then exchange messages.

### 4. Deploy on Render

1. In Render, create a Static Site and connect anthonydev-1/yapchat.
2. Use the repository root as the publish directory.
3. Make sure config.js is committed in the repository so Render can publish it with the site. It must contain only the Project URL and publishable key, never a service_role or secret key.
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

# Riffly setup and deployment

## 1. Preview the current web app

The repository root contains a static progressive web app. Deploy the repository root to an HTTPS static host. GitHub Pages can host static files; set the Pages source to the main branch and root directory. The site can then be added to an iPhone home screen using Safari's Share menu > Add to Home Screen.

## 2. Enable cloud sign-in and catalogue

1. Create a Supabase project.
2. Open the Supabase SQL Editor and run all of `supabase/schema.sql`.
3. In Project Settings > API, copy the Project URL and the public anon/publishable key.
4. Put those two public values in `config.js` as `supabaseUrl` and `supabaseAnonKey`.
5. Never use the service-role key in browser code or commit it to GitHub.
6. In Supabase Authentication settings, configure your site's URL and allowed redirect URLs. Enable email confirmation if desired.
7. The app's account button opens the cloud account panel. The cloud catalogue only returns tracks marked both published and rights_confirmed.

## 3. Music rights and moderation

Riffly must only distribute music where the platform has the necessary master, composition, performer and distribution permissions. Uploading a file does not prove ownership or grant streaming rights. Tracks are private and unpublished by default. Do not set `rights_confirmed` or `published` until a documented review has verified the rights. Never expose an admin/service-role key to the browser.

## 4. Native apps

The Expo project files are retained in this repository as the starting point for iOS and Android builds. Native builds require dependency installation, configuration, testing on real devices, and signing credentials. App Store / Play Store publication requires developer accounts and compliance review. This repository update does not create or publish store apps.

## 5. Not included yet

Paid subscriptions and payment processing, offline caching of licensed tracks, high-scale streaming/CDN, recommendations, lyrics, royalty accounting, rights-holder reporting, moderation console, customer support, and production security audits need separate implementation and operational/legal arrangements.

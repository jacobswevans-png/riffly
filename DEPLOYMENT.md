# Riffly setup and deployment

## Web preview
Deploy the repository root to an HTTPS static host. The app is a progressive web app and can be added to an iPhone home screen from Safari's Share menu > Add to Home Screen.

## Enable cloud accounts and catalogue
1. Create a Supabase project.
2. Run all of `supabase/schema.sql` in Supabase SQL Editor.
3. In Project Settings > API, copy the Project URL and public anon/publishable key.
4. Put them in `config.js` as `supabaseUrl` and `supabaseAnonKey`.
5. Never use the service-role key in browser code or commit it to GitHub.
6. Configure Authentication site URL and allowed redirect URLs in Supabase.
7. The account button opens sign-in/sign-up. The catalogue only displays tracks marked both published and rights_confirmed.
8. Signed-in users may upload a private pending copy. It is not published or playable to the public until an authorised rights review is completed.

## Music rights
Only distribute recordings for which Riffly has all necessary master, composition, performer and distribution permissions. Uploading a file does not prove ownership or grant streaming rights. Never set rights_confirmed/published without documented review. Never expose an admin/service-role key in browser code.

## Native apps
Expo project files remain in the repository as a separate iOS/Android starting point. Native builds still require dependency installation, real-device testing, signing credentials and store compliance. This update does not publish native apps.

## Not yet implemented
Payment processing, subscriptions, offline licensed downloads, high-scale streaming/CDN, recommendations, lyrics, royalty accounting, rights-holder reporting, moderation console and production security audits require further development and operational/legal arrangements.

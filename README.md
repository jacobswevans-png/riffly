# Riffly

Your sound. Your world.

Riffly is an installable responsive web music player foundation. Current features: local audio import, playback controls, search, liked tracks and playlists stored in browser metadata.

## Hosting
Serve this repository root as a static website over HTTPS (GitHub Pages or another static host). The service worker requires HTTPS or localhost.

## Important limitations
This starter does not upload audio to cloud storage, provide a licensed catalogue, or offer production accounts or paid subscriptions. Local audio file bytes are session-bound in this first version. Spotify API access does not grant rights to rebroadcast Spotify music. Cloud sync, licensed catalogue ingestion, recommendations, billing, moderation and native store packaging are future production stages.

Never commit API keys, Supabase service-role keys, or payment secrets.
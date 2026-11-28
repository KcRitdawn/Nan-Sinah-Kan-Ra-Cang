# Coming To You

Live Pickup & Delivery Tracking app based on the supplied design.

## Current architecture
- React + Vite
- Supabase Auth + Postgres + Realtime
- GitHub Pages deployment
- Public customer viewer at `#/view`
- No customer login
- No private customer links
- No customer house-selection page
- Driver login only; create exactly two driver users in Supabase Auth

## Supabase setup
1. Create a free Supabase project.
2. Open SQL Editor and run `supabase_schema.sql`.
3. Create exactly two driver users in Authentication > Users.
4. Copy Project URL and Publishable Key into local `.env` using `.env.example`.
5. Run `npm install` and `npm run dev`.

## GitHub Pages
1. Push this repository to GitHub.
2. Add repository Actions secrets:
   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY`
3. Enable GitHub Pages with **GitHub Actions** as the source.
4. Push to `main`. The included workflow builds and deploys the app.

The app uses HashRouter so GitHub Pages can serve the public viewer and driver routes without server-side rewrite rules.

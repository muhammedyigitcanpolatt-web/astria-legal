# astria-legal
Public privacy policy, terms, data deletion and support pages for the ASTRIA (Chart & Cosmos) iOS and Android apps.

Plain static HTML, served by nginx (`Dockerfile`, `nginx/`) on port 8080. Health: `/healthz` and `/api/health`.
Both `/privacy.html` and `/privacy` work (also terms, support, delete-account). `app-ads.txt` is served at the root.

Current address: https://astria-legal.vercel.app (store listing and app code still use it; do not change it before the Google review of Astria 1.2.4 ends).
Planned address: https://astria.shortmox.com

The same pages are in `shortmox-static-sites/sites/astria-legal` and on Vercel. Change all three together: visitors of astria.shortmox.com get this copy first (own server), then Vercel, then Cloudflare.

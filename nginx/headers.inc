# Security headers, included in every location that sets its own add_header
# (nginx drops inherited add_header directives as soon as a location adds one).
# Adjust per site: CSP is intentionally not set here (it breaks inline scripts of
# exported sites); add it per site after testing, or via a Cloudflare Transform Rule.
add_header X-Content-Type-Options "nosniff" always;
add_header Referrer-Policy "strict-origin-when-cross-origin" always;
add_header X-Frame-Options "SAMEORIGIN" always;
add_header Permissions-Policy "camera=(), microphone=(), geolocation=()" always;

// CloudScanner — configuration (public values only).
// The Supabase anon ("publishable") key is PUBLIC BY DESIGN — it is safe to
// ship in client-side code. Row Level Security is the security boundary.
// NEVER put the sb_secret_* key or the Schwab proxy key (x-schwab-proxy-key)
// in this file, the repo, chat, or memory. The proxy key is pipeline /
// server-side only; the browser authenticates with the signed-in user's JWT.
window.CLOUDSCANNER_CONFIG = {
  SUPABASE_URL: "https://iknfvddnevudpjtyxkbh.supabase.co",
  SUPABASE_ANON_KEY:
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlrbmZ2ZGRuZXZ1ZHBqdHl4a2JoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczMzMwNzQsImV4cCI6MjA5MjkwOTA3NH0.Ry5ggZ5kH9lfGFpv5zfkJoZeITvneukMRV7H0yUMtwE",
  SCHWAB_PROXY_URL:
    "https://iknfvddnevudpjtyxkbh.supabase.co/functions/v1/schwab-market-data",
  SCHWAB_AUTH_START_URL:
    "https://iknfvddnevudpjtyxkbh.supabase.co/functions/v1/schwab-auth-start",
  // Starter universe. NOT Ripster's full universe (unknown) — editable in the app.
  STARTER: [
    { ticker: "BE", theme: "AI INFRA ENERGY" },
    { ticker: "VRT", theme: "AI INFRA ENERGY" },
    { ticker: "GEV", theme: "AI INFRA ENERGY" },
    { ticker: "OKLO", theme: "AI INFRA ENERGY" },
    { ticker: "DELL", theme: "AI INFRA ENERGY" },
    { ticker: "DOCU", theme: "SAAS+CLOUD" },
    { ticker: "NOW", theme: "SAAS+CLOUD" },
    { ticker: "CRM", theme: "SAAS+CLOUD" },
    { ticker: "SNOW", theme: "SAAS+CLOUD" },
    { ticker: "NVDA", theme: "AI RELATED" },
    { ticker: "PLTR", theme: "AI RELATED" },
    { ticker: "CRMD", theme: "BIOTECH" },
    { ticker: "VRTX", theme: "BIOTECH" },
    { ticker: "MRNA", theme: "BIOTECH" },
    { ticker: "REGN", theme: "BIOTECH" },
    { ticker: "ZS", theme: "CYBERSEC" },
    { ticker: "CRWD", theme: "CYBERSEC" },
    { ticker: "PANW", theme: "CYBERSEC" },
    { ticker: "FTNT", theme: "CYBERSEC" },
    { ticker: "MU", theme: "SEMI" },
    { ticker: "AMD", theme: "SEMI" },
    { ticker: "AVGO", theme: "SEMI" },
    { ticker: "TSM", theme: "SEMI" },
    { ticker: "TSLA", theme: "HOTTIES" },
    { ticker: "HOOD", theme: "HOTTIES" },
    { ticker: "COIN", theme: "HOTTIES" },
    { ticker: "PG", theme: "LARGE CAP" },
    { ticker: "AAPL", theme: "LARGE CAP" },
    { ticker: "MSFT", theme: "LARGE CAP" },
    { ticker: "META", theme: "LARGE CAP" },
    { ticker: "AMZN", theme: "LARGE CAP" },
  ],
  INDEX_TICKERS: ["SPY", "QQQ", "IWM"],
  // Dec 2, 2026 1:12-1:13 PM ET snapshot observed on the actual stream.
  // Used ONLY by the validation panel.
  STREAM_SNAPSHOT: [
    { ticker: "BE", price: 229.8, gapPct: 0.31, grade: "C", state: "" },
    { ticker: "DOCU", price: 89.14, gapPct: 2.99, grade: "B", state: "" },
    { ticker: "CRMD", price: 233.85, gapPct: 0.38, grade: "A+", state: "BULL CORD 3/3" },
    { ticker: "VRTX", price: 53.59, gapPct: 2.51, grade: "B+", state: "" },
    { ticker: "TSLA", price: 425.83, gapPct: 0.11, grade: "C", state: "" },
    { ticker: "ZS", price: 259.48, gapPct: 0.61, grade: "B+", state: "" },
  ],
};

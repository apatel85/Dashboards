// RipCloudScanner (live page) — configuration, public values only.
// The Supabase anon ("publishable") key is PUBLIC BY DESIGN, the same value TradeDesk and CloudScanner ship.
// Row Level Security and the invite list are the security boundary. NEVER put the sb_secret_* key or the
// Schwab proxy key (x-schwab-proxy-key) in this file or anywhere in this public repo. The browser
// authenticates to the Schwab proxy with the signed-in user's Supabase JWT only.
window.RCS_CONFIG = {
  SUPABASE_URL: "https://iknfvddnevudpjtyxkbh.supabase.co",
  SUPABASE_ANON_KEY:
    "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlrbmZ2ZGRuZXZ1ZHBqdHl4a2JoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczMzMwNzQsImV4cCI6MjA5MjkwOTA3NH0.Ry5ggZ5kH9lfGFpv5zfkJoZeITvneukMRV7H0yUMtwE",
  SCHWAB_PROXY_URL:
    "https://iknfvddnevudpjtyxkbh.supabase.co/functions/v1/schwab-market-data",
  SCHWAB_AUTH_START_URL:
    "https://iknfvddnevudpjtyxkbh.supabase.co/functions/v1/schwab-auth-start",
  // Same lists the RipCloudScanner GitHub job scans. CORE = replica/universe.py themes + SPY/QQQ/IWM.
  // EXTRA = tickers seen on Ripster's streams that are not in a theme yet.
  CORE: ["NVDA", "AMD", "AVGO", "CRWD", "PLTR", "MSFT", "META", "GOOGL", "AMZN", "ORCL", "SMCI", "ARM", "MU", "TSM", "ANET", "DELL", "SNOW", "NOW", "PANW", "NBIS", "CRWV", "APP", "AI", "SOUN", "BE", "POWL", "PEG", "VST", "CEG", "TLN", "OKLO", "SMR", "GEV", "ETN", "VRT", "NRG", "CCJ", "NNE", "LEU", "TSLA", "AAPL", "NFLX", "COIN", "HOOD", "MSTR", "RDDT", "UBER", "SHOP", "AFRM", "SOFI", "RBLX", "ROKU", "PG", "XEL", "MSI", "DJT", "GEO", "CXW", "LMT", "X", "NUE", "CAT", "DE", "MO", "ADP", "KO", "PEP", "JNJ", "PM", "T", "VZ", "ABBV", "O", "MCD", "NOC", "RTX", "GD", "LHX", "KTOS", "AVAV", "HII", "COST", "TGT", "WMT", "HD", "LOW", "BBY", "DG", "DLTR", "LULU", "NKE", "TJX", "AVEX", "RCAT", "UMAC", "ONDS", "DPRO", "BB", "GME", "AMC", "OPEN", "BBAI", "PLUG", "LCID", "RIVN", "OKTA", "DOCU", "DDOG", "NET", "ZS", "MDB", "TEAM", "WDAY", "CRM", "ADBE", "HUBS", "TWLO", "ZM", "S", "CRVS", "IMNM", "VKTX", "LLY", "NVO", "HIMS", "MRNA", "CRSP", "FTNT", "ECHO", "RKLB", "ASTS", "LUNR", "SATS", "PL", "RDW", "QCOM", "INTC", "MRVL", "LRCX", "AMAT", "KLAC", "ON", "TXN", "ASML", "SPY", "QQQ", "IWM"],
  EXTRA: ["AAOI", "ACB", "AIRO", "ALAB", "ALLY", "AMBA", "AMKR", "AMPX", "APD", "APH", "AQMS", "ARQQ", "ATOM", "AUR", "AXON", "BABA", "BAC", "BBIO", "BILI", "BILL", "BULL", "BWXT", "C", "CBRS", "CCL", "CGNX", "CIFR", "CLX", "CNH", "COHR", "CRCL", "CRDO", "CROX", "CSIQ", "DBI", "DDS", "DNN", "DOCN", "DQ", "EOSE", "EVTL", "EWY", "FCEL", "FOUR", "HIVE", "HON", "IPX", "IREN", "JOBY", "JPM", "KSS", "MA", "MAR", "METC", "MJ", "MRAM", "MTB", "NVTS", "OXY", "POET", "PWR", "QBTS", "QTUM", "RBRK", "RGTI", "RIOT", "ROBO", "RUN", "SEDG", "SIDU", "SIG", "SNDK", "STX", "SYM", "TMDX", "TRUP", "UUUU", "V", "VICR", "VMC", "WDC", "XLF", "YSS"],
  // About 100 Schwab calls a minute. Schwab allows about 120 a minute per app, shared with TradeDesk.
  PACE_MS: 600,
  M1_DAYS: 10,
  M30_DAYS: 60,
};

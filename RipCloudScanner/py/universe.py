"""Themed universe. Ripster's desk scans a curated, theme-tagged list (tags seen on stream:
AI RELATED, AI INFRA ENERGY, HOTTIES, TRUMP, DIVIDEND, DEFENSE, RETAIL, DRONES, MEME, SAAS+CLOUD).
His exact list is private; the sidebar showed ~371 names under "10 AM Setups", so this list is a
best-effort stand-in. Every ticker seen on stream is included; add more as you observe them."""
THEMES = {
    "AI RELATED": ["NVDA", "AMD", "AVGO", "CRWD", "PLTR", "MSFT", "META", "GOOGL", "AMZN", "ORCL", "SMCI", "ARM", "MU", "TSM", "ANET", "DELL", "SNOW", "NOW", "PANW", "NBIS", "CRWV", "APP", "AI", "SOUN"],
    "AI INFRA ENERGY": ["BE", "POWL", "PEG", "VST", "CEG", "TLN", "OKLO", "SMR", "GEV", "ETN", "VRT", "NRG", "CCJ", "NNE", "LEU"],
    "HOTTIES": ["TSLA", "AAPL", "NFLX", "COIN", "HOOD", "MSTR", "RDDT", "UBER", "SHOP", "AFRM", "SOFI", "RBLX", "ROKU"],
    "TRUMP": ["PG", "XEL", "MSI", "DJT", "GEO", "CXW", "LMT", "X", "NUE", "CAT", "DE"],
    "DIVIDEND": ["MO", "ADP", "KO", "PEP", "JNJ", "PM", "T", "VZ", "ABBV", "O", "MCD"],
    "DEFENSE": ["NOC", "LMT", "RTX", "GD", "LHX", "KTOS", "AVAV", "HII"],
    "RETAIL": ["COST", "TGT", "WMT", "HD", "LOW", "BBY", "DG", "DLTR", "LULU", "NKE", "TJX"],
    "DRONES": ["AVEX", "RCAT", "UMAC", "ONDS", "DPRO", "AVAV", "KTOS"],
    "MEME": ["BB", "GME", "AMC", "OPEN", "BBAI", "PLUG", "LCID", "RIVN"],
    "SAAS+CLOUD": ["OKTA", "DOCU", "DDOG", "NET", "ZS", "MDB", "TEAM", "WDAY", "CRM", "ADBE", "HUBS", "TWLO", "ZM", "S"],
    "BIOTECH": ["CRVS", "IMNM", "VKTX", "LLY", "NVO", "HIMS", "MRNA", "CRSP"],
    "CYBERSEC": ["ZS", "CRWD", "PANW", "S", "FTNT", "NET", "OKTA"],
    "SPACE+ROCKET": ["ECHO", "RKLB", "ASTS", "LUNR", "SATS", "PL", "RDW"],
    "SEMI": ["NVDA", "AMD", "AVGO", "MU", "TSM", "ARM", "QCOM", "INTC", "MRVL", "LRCX", "AMAT", "KLAC", "ON", "TXN", "ASML", "SMCI"],
}

def tickers():
    seen, out = set(), []
    for names in THEMES.values():
        for t in names:
            if t not in seen:
                seen.add(t); out.append(t)
    return out

def theme_of(t):
    for k, v in THEMES.items():
        if t in v:
            return k
    return ""

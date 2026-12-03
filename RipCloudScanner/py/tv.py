"""TradingView chart links, same mapping and URL as TradeDesk's tvUrl() (TradeDesk/src/components/ui.tsx)."""
from urllib.parse import quote

TV_SYMBOL_MAP = {
    "ES=F": "CME:ES1!", "NQ=F": "CME:NQ1!", "ES": "CME:ES1!", "NQ": "CME:NQ1!", "YM=F": "CBOT:YM1!",
    "RTY=F": "CME:RTY1!", "^SPX": "SP:SPX", "^IXIC": "NASDAQ:IXIC", "^DJI": "DJI", "^VIX": "CBOE:VIX", "^RUT": "TVC:RUT",
}

def tv_url(ticker):
    t = (ticker or "").strip().upper()
    return "https://www.tradingview.com/chart/?symbol=" + quote(TV_SYMBOL_MAP.get(t, t), safe="")

def md_ticker(ticker):
    """Ticker cell for a markdown table: bold ticker plus a 'Chart ↗' link to its TradingView chart."""
    return f"**{ticker}** [Chart ↗]({tv_url(ticker)})"

def add_column(df, col="ticker"):
    """Copy of df with a `tradingview` URL column (for the CSV outputs)."""
    if df is None or len(df) == 0 or col not in df.columns:
        return df
    df = df.copy()
    df["tradingview"] = df[col].map(tv_url)
    return df

#!/usr/bin/env python3
"""Fetch real market data (keyless public endpoints) and write the bundled
offline snapshot used by the iOS simulator: BitgetWalletSim/Resources/market-snapshot.json

Sources:
- Bitget public REST: crypto spot + USDT-M futures tickers, 1m BTC candles
- Sina hq.sinajs.cn (GB18030, Referer header): US stocks/ETFs, US indices, HSI, FX, gold futures
- Yahoo Finance chart API: DAX / FTSE / N225 (and optional fallback)
- DexScreener tokens API: Snape / 2027 / CARDS mints
Run from repo root:  python tools/make_snapshot.py
"""
import json
import sys
import time
import urllib.request
import urllib.parse
from datetime import datetime, timezone, timedelta

ROOT = __file__.rsplit("tools", 1)[0]
OUT = ROOT + "BitgetWalletSim/Resources/market-snapshot.json"

UA = ("Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) "
      "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1")


def get(url, headers=None, timeout=15):
    req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept": "application/json, text/plain, */*"})
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def fnum(v, default=None):
    try:
        return float(v)
    except Exception:
        return default


quotes = {}


def put(symbol, price, change):
    if price is None:
        return
    quotes[symbol] = {"price": round(float(price), 8), "change": round(float(change or 0.0), 4)}


# ---------------------------------------------------------------- Bitget
print("Bitget tickers ...", flush=True)
spot = {}
try:
    d = json.loads(get("https://api.bitget.com/api/v2/spot/market/tickers"))
    for t in d.get("data") or []:
        spot[t.get("symbol", "")] = t
    print("  spot symbols:", len(spot))
except Exception as e:
    print("  spot FAILED:", e)

fut = {}
try:
    d = json.loads(get("https://api.bitget.com/api/v2/mix/market/tickers?productType=USDT-FUTURES"))
    for t in d.get("data") or []:
        fut[t.get("symbol", "")] = t
    print("  futures symbols:", len(fut))
except Exception as e:
    print("  futures FAILED:", e)

for sym in ["BTC", "XRP", "SOL", "USDGO", "NEAR", "DOGE", "ETH", "SKYAI", "HOME", "ICP", "ZEC"]:
    t = spot.get(sym + "USDT")
    if t:
        put(sym, fnum(t.get("lastPr")), fnum(t.get("change24h"), 0) * 100)
# USDT / USDC reference
put("USDT", 1.0, 0.0)
t = spot.get("USDCUSDT")
put("USDC", fnum(t.get("lastPr"), 1.0) if t else 1.0, fnum(t.get("change24h"), 0) * 100 if t else 0.0)
# VVV spot is missing on Bitget -> use USDT-M perp
t = fut.get("VVVUSDT")
if t:
    put("VVV", fnum(t.get("lastPr")), fnum(t.get("change24h"), 0) * 100)

t = fut.get("BTCUSDT")
if t:
    put("CONTRACT", fnum(t.get("lastPr")), fnum(t.get("change24h"), 0) * 100)
t = spot.get("TRXUSDT")
if t:
    put("SPOT", fnum(t.get("lastPr")), fnum(t.get("change24h"), 0) * 100)

# 1-minute BTC closes (today's real intraday history) for fallback simulation
btc_closes = []
for granularity in ["1m"]:
    try:
        d = json.loads(get(f"https://api.bitget.com/api/v2/mix/market/candles?symbol=BTCUSDT&productType=USDT-FUTURES&granularity={granularity}&limit=120"))
        rows = d.get("data") or []
        btc_closes = [fnum(r[4]) for r in rows if fnum(r[4]) is not None]
        print("  btc 1m candles:", len(btc_closes))
    except Exception as e:
        print("  candles FAILED:", e)

# ---------------------------------------------------------------- Sina batch
print("Sina batch ...", flush=True)
stock_syms = ["NVDA", "ANT", "TSLA", "QQQ", "MU", "AAPL", "GOOGL", "MSFT", "AMZN", "HOOD", "ORCL"]
fx_syms = ["USDJPY", "EURUSD", "GBPAUD", "GBPUSD", "USDCNH", "AUDUSD", "GBPCHF", "CHFJPY", "USDCAD", "USDHKD"]
sina_list = ["fx_s" + x.lower() for x in fx_syms]
sina_list += ["hf_GC", "hf_SI"]
sina_list += ["gb_" + x.lower() for x in stock_syms]
sina_list += ["gb_$ndx", "gb_$inx", "gb_$dji", "rt_hkHSI"]
url = "https://hq.sinajs.cn/list=" + ",".join(sina_list)
try:
    raw = get(url, headers={"Referer": "https://finance.sina.com.cn/"})
    text = raw.decode("gb18030", errors="ignore")
    for piece in text.split(";"):
        piece = piece.strip()
        if "hq_str_" not in piece:
            continue
        name = piece.split("hq_str_", 1)[1].split("=", 1)[0].strip()
        try:
            payload = piece.split('"', 2)[1]
        except Exception:
            continue
        f = payload.split(",")
        if name.startswith("gb_"):
            # gb_$ndx / gb_$inx / gb_$dji or gb_nvda ...
            key = name[3:].upper()
            idx_map = {"$NDX": "NDX", "$INX": "SPX", "$DJI": "DJI"}
            key = idx_map.get(key, key)
            if key in stock_syms or key in ("NDX", "SPX", "DJI"):
                if len(f) > 2:
                    put(key, fnum(f[1]), fnum(f[2], 0.0))
        elif name == "rt_hkHSI":
            if len(f) > 8:
                put("HSI", fnum(f[6]), fnum(f[8], 0.0))
        elif name == "hf_GC":
            if len(f) > 7:
                last, prev = fnum(f[0]), fnum(f[7])
                if last and prev:
                    chg = (last - prev) / prev * 100
                    for k in ("XAU", "XAUT", "XAUUSDT", "XAUUSD"):
                        put(k, last, chg)
        elif name.startswith("fx_s"):
            pair = name[4:].upper()
            if len(f) > 10:
                last, prev = fnum(f[8]), fnum(f[3])
                chg = fnum(f[10])
                if last and prev and prev != 0:
                    chg = (last - prev) / prev * 100
                put(pair, last, chg)
except Exception as e:
    print("  sina FAILED:", e)

# ---------------------------------------------------------------- Yahoo (DAX / FTSE / N225)
print("Yahoo ...", flush=True)
yahoo_map = {"DAX": "^GDAXI", "FTSE": "^FTSE", "N225": "^N225"}
for key, ys in yahoo_map.items():
    try:
        enc = urllib.parse.quote(ys, safe="")
        raw = get(f"https://query1.finance.yahoo.com/v8/finance/chart/{enc}?interval=5m&range=1d")
        d = json.loads(raw)
        meta = d["chart"]["result"][0]["meta"]
        price = fnum(meta.get("regularMarketPrice"))
        chg = fnum(meta.get("regularMarketChangePercent"))
        if chg is None:
            prev = fnum(meta.get("previousClose")) or fnum(meta.get("chartPreviousClose"))
            if price and prev:
                chg = (price - prev) / prev * 100
        put(key, price, chg)
        print(f"  {key}: {price} ({chg}%)")
    except Exception as e:
        print(f"  yahoo {key} FAILED: {e}")

# ---------------------------------------------------------------- DexScreener onchain tokens
print("DexScreener ...", flush=True)
dex = {
    "Snape": "4xiJeoxuZxuHURTLWfWtvbNdbhz1kEAPjPh7s7Zcpump",
    "2027": "8LfGm2V7n27JRxdNuJsWoWJxHCwtDGZUxU3SU1wpump",
    "CARDS": "CARDSccUMFKoPRZxt5vt3ksUbxEFEcnZ3H2pd3dKxYjp",
}
for sym, mint in dex.items():
    try:
        raw = get(f"https://api.dexscreener.com/latest/dex/tokens/{mint}")
        d = json.loads(raw)
        pairs = [p for p in (d.get("pairs") or []) if fnum(p.get("priceUsd"))]
        if not pairs:
            print(f"  {sym}: no pairs")
            continue
        pairs.sort(key=lambda p: fnum((p.get("liquidity") or {}).get("usd"), 0), reverse=True)
        p = pairs[0]
        chg = (p.get("priceChange") or {}).get("h24")
        put(sym, fnum(p.get("priceUsd")), fnum(chg, 0.0))
        print(f"  {sym}: {p.get('priceUsd')} ({chg}%)")
    except Exception as e:
        print(f"  dex {sym} FAILED: {e}")

# ---------------------------------------------------------------- Sparkline history (real intraday closes)
print("Sparkline history ...", flush=True)
spark = {}


def downsample(vals, n=120):
    if len(vals) <= n:
        return vals
    step = len(vals) / float(n)
    return [vals[min(int(i * step), len(vals) - 1)] for i in range(n)]


for sym in ["BTC", "ETH", "XRP", "SOL", "DOGE", "NEAR", "USDGO", "HOME", "ICP", "ZEC"]:
    try:
        d = json.loads(get(f"https://api.bitget.com/api/v2/spot/market/candles?symbol={sym}USDT&granularity=1min&limit=240"))
        closes = [fnum(r[4]) for r in (d.get("data") or []) if fnum(r[4]) is not None]
        if closes:
            spark[sym] = downsample(closes)
        time.sleep(0.15)
    except Exception as e:
        print(f"  spark {sym} FAILED: {e}")
try:
    d = json.loads(get("https://api.bitget.com/api/v2/mix/market/candles?symbol=VVVUSDT&productType=USDT-FUTURES&granularity=1m&limit=60"))
    closes = [fnum(r[4]) for r in (d.get("data") or []) if fnum(r[4]) is not None]
    if closes:
        spark["VVV"] = downsample(closes)
except Exception as e:
    print("  spark VVV FAILED:", e)

yahoo_spark = {
    "NVDA": "NVDA", "ANT": "ANT", "TSLA": "TSLA", "QQQ": "QQQ", "MU": "MU", "AAPL": "AAPL",
    "XAU": "GC=F", "XAG": "SI=F", "NDX": "^NDX", "SPX": "^GSPC", "DJI": "^DJI", "HSI": "^HSI",
    "DAX": "^GDAXI", "FTSE": "^FTSE", "N225": "^N225",
}
hdr = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/125.0 Safari/537.36"}
for key, ysym in yahoo_spark.items():
    if key in spark:
        continue
    got = False
    for host in ["query2.finance.yahoo.com", "query1.finance.yahoo.com"]:
        try:
            enc = urllib.parse.quote(ysym, safe="")
            req = urllib.request.Request(f"https://{host}/v8/finance/chart/{enc}?interval=5m&range=1d", headers=hdr)
            d = json.loads(urllib.request.urlopen(req, timeout=12).read())
            closes = [c for c in d["chart"]["result"][0]["indicators"]["quote"][0]["close"] if c is not None]
            if len(closes) >= 8:
                spark[key] = downsample(closes, 120)
                got = True
                break
        except Exception:
            time.sleep(0.4)
    print(f"  spark {key}: {'ok ' + str(len(spark.get(key, [])))}" if got else f"  spark {key}: none")
    time.sleep(0.25)

# ---------------------------------------------------------------- Official-source overrides (Bitget tokenized stocks + gold perp)
print("Official Bitget sources for stocks/gold ...", flush=True)
for key, sym in [("NVDA", "RNVDAUSDT"), ("ANT", "RANTUSDT"), ("TSLA", "RTSLAUSDT"),
                 ("QQQ", "RQQQUSDT"), ("SPY", "RSPYUSDT"), ("AAPL", "RAAPLUSDT")]:
    try:
        d = json.loads(get(f"https://api.bitget.com/api/v2/spot/market/tickers?symbol={sym}"))
        row = (d.get("data") or [None])[0]
        if isinstance(row, dict):
            price = fnum(row.get("lastPr"))
            chg = fnum(row.get("change24h"))
            if price and price > 0:
                put(key, price, (chg or 0) * 100)
                print(f"  {key} <- {sym} {price} {(chg or 0) * 100:.2f}%")
    except Exception as e:
        print(f"  rstock {key} FAILED: {e}")

try:
    d = json.loads(get("https://api.bitget.com/api/v2/mix/market/ticker?symbol=XAUUSDT&productType=USDT-FUTURES"))
    row = (d.get("data") or [None])[0]
    if isinstance(row, dict):
        price = fnum(row.get("lastPr"))
        chg = (fnum(row.get("change24h")) or 0) * 100
        if price and price > 0:
            for k2 in ("XAU", "XAUT", "XAUUSDT", "XAUUSD"):
                put(k2, price, chg)
            print(f"  XAU <- XAUUSDT perp {price} {chg:.2f}%")
except Exception as e:
    print(f"  xau FAILED: {e}")

# Tokenized stock / gold sparklines from Bitget candles
for key, sym in [("NVDA", "RNVDAUSDT"), ("ANT", "RANTUSDT")]:
    try:
        d = json.loads(get(f"https://api.bitget.com/api/v2/spot/market/candles?symbol={sym}&granularity=1min&limit=240"))
        closes = [fnum(r[4]) for r in (d.get("data") or []) if fnum(r[4]) is not None]
        if closes:
            spark[key] = downsample(closes, 120)
            print(f"  spark {key} <- {sym} {len(spark[key])}")
    except Exception as e:
        print(f"  spark {key} FAILED: {e}")
try:
    d = json.loads(get("https://api.bitget.com/api/v2/mix/market/candles?symbol=XAUUSDT&productType=USDT-FUTURES&granularity=1m&limit=240"))
    closes = [fnum(r[4]) for r in (d.get("data") or []) if fnum(r[4]) is not None]
    if closes:
        spark["XAU"] = downsample(closes, 120)
        print(f"  spark XAU <- XAUUSDT perp {len(spark['XAU'])}")
except Exception as e:
    print(f"  spark XAU FAILED: {e}")

# Always keep USDT stable reference if missing
if "USDT" not in quotes:
    put("USDT", 1.0, 0.0)

tz = timezone(timedelta(hours=8))
now = datetime.now(tz)
snapshot = {
    "generatedAt": now.isoformat(timespec="seconds"),
    "generatedAtEpoch": int(time.time()),
    "source": "Bitget public API + Sina hq + Yahoo Finance + DexScreener (keyless)",
    "quotes": quotes,
    "btc1mCloses": btc_closes,
    "spark": spark,
}

import os
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8") as fh:
    json.dump(snapshot, fh, ensure_ascii=False, indent=2, sort_keys=True)
print(f"\nWrote {OUT}: {len(quotes)} quotes, {len(btc_closes)} btc candles")
print("Symbols:", ", ".join(sorted(quotes.keys())))

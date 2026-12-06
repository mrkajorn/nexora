# NEXORA — AI Market Intelligence & Multi-Asset Trading Platform

**NEXORA** is a standalone, local-first, institutional-grade AI investment & trading platform covering **10,409+ real verified global assets** (US Stocks, Global ETFs, Thai SET & DR, Gold & Commodities, Forex, and Crypto) with real-time **TradingView Lightweight Charts**, a **9-Technique Adaptive Smart Money Concepts (SMC) + Chart Pattern AI Engine**, **Real-Captured Magic AI Charts**, and **In-App GitHub Releases Auto-Update**.

---

## Key Features

### 1. 10,409+ Real Global Asset Universe & Live TradingView Charts
- **124 Flagship Curated Assets** across 7 markets with instant AI health scores, Thai company profiles, and live pulse updates.
- **10,409+ Verified Global Directory** (compiled from official US SEC EDGAR public equities + Global ETFs + Thai SET + Forex + Commodities + Crypto) searchable in `< 2 ms` via **`Cmd+K` / `คลัง 10,400+ หุ้นโลก`**, with automatic **Yahoo Finance live fallback** for international exchanges.
- **Real-Time TradingView Lightweight Charts** with infinite left-pan historical backfill, zero-flicker live ticks, and a clean single-button **`fx อินดิเคเตอร์`** checklist modal (13 overlays: EMA 20/50/200, SL/Entry/TP, Support/Resistance, AI Trendline, Volume, Demand/Supply Zone, FVG, Order Block, Fibonacci Golden Pocket 0.382–0.618, Supertrend, Bollinger Bands, VWAP, Pivot Points).

### 2. Local AI Architecture & Models (Zero Hallucination · 100% Real Data)
NEXORA runs a **100% deterministic, off-main-thread Local Quantitative & Pattern AI Engine** inside a dedicated Dart Isolate (`lib/core/isolate/ai_isolate_host.dart` + `lib/features/ai_advisor/domain/entities/chart_ai_analysis.dart` + `chart_pattern_engine.dart`). **No cloud LLM hallucination, no invented prices, no API keys required.**

| AI Module | Algorithm / Technique | Role in NEXORA |
| :--- | :--- | :--- |
| **Dual Market Engine** | Engine A (Stock Long-Term Value/Trend) & Engine B (Forex/Gold/Crypto Short-Term Momentum) | Adapts scoring, risk/reward, and horizon plans (`Scalp / Swing / Position`) by asset class. |
| **9-Technique Adaptive SMC Brain** | Market Structure (BOS/CHoCH), Demand/Supply Zones, Fair Value Gaps (FVG), Order Blocks (OB), Liquidity Sweeps, RSI/MACD Divergence, Multi-Timeframe Alignment, Volatility/ATR Regime, Fibonacci Golden Pocket | Automatically detects current market regime (`Trending`, `Ranging`, `Breakout`, `Reversal`) and selects the optimal combination of techniques. |
| **Chart Pattern Recognition** | Geometric Pivot-Swing Detector (`Double Top/Bottom`, `Head & Shoulders`, `Ascending/Descending/Symmetrical Triangles`, `Bull/Bear Flags`, `Cup & Handle`, `Wedges`) | Detects verified real-candle patterns with neckline, measured-move target, and invalidation level. |
| **Bayesian Walk-Forward Calibration** | Out-of-sample historical walk-forward win-rate calibration + conservative probability capping | Prevents overconfidence — probabilities are strictly grounded in historical hit-rate evidence. |
| **Real-Captured Magic AI Chart** | Native `chart.takeScreenshot()` canvas compositing (`kairo_tv_bridge.js`) | Annotates the **exact real TradingView chart** with non-overlapping Entry/SL/TP zones, validity window, and detected SMC/pattern overlays. |

### 3. Pro Workspace & Tools
- **Symmetric 4-Tab Floating Pill Dock**: `สำรวจตลาด` · `ฟอเร็กซ์ & ทอง` · `อัตราแลกเปลี่ยน` · `พอร์ต & AI`
- **Unified Portfolio & AI Workspace**: Houses **Portfolio & AI Trade Journal**, **DCA & Asset Comparison**, and **Multi-Chart Split View (2–4 live charts)** under one clean 3-tab workspace.
- **Direct-Input Risk & Lot Calculators**: Exact numeric input (no confusing sliders) for Forex Lot/Leverage/Margin/TP-SL and Stock Equity position sizing.
- **Dedicated Currency Exchange Suite**: Live multi-currency converter + historical timing score to see when exchanging currency is favorable.
- **1-Click Thai News Translation**: Translates live English financial headlines into natural Thai via `/api/translate-th`.
- **Pro Settings Studio**: Day/Night/System themes, Live App-Wide Font Scaling (`92% / 100% / 110%`), Currency (`THB/USD`), Privacy Mode (`100%` balance masking), AI Risk/Leverage/Style defaults, Chart refresh rate, and **In-App GitHub Releases Updater**.

---

## Performance & Benchmarks

| Metric | Measured Result |
| :--- | :--- |
| **Global 10,409-Ticker Search Latency** | `< 2 ms` in-memory indexed search |
| **124-Asset Off-Thread AI Batch Analysis** | `~8–18 ms` inside dedicated Dart Isolate (60/120 fps UI lock) |
| **Web Release Bundle (`flutter build web --release`)** | Tree-shaken Material Icons (`99.1%` reduction) + zero console errors |
| **Privacy & Data Security** | `100%` local-first — portfolio, trade journal, and settings stay strictly on your device |

---

## Installation Guide

### macOS (Apple Silicon & Intel)
1. Download **`Nexora-macOS-Installer.dmg`** from [GitHub Releases](../../releases/latest).
2. Double-click the `.dmg` file and drag **`Nexora.app`** into your **Applications** folder.
3. Open **`Nexora.app`** (bundled with its own Node runtime — no extra dependencies needed).

### Windows (Windows 10 / 11)
1. Download **`Nexora-Windows-Installer.zip`** from [GitHub Releases](../../releases/latest).
2. Extract the archive and double-click **`Install-Nexora.bat`**.
3. The installer copies NEXORA to `%LOCALAPPDATA%\Nexora`, creates a **Desktop shortcut**, and launches the app automatically (requires Node.js 18+).

---

## In-App Auto-Update via GitHub Releases

Whenever a new version (e.g., `v1.0.1`, `v1.1.0`) is published on GitHub Releases:
1. Open **Settings (⚙️)** in the bottom dock → click the **`ระบบ` (System)** tab.
2. Click **`ตรวจสอบอัปเดต` (Check for Updates)**.
3. NEXORA queries GitHub Releases API, compares your installed version with the latest tag, displays release notes, and provides direct **1-click download buttons** for **macOS (`.dmg`)** and **Windows (`.zip`)**.

---

## Development Setup

```bash
# 1. Install Flutter dependencies
flutter pub get

# 2. Run static analysis & widget tests
flutter analyze
flutter test

# 3. Build release web bundle
flutter build web --release

# 4. Launch local live relay & 10,409-asset server
node tool/kairo_server.mjs
# Open http://localhost:5180/
```

---

> **Disclaimer**: NEXORA provides quantitative technical analysis, real-time market data, and educational AI insights. It is not licensed financial advice; always manage your risk responsibly.

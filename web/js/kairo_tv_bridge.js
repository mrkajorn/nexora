(function () {
  const instances = new Map();

  function formatNum(val, decimals) {
    if (val === null || val === undefined || Number.isNaN(val)) return '-';
    return Number(val).toLocaleString('en-US', {
      minimumFractionDigits: decimals,
      maximumFractionDigits: decimals,
    });
  }

  function computeEma(closes, period) {
    const out = new Array(closes.length).fill(null);
    if (!closes.length) return out;
    const eff = Math.min(period, closes.length);
    if (eff <= 1) {
      for (let i = 0; i < closes.length; i++) out[i] = closes[i];
      return out;
    }
    let sum = 0;
    for (let i = 0; i < eff; i++) sum += closes[i];
    let ema = sum / eff;
    out[eff - 1] = ema;
    const k = 2.0 / (period + 1);
    for (let i = eff; i < closes.length; i++) {
      ema = (closes[i] - ema) * k + ema;
      out[i] = ema;
    }
    return out;
  }

  function sanitizeTimeSeries(candles) {
    const byTime = new Map();
    for (const c of candles || []) {
      const rawT = Number(c.t);
      const t = rawT > 1e11 ? Math.floor(rawT / 1000) : Math.floor(rawT);
      if (!Number.isFinite(t)) continue;
      byTime.set(t, {
        time: t,
        open: Number(c.o),
        high: Number(c.h),
        low: Number(c.l),
        close: Number(c.c),
        volume: Number(c.v || 0),
        ema20: c.e20 != null ? Number(c.e20) : null,
        ema50: c.e50 != null ? Number(c.e50) : null,
        ema200: c.e200 != null ? Number(c.e200) : null,
      });
    }
    return Array.from(byTime.values()).sort((a, b) => a.time - b.time);
  }

  function recomputeEmas(rows) {
    const closes = rows.map((r) => r.close);
    const e20 = computeEma(closes, 20);
    const e50 = computeEma(closes, 50);
    const e200 = computeEma(closes, 200);
    for (let i = 0; i < rows.length; i++) {
      rows[i].ema20 = e20[i];
      rows[i].ema50 = e50[i];
      rows[i].ema200 = e200[i];
    }
  }

  function buildConfigKey(p) {
    return [
      p.assetId || '',
      p.tf || '',
      !!p.isDark,
      p.showCandles !== false,
      p.showEma !== false,
      p.showSupportResistance !== false,
      p.showTrendline !== false,
      p.showTradePlan !== false,
      p.showVolume !== false,
      !!p.showDemandSupply,
      !!p.showFvg,
      !!p.showOrderBlock,
      !!p.showFibo,
      !!p.showBollinger,
      !!p.showVwap,
      !!p.showSupertrend,
      !!p.showPivots,
      Number(p.entryMid || 0).toFixed(4),
      Number(p.stopLoss || 0).toFixed(4),
      Number(p.tp1 || 0).toFixed(4),
    ].join('|');
  }

  function updateBarCountBadge(state, loading) {
    if (!state.historyBadge) return;
    if (loading) {
      state.historyBadge.style.background = 'rgba(43,91,68,0.92)';
      state.historyBadge.style.color = '#FFFFFF';
      state.historyBadge.textContent = 'กำลังโหลดแท่งเทียนย้อนหลัง...';
      state.historyBadge.style.display = 'block';
    } else if (state.rows.length > 0) {
      state.historyBadge.style.background = state.isDark
        ? 'rgba(22,26,24,0.82)'
        : 'rgba(251,248,243,0.88)';
      state.historyBadge.style.color = state.isDark ? '#D5DDD7' : '#2B2926';
      state.historyBadge.textContent =
        `TradingView · ${state.rows.length.toLocaleString('en-US')} แท่ง`;
      state.historyBadge.style.display = 'block';
    }
  }

  function buildChart(container, payload) {
    const isDark = !!payload.isDark;
    const bg = isDark ? '#121815' : '#FFFFFF';
    const textCol = isDark ? '#E4ECE8' : '#0D1411';
    const gridCol = isDark ? 'rgba(255,255,255,0.05)' : 'rgba(13,20,17,0.06)';
    const borderCol = isDark ? 'rgba(255,255,255,0.10)' : 'rgba(13,20,17,0.12)';

    container.innerHTML = '';
    container.style.position = 'relative';
    container.style.width = '100%';
    container.style.height = '100%';

    const chartDiv = document.createElement('div');
    chartDiv.style.width = '100%';
    chartDiv.style.height = '100%';
    container.appendChild(chartDiv);

    const legend = document.createElement('div');
    legend.style.position = 'absolute';
    legend.style.top = '8px';
    legend.style.left = '10px';
    legend.style.zIndex = '10';
    legend.style.pointerEvents = 'none';
    legend.style.display = 'flex';
    legend.style.flexWrap = 'wrap';
    legend.style.gap = '10px';
    legend.style.padding = '5px 9px';
    legend.style.borderRadius = '8px';
    legend.style.background = isDark
      ? 'rgba(22,26,24,0.82)'
      : 'rgba(251,248,243,0.86)';
    legend.style.backdropFilter = 'blur(6px)';
    legend.style.fontFamily = "'JetBrains Mono', 'IBM Plex Sans Thai', monospace";
    legend.style.fontSize = '11px';
    legend.style.fontWeight = '600';
    legend.style.color = textCol;
    container.appendChild(legend);

    const historyBadge = document.createElement('div');
    historyBadge.style.position = 'absolute';
    historyBadge.style.bottom = '34px';
    historyBadge.style.left = '10px';
    historyBadge.style.zIndex = '11';
    historyBadge.style.pointerEvents = 'none';
    historyBadge.style.display = 'none';
    historyBadge.style.padding = '4px 9px';
    historyBadge.style.borderRadius = '999px';
    historyBadge.style.border = `1px solid ${borderCol}`;
    historyBadge.style.fontFamily = "'JetBrains Mono', 'IBM Plex Sans Thai', sans-serif";
    historyBadge.style.fontSize = '10.5px';
    historyBadge.style.fontWeight = '600';
    container.appendChild(historyBadge);

    const chart = LightweightCharts.createChart(chartDiv, {
      width: Math.max(container.clientWidth || 600, 260),
      height: Math.max(container.clientHeight || 360, 240),
      layout: {
        background: { type: 'solid', color: bg },
        textColor: textCol,
        fontFamily: "'JetBrains Mono', 'IBM Plex Sans Thai', sans-serif",
        fontSize: 11,
      },
      grid: {
        vertLines: { color: gridCol },
        horzLines: { color: gridCol },
      },
      crosshair: {
        mode: LightweightCharts.CrosshairMode.Normal,
        vertLine: { labelBackgroundColor: '#2B5B44' },
        horzLine: { labelBackgroundColor: '#2B5B44' },
      },
      rightPriceScale: {
        borderColor: borderCol,
        scaleMargins: { top: 0.12, bottom: 0.22 },
      },
      timeScale: {
        borderColor: borderCol,
        timeVisible: true,
        secondsVisible: false,
      },
      handleScroll: true,
      handleScale: true,
    });

    const ro = new ResizeObserver((entries) => {
      for (const entry of entries) {
        const w = Math.floor(entry.contentRect.width);
        const h = Math.floor(entry.contentRect.height);
        if (w > 40 && h > 40) {
          chart.resize(w, h);
        }
      }
    });
    ro.observe(container);

    const state = {
      chart,
      ro,
      legend,
      historyBadge,
      series: [],
      priceLines: [],
      mainSeries: null,
      volSeries: null,
      emaSeries: {},
      decimals: payload.decimals || 2,
      isDark,
      configKey: '',
      rows: [],
      rowsByTime: new Map(),
      assetId: payload.assetId || '',
      symbol: payload.symbol || '',
      category: payload.category || '',
      tf: payload.tf || '3M',
      showCandles: payload.showCandles !== false,
      showEma: payload.showEma !== false,
      showVolume: payload.showVolume !== false,
      loadingHistory: false,
      noMoreHistory: false,
      crosshairActive: false,
      disposed: false,
    };

    chart.timeScale().subscribeVisibleLogicalRangeChange((logicalRange) => {
      if (!logicalRange) return;
      if (
        logicalRange.from < 25 &&
        !state.loadingHistory &&
        !state.noMoreHistory &&
        state.rows.length > 0 &&
        state.assetId
      ) {
        loadMoreHistory(state);
      }
    });

    chart.subscribeCrosshairMove((param) => {
      if (!param || !param.time) {
        state.crosshairActive = false;
        if (state.rows.length > 0) {
          renderLegend(state, state.rows[state.rows.length - 1], state.showEma);
        }
        return;
      }
      state.crosshairActive = true;
      const row = state.rowsByTime.get(Number(param.time));
      if (row) renderLegend(state, row, state.showEma);
    });

    applyData(state, payload, true);
    return state;
  }

  async function loadMoreHistory(state) {
    if (state.disposed || state.loadingHistory || state.noMoreHistory || !state.rows.length) return;
    state.loadingHistory = true;
    updateBarCountBadge(state, true);
    const currentStreamKey = `${state.assetId}:${state.tf}`;

    try {
      const oldestMs = state.rows[0].time * 1000;
      const url =
        `/api/ohlcv?id=${encodeURIComponent(state.assetId)}` +
        `&symbol=${encodeURIComponent(state.symbol)}` +
        `&category=${encodeURIComponent(state.category)}` +
        `&tf=${encodeURIComponent(state.tf)}` +
        `&before=${oldestMs}`;
      const res = await fetch(url);
      if (!res.ok) {
        state.noMoreHistory = true;
        return;
      }
      const json = await res.json();
      if (state.disposed || `${state.assetId}:${state.tf}` !== currentStreamKey) return;

      const olderRows = sanitizeTimeSeries(json.candles || []).filter(
        (r) => r.time < state.rows[0].time
      );
      if (!olderRows.length) {
        state.noMoreHistory = true;
        return;
      }

      const prevRange = state.chart.timeScale().getVisibleLogicalRange();
      const mergedMap = new Map();
      for (const r of olderRows) mergedMap.set(r.time, r);
      for (const r of state.rows) mergedMap.set(r.time, r);
      const merged = Array.from(mergedMap.values()).sort((a, b) => a.time - b.time);
      const addedCount = merged.length - state.rows.length;
      if (addedCount <= 0) {
        state.noMoreHistory = true;
        return;
      }

      recomputeEmas(merged);
      state.rows = merged;
      state.rowsByTime.clear();
      for (const r of merged) state.rowsByTime.set(r.time, r);

      if (state.mainSeries) {
        if (state.showCandles) {
          state.mainSeries.setData(
            merged.map((r) => ({
              time: r.time,
              open: r.open,
              high: r.high,
              low: r.low,
              close: r.close,
            }))
          );
        } else {
          state.mainSeries.setData(merged.map((r) => ({ time: r.time, value: r.close })));
        }
      }

      if (state.volSeries) {
        state.volSeries.setData(
          merged.map((r) => ({
            time: r.time,
            value: r.volume,
            color:
              r.close >= r.open
                ? 'rgba(43, 91, 68, 0.28)'
                : 'rgba(181, 73, 58, 0.28)',
          }))
        );
      }

      for (const key of ['ema20', 'ema50', 'ema200']) {
        if (state.emaSeries[key]) {
          state.emaSeries[key].setData(
            merged
              .filter((r) => r[key] != null && Number.isFinite(r[key]))
              .map((r) => ({ time: r.time, value: r[key] }))
          );
        }
      }

      if (prevRange) {
        const nextRange = {
          from: prevRange.from + addedCount,
          to: prevRange.to + addedCount,
        };
        state.chart.timeScale().setVisibleLogicalRange(nextRange);
        // If user zoomed out wide and is still near the left edge, keep fetching!
        if (nextRange.from < 20 && !state.noMoreHistory) {
          setTimeout(() => {
            if (!state.loadingHistory && !state.noMoreHistory) {
              loadMoreHistory(state);
            }
          }, 150);
        }
      }
    } catch (_) {
      // Keep chart responsive even if a historical chunk fails
    } finally {
      state.loadingHistory = false;
      updateBarCountBadge(state, false);
    }
  }

  function clearAllSeries(state) {
    for (const pl of state.priceLines) {
      try {
        if (state.mainSeries) state.mainSeries.removePriceLine(pl);
      } catch (_) {}
    }
    state.priceLines = [];
    for (const s of state.series) {
      try {
        state.chart.removeSeries(s);
      } catch (_) {}
    }
    state.series = [];
    state.mainSeries = null;
    state.volSeries = null;
    state.emaSeries = {};
  }

  function renderLegend(state, row, showEma) {
    if (!row) return;
    const d = state.decimals;
    const up = row.close >= row.open;
    const priceCol = up ? '#2B5B44' : '#B5493A';
    let html =
      `<span style="color:${priceCol}">O ${formatNum(row.open, d)} · H ${formatNum(row.high, d)} · L ${formatNum(row.low, d)} · C ${formatNum(row.close, d)}</span>`;
    if (showEma) {
      if (row.ema20 != null) html += `<span style="color:#2563EB">EMA20 ${formatNum(row.ema20, d)}</span>`;
      if (row.ema50 != null) html += `<span style="color:#D97706">EMA50 ${formatNum(row.ema50, d)}</span>`;
      if (row.ema200 != null) html += `<span style="color:#7C3AED">EMA200 ${formatNum(row.ema200, d)}</span>`;
    }
    state.legend.innerHTML = html;
  }

  function applyLiveTickInPlace(state, payload) {
    const incoming = sanitizeTimeSeries(payload.candles);
    if (!incoming.length || !state.rows.length || !state.mainSeries) return false;
    const latestIn = incoming[incoming.length - 1];
    const lastIdx = state.rows.length - 1;
    const currentLast = state.rows[lastIdx];

    if (latestIn.time < currentLast.time) return true;

    if (latestIn.time === currentLast.time) {
      state.rows[lastIdx] = {
        ...currentLast,
        high: Math.max(currentLast.high, latestIn.high),
        low: Math.min(currentLast.low, latestIn.low),
        close: latestIn.close,
        volume: Math.max(currentLast.volume, latestIn.volume),
      };
    } else {
      state.rows.push(latestIn);
    }

    recomputeEmas(state.rows);
    const updated = state.rows[state.rows.length - 1];
    state.rowsByTime.set(updated.time, updated);

    try {
      if (state.showCandles) {
        state.mainSeries.update({
          time: updated.time,
          open: updated.open,
          high: updated.high,
          low: updated.low,
          close: updated.close,
        });
      } else {
        state.mainSeries.update({ time: updated.time, value: updated.close });
      }

      if (state.volSeries) {
        state.volSeries.update({
          time: updated.time,
          value: updated.volume,
          color:
            updated.close >= updated.open
              ? 'rgba(43, 91, 68, 0.28)'
              : 'rgba(181, 73, 58, 0.28)',
        });
      }

      for (const key of ['ema20', 'ema50', 'ema200']) {
        if (state.emaSeries[key] && updated[key] != null && Number.isFinite(updated[key])) {
          state.emaSeries[key].update({ time: updated.time, value: updated[key] });
        }
      }
    } catch (_) {
      return false;
    }

    if (!state.crosshairActive) {
      renderLegend(state, updated, state.showEma);
    }
    updateBarCountBadge(state, state.loadingHistory);
    return true;
  }

  function applyData(state, payload, isInitial) {
    const nextConfigKey = buildConfigKey(payload);
    if (!isInitial && state.configKey === nextConfigKey && state.mainSeries && state.rows.length > 0) {
      if (applyLiveTickInPlace(state, payload)) {
        return;
      }
    }

    const streamChanged =
      state.assetId !== (payload.assetId || '') ||
      state.tf !== (payload.tf || '3M');

    let rows;
    if (!streamChanged && state.rows.length > 0 && !isInitial) {
      const incoming = sanitizeTimeSeries(payload.candles);
      const mergedMap = new Map();
      for (const r of state.rows) mergedMap.set(r.time, r);
      for (const r of incoming) mergedMap.set(r.time, r);
      rows = Array.from(mergedMap.values()).sort((a, b) => a.time - b.time);
      recomputeEmas(rows);
    } else {
      rows = sanitizeTimeSeries(payload.candles);
      recomputeEmas(rows);
      state.noMoreHistory = false;
      state.loadingHistory = false;
    }

    const prevRange = !streamChanged && !isInitial
      ? state.chart.timeScale().getVisibleLogicalRange()
      : null;

    state.configKey = nextConfigKey;
    state.isDark = !!payload.isDark;
    state.assetId = payload.assetId || '';
    state.symbol = payload.symbol || '';
    state.category = payload.category || '';
    state.tf = payload.tf || '3M';
    state.showCandles = payload.showCandles !== false;
    state.showEma = payload.showEma !== false;
    state.showVolume = payload.showVolume !== false;
    state.rows = rows;
    state.rowsByTime.clear();
    for (const r of rows) state.rowsByTime.set(r.time, r);

    clearAllSeries(state);
    const isDark = state.isDark;
    const decimals = Number.isFinite(payload.decimals) ? payload.decimals : 2;
    state.decimals = decimals;

    const bg = isDark ? '#121815' : '#FFFFFF';
    const textCol = isDark ? '#E4ECE8' : '#0D1411';
    const gridCol = isDark ? 'rgba(255,255,255,0.05)' : 'rgba(13,20,17,0.06)';
    const borderCol = isDark ? 'rgba(255,255,255,0.10)' : 'rgba(13,20,17,0.12)';

    state.chart.applyOptions({
      layout: { background: { type: 'solid', color: bg }, textColor: textCol },
      grid: { vertLines: { color: gridCol }, horzLines: { color: gridCol } },
      rightPriceScale: { borderColor: borderCol },
      timeScale: { borderColor: borderCol },
    });

    const priceFormat = {
      type: 'price',
      precision: decimals,
      minMove: Math.pow(10, -decimals),
    };

    let mainSeries;
    if (state.showCandles) {
      mainSeries = state.chart.addCandlestickSeries({
        upColor: '#2B5B44',
        downColor: '#B5493A',
        borderUpColor: '#2B5B44',
        borderDownColor: '#B5493A',
        wickUpColor: '#2B5B44',
        wickDownColor: '#B5493A',
        priceFormat,
      });
      mainSeries.setData(
        rows.map((r) => ({
          time: r.time,
          open: r.open,
          high: r.high,
          low: r.low,
          close: r.close,
        }))
      );
    } else {
      mainSeries = state.chart.addAreaSeries({
        lineColor: '#2B5B44',
        topColor: 'rgba(43, 91, 68, 0.25)',
        bottomColor: 'rgba(43, 91, 68, 0.02)',
        lineWidth: 2.2,
        priceFormat,
      });
      mainSeries.setData(rows.map((r) => ({ time: r.time, value: r.close })));
    }
    state.mainSeries = mainSeries;
    state.series.push(mainSeries);

    if (state.showVolume && rows.length > 0) {
      const volSeries = state.chart.addHistogramSeries({
        priceFormat: { type: 'volume' },
        priceScaleId: '',
        priceLineVisible: false,
        lastValueVisible: false,
      });
      volSeries.priceScale().applyOptions({
        scaleMargins: { top: 0.84, bottom: 0.0 },
      });
      volSeries.setData(
        rows.map((r) => ({
          time: r.time,
          value: r.volume,
          color:
            r.close >= r.open
              ? 'rgba(43, 91, 68, 0.28)'
              : 'rgba(181, 73, 58, 0.28)',
        }))
      );
      state.volSeries = volSeries;
      state.series.push(volSeries);
    }

    if (state.showEma && rows.length > 0) {
      const addEma = (key, color, width) => {
        const data = rows
          .filter((r) => r[key] != null && Number.isFinite(r[key]))
          .map((r) => ({ time: r.time, value: r[key] }));
        if (data.length < 2) return;
        const line = state.chart.addLineSeries({
          color,
          lineWidth: width,
          priceLineVisible: false,
          lastValueVisible: false,
          crosshairMarkerVisible: false,
        });
        line.setData(data);
        state.emaSeries[key] = line;
        state.series.push(line);
      };
      addEma('ema20', '#2563EB', 1.6);
      addEma('ema50', '#D97706', 1.6);
      addEma('ema200', '#7C3AED', 2.0);
    }

    if (
      payload.showTrendline !== false &&
      Array.isArray(payload.trendline) &&
      payload.trendline.length >= 2
    ) {
      const tlPts = payload.trendline
        .map((p) => ({ time: Math.floor(Number(p.t)), value: Number(p.p) }))
        .filter((p) => Number.isFinite(p.time) && Number.isFinite(p.value))
        .sort((a, b) => a.time - b.time);
      if (tlPts.length >= 2 && tlPts[0].time < tlPts[tlPts.length - 1].time) {
        const tlSeries = state.chart.addLineSeries({
          color: '#0F766E',
          lineWidth: 2,
          lineStyle: LightweightCharts.LineStyle.Dashed,
          priceLineVisible: false,
          lastValueVisible: true,
          title: 'Trend',
        });
        tlSeries.setData(tlPts);
        state.series.push(tlSeries);
      }
    }

    if (payload.showSupportResistance !== false) {
      const addSr = (price, color, title) => {
        if (!Number.isFinite(price) || price <= 0) return;
        state.priceLines.push(
          mainSeries.createPriceLine({
            price,
            color,
            lineWidth: 1.3,
            lineStyle: LightweightCharts.LineStyle.Dotted,
            axisLabelVisible: true,
            title,
          })
        );
      };
      addSr(Number(payload.resistance1), '#B45309', 'R1');
      addSr(Number(payload.support1), '#0F766E', 'S1');
    }

    if (payload.showTradePlan !== false) {
      const addPlan = (price, color, title, style) => {
        if (!Number.isFinite(price) || price <= 0) return;
        state.priceLines.push(
          mainSeries.createPriceLine({
            price,
            color,
            lineWidth: 1.8,
            lineStyle: style,
            axisLabelVisible: true,
            title,
          })
        );
      };
      addPlan(Number(payload.tp2), '#15803D', 'TP2', LightweightCharts.LineStyle.Dashed);
      addPlan(Number(payload.tp1), '#2B5B44', 'TP1', LightweightCharts.LineStyle.Dashed);
      addPlan(Number(payload.entryMid), '#1D4ED8', 'Entry', LightweightCharts.LineStyle.Solid);
      addPlan(Number(payload.stopLoss), '#B5493A', 'SL', LightweightCharts.LineStyle.Dashed);
    }

    // Optional Toggleable SMC Zones on Live TradingView
    if (payload.showDemandSupply) {
      if (payload.demandZone && Number.isFinite(Number(payload.demandZone.high))) {
        state.priceLines.push(
          mainSeries.createPriceLine({
            price: Number(payload.demandZone.high),
            color: '#059669',
            lineWidth: 1.4,
            lineStyle: LightweightCharts.LineStyle.Dotted,
            axisLabelVisible: true,
            title: 'Demand',
          })
        );
      }
      if (payload.supplyZone && Number.isFinite(Number(payload.supplyZone.low))) {
        state.priceLines.push(
          mainSeries.createPriceLine({
            price: Number(payload.supplyZone.low),
            color: '#DC4C3E',
            lineWidth: 1.4,
            lineStyle: LightweightCharts.LineStyle.Dotted,
            axisLabelVisible: true,
            title: 'Supply',
          })
        );
      }
    }
    if (payload.showFvg && payload.fvgZone && Number.isFinite(Number(payload.fvgZone.low))) {
      const mid = (Number(payload.fvgZone.low) + Number(payload.fvgZone.high)) / 2;
      state.priceLines.push(
        mainSeries.createPriceLine({
          price: mid,
          color: '#7C3AED',
          lineWidth: 1.4,
          lineStyle: LightweightCharts.LineStyle.Dashed,
          axisLabelVisible: true,
          title: 'FVG',
        })
      );
    }
    if (payload.showOrderBlock && payload.orderBlockZone && Number.isFinite(Number(payload.orderBlockZone.low))) {
      const mid = (Number(payload.orderBlockZone.low) + Number(payload.orderBlockZone.high)) / 2;
      state.priceLines.push(
        mainSeries.createPriceLine({
          price: mid,
          color: '#0284C7',
          lineWidth: 1.5,
          lineStyle: LightweightCharts.LineStyle.Dashed,
          axisLabelVisible: true,
          title: 'OB',
        })
      );
    }

    // Pro Indicator 1: Fibonacci Golden Pocket (0.382 / 0.500 / 0.618 / 0.786)
    if (payload.showFibo) {
      const addFib = (price, color, title, w) => {
        if (!Number.isFinite(price) || price <= 0) return;
        state.priceLines.push(
          mainSeries.createPriceLine({
            price,
            color,
            lineWidth: w,
            lineStyle: LightweightCharts.LineStyle.Dotted,
            axisLabelVisible: true,
            title,
          })
        );
      };
      addFib(Number(payload.fib382), '#D97706', 'Fib 0.382', 1.1);
      addFib(Number(payload.fib500), '#B45309', 'Fib 0.500', 1.3);
      addFib(Number(payload.fib618), '#CA8A04', 'Fib 0.618 ★', 1.7);
      addFib(Number(payload.fib786), '#92400E', 'Fib 0.786', 1.1);
    }

    // Pro Indicator 2: Bollinger Bands (20, 2σ)
    if (payload.showBollinger && rows.length >= 20) {
      const bbUp = [];
      const bbLo = [];
      for (let i = 19; i < rows.length; i++) {
        let sum = 0;
        for (let j = i - 19; j <= i; j++) sum += rows[j].close;
        const mean = sum / 20;
        let sq = 0;
        for (let j = i - 19; j <= i; j++) sq += Math.pow(rows[j].close - mean, 2);
        const sd = Math.sqrt(sq / 20);
        bbUp.push({ time: rows[i].time, value: mean + 2 * sd });
        bbLo.push({ time: rows[i].time, value: mean - 2 * sd });
      }
      const upS = state.chart.addLineSeries({
        color: 'rgba(99,102,241,0.72)',
        lineWidth: 1.2,
        priceLineVisible: false,
        lastValueVisible: false,
        crosshairMarkerVisible: false,
      });
      const loS = state.chart.addLineSeries({
        color: 'rgba(99,102,241,0.72)',
        lineWidth: 1.2,
        priceLineVisible: false,
        lastValueVisible: false,
        crosshairMarkerVisible: false,
      });
      upS.setData(bbUp);
      loS.setData(bbLo);
      state.series.push(upS, loS);
    }

    // Pro Indicator 3: VWAP (Institutional Volume-Weighted Average Price)
    if (payload.showVwap && rows.length >= 5) {
      let cumPV = 0;
      let cumV = 0;
      const vwapData = [];
      for (let i = 0; i < rows.length; i++) {
        const typ = (rows[i].high + rows[i].low + rows[i].close) / 3;
        const v = Math.max(1, rows[i].volume || 1);
        cumPV += typ * v;
        cumV += v;
        vwapData.push({ time: rows[i].time, value: cumPV / cumV });
      }
      const vwapS = state.chart.addLineSeries({
        color: '#EC4899',
        lineWidth: 1.8,
        lineStyle: LightweightCharts.LineStyle.Dashed,
        priceLineVisible: false,
        lastValueVisible: true,
        title: 'VWAP',
      });
      vwapS.setData(vwapData);
      state.series.push(vwapS);
    }

    // Pro Indicator 4: Supertrend (ATR 10, Multiplier 3.0)
    if (payload.showSupertrend && rows.length >= 14) {
      const trs = [rows[0].high - rows[0].low];
      for (let i = 1; i < rows.length; i++) {
        trs.push(
          Math.max(
            rows[i].high - rows[i].low,
            Math.abs(rows[i].high - rows[i - 1].close),
            Math.abs(rows[i].low - rows[i - 1].close)
          )
        );
      }
      const stData = [];
      let prevUpper = 0;
      let prevLower = 0;
      let prevTrend = 1;
      for (let i = 10; i < rows.length; i++) {
        let atr = 0;
        for (let j = i - 9; j <= i; j++) atr += trs[j];
        atr /= 10;
        const hl2 = (rows[i].high + rows[i].low) / 2;
        let upper = hl2 + 3.0 * atr;
        let lower = hl2 - 3.0 * atr;
        if (i > 10) {
          upper = upper < prevUpper || rows[i - 1].close > prevUpper ? upper : prevUpper;
          lower = lower > prevLower || rows[i - 1].close < prevLower ? lower : prevLower;
        }
        let trend = prevTrend;
        if (prevTrend === 1 && rows[i].close < lower) trend = -1;
        else if (prevTrend === -1 && rows[i].close > upper) trend = 1;
        prevUpper = upper;
        prevLower = lower;
        prevTrend = trend;
        stData.push({
          time: rows[i].time,
          value: trend === 1 ? lower : upper,
          color: trend === 1 ? '#10B981' : '#EF4444',
        });
      }
      const stS = state.chart.addLineSeries({
        lineWidth: 2.0,
        priceLineVisible: false,
        lastValueVisible: true,
        title: 'Supertrend',
      });
      stS.setData(stData);
      state.series.push(stS);
    }

    // Pro Indicator 5: Classic Pivot Points (PP / R1 / S1)
    if (payload.showPivots && rows.length >= 5) {
      const slice = rows.slice(-20);
      const hi = Math.max(...slice.map((r) => r.high));
      const lo = Math.min(...slice.map((r) => r.low));
      const cl = slice[slice.length - 1].close;
      const pp = (hi + lo + cl) / 3;
      const r1 = 2 * pp - lo;
      const s1 = 2 * pp - hi;
      for (const [val, col, lbl] of [
        [r1, '#F59E0B', 'Pivot R1'],
        [pp, '#64748B', 'Pivot PP'],
        [s1, '#14B8A6', 'Pivot S1'],
      ]) {
        state.priceLines.push(
          mainSeries.createPriceLine({
            price: val,
            color: col,
            lineWidth: 1.1,
            lineStyle: LightweightCharts.LineStyle.LargeDashed,
            axisLabelVisible: true,
            title: lbl,
          })
        );
      }
    }

    if (rows.length > 0) {
      renderLegend(state, rows[rows.length - 1], state.showEma);
    }
    updateBarCountBadge(state, false);

    if (prevRange) {
      state.chart.timeScale().setVisibleLogicalRange(prevRange);
    } else {
      state.chart.timeScale().fitContent();
    }
  }

  window.KairoTV = {
    mount: function (containerId, jsonStr) {
      const el = document.getElementById(containerId);
      if (!el || typeof LightweightCharts === 'undefined') return;
      const payload = JSON.parse(jsonStr);
      if (instances.has(containerId)) {
        const old = instances.get(containerId);
        try {
          old.ro.disconnect();
          old.chart.remove();
        } catch (_) {}
      }
      instances.set(containerId, buildChart(el, payload));
    },
    update: function (containerId, jsonStr) {
      const payload = JSON.parse(jsonStr);
      const state = instances.get(containerId);
      if (!state) {
        this.mount(containerId, jsonStr);
        return;
      }
      applyData(state, payload, false);
    },
    unmount: function (containerId) {
      const state = instances.get(containerId);
      if (!state) return;
      state.disposed = true;
      try {
        state.ro.disconnect();
        state.chart.remove();
      } catch (_) {}
      instances.delete(containerId);
    },
    captureMagic: function (assetId, jsonStr) {
      let targetState = null;
      for (const [, st] of instances.entries()) {
        if (!st.disposed && st.assetId === assetId && st.chart && st.mainSeries) {
          targetState = st;
        }
      }
      if (!targetState) {
        for (const [, st] of instances.entries()) {
          if (!st.disposed && st.chart && st.mainSeries) targetState = st;
        }
      }
      if (!targetState) return '';

      try {
        const meta = JSON.parse(jsonStr || '{}');
        const tvCanvas = targetState.chart.takeScreenshot();
        if (!tvCanvas || !tvCanvas.width || !tvCanvas.height) return '';

        const out = document.createElement('canvas');
        out.width = tvCanvas.width;
        out.height = tvCanvas.height;
        const ctx = out.getContext('2d');
        ctx.drawImage(tvCanvas, 0, 0);

        const cssW = Math.max(1, targetState.chart.options().width || tvCanvas.width);
        const dpr = tvCanvas.width / cssW;
        const plotW = Math.max(100, tvCanvas.width - Math.round(78 * dpr));
        const plotH = Math.max(80, tvCanvas.height - Math.round(28 * dpr));

        const yOf = (price) => {
          const c = targetState.mainSeries.priceToCoordinate(Number(price));
          if (c == null || !Number.isFinite(c)) return null;
          return Math.max(16 * dpr, Math.min(plotH - 8 * dpr, c * dpr));
        };

        const placedPillYs = [];
        const drawPill = (x, y, text, bgColor) => {
          ctx.save();
          ctx.font = `700 ${Math.round(11 * dpr)}px "IBM Plex Sans Thai", "JetBrains Mono", sans-serif`;
          const tw = ctx.measureText(text).width;
          const padX = 8 * dpr;
          const h = 20 * dpr;
          const rx = Math.max(8 * dpr, Math.min(plotW - tw - padX * 2 - 6 * dpr, x));
          let ry = Math.max(30 * dpr, Math.min(plotH - h - 6 * dpr, y - h / 2));
          for (let attempt = 0; attempt < 8; attempt++) {
            const clash = placedPillYs.find((py) => Math.abs(py - ry) < h + 5 * dpr);
            if (clash == null) break;
            const canGoDown = clash + h + 5 * dpr <= plotH - h - 6 * dpr;
            ry = (ry >= clash && canGoDown)
                ? clash + h + 5 * dpr
                : clash - h - 5 * dpr;
            ry = Math.max(30 * dpr, Math.min(plotH - h - 6 * dpr, ry));
          }
          placedPillYs.push(ry);
          ctx.fillStyle = bgColor;
          ctx.beginPath();
          ctx.roundRect(rx, ry, tw + padX * 2, h, 6 * dpr);
          ctx.fill();
          ctx.fillStyle = '#FFFFFF';
          ctx.textBaseline = 'middle';
          ctx.fillText(text, rx + padX, ry + h / 2 + 0.5 * dpr);
          ctx.restore();
        };

        // 1. Entry Zone Band on REAL TradingView screenshot
        const yELow = yOf(meta.entryLow);
        const yEHigh = yOf(meta.entryHigh);
        if (yELow != null && yEHigh != null) {
          const top = Math.min(yELow, yEHigh);
          const h = Math.max(14 * dpr, Math.abs(yEHigh - yELow));
          ctx.save();
          ctx.fillStyle = 'rgba(29, 78, 216, 0.16)';
          ctx.fillRect(0, top, plotW, h);
          ctx.strokeStyle = 'rgba(29, 78, 216, 0.75)';
          ctx.lineWidth = 1.4 * dpr;
          ctx.setLineDash([5 * dpr, 4 * dpr]);
          ctx.strokeRect(0, top, plotW, h);
          ctx.restore();
          drawPill(12 * dpr, top + h / 2, `① โซนน่าเข้า Entry (${meta.entryText || ''})`, '#1D4ED8');
        }

        // 2. TP Target Zone Band
        const yTp1 = yOf(meta.tp1);
        const yTp2 = yOf(meta.tp2);
        if (yTp1 != null) {
          const top = yTp2 != null ? Math.min(yTp1, yTp2) : yTp1 - 12 * dpr;
          const h = yTp2 != null ? Math.max(14 * dpr, Math.abs(yTp2 - yTp1)) : 24 * dpr;
          ctx.save();
          ctx.fillStyle = 'rgba(5, 150, 105, 0.14)';
          ctx.fillRect(0, top, plotW, h);
          ctx.strokeStyle = 'rgba(5, 150, 105, 0.8)';
          ctx.lineWidth = 1.4 * dpr;
          ctx.setLineDash([5 * dpr, 4 * dpr]);
          ctx.beginPath();
          ctx.moveTo(0, yTp1);
          ctx.lineTo(plotW, yTp1);
          ctx.stroke();
          ctx.restore();
          drawPill(12 * dpr, yTp1, `② เป้าทำกำไร TP1 (${meta.tp1Text || ''})`, '#059669');
        }

        // 3. SL Risk Zone
        const ySl = yOf(meta.stopLoss);
        if (ySl != null) {
          ctx.save();
          ctx.strokeStyle = 'rgba(220, 76, 62, 0.88)';
          ctx.lineWidth = 1.6 * dpr;
          ctx.setLineDash([6 * dpr, 4 * dpr]);
          ctx.beginPath();
          ctx.moveTo(0, ySl);
          ctx.lineTo(plotW, ySl);
          ctx.stroke();
          ctx.restore();
          drawPill(12 * dpr, ySl, `③ ตัดขาดทุน SL (${meta.slText || ''})`, '#DC4C3E');
        }

        // 3.5 Optional SMC Zones (Demand/Supply, FVG, Order Block) drawn on real TradingView capture
        const drawSmcBand = (zone, fillCol, strokeCol, pillText, pillBg) => {
          if (!zone) return;
          const yLo = yOf(zone.low);
          const yHi = yOf(zone.high);
          if (yLo == null || yHi == null) return;
          const top = Math.min(yLo, yHi);
          const h = Math.max(12 * dpr, Math.abs(yHi - yLo));
          ctx.save();
          ctx.fillStyle = fillCol;
          ctx.fillRect(0, top, plotW, h);
          ctx.strokeStyle = strokeCol;
          ctx.lineWidth = 1.2 * dpr;
          ctx.setLineDash([4 * dpr, 4 * dpr]);
          ctx.strokeRect(0, top, plotW, h);
          ctx.restore();
          drawPill(plotW * 0.48, top + h / 2, pillText, pillBg);
        };

        if (meta.showDemandSupply) {
          drawSmcBand(meta.demandZone, 'rgba(5,150,105,0.13)', 'rgba(5,150,105,0.75)', 'Demand Zone', '#059669');
          drawSmcBand(meta.supplyZone, 'rgba(220,76,62,0.12)', 'rgba(220,76,62,0.75)', 'Supply Zone', '#DC4C3E');
        }
        if (meta.showFvg) {
          drawSmcBand(meta.fvgZone, 'rgba(124,58,237,0.14)', 'rgba(124,58,237,0.8)', 'FVG (ช่องว่างราคา)', '#7C3AED');
        }
        if (meta.showOrderBlock) {
          drawSmcBand(meta.orderBlockZone, 'rgba(2,132,199,0.14)', 'rgba(2,132,199,0.8)', 'Order Block (OB)', '#0284C7');
        }
        if (meta.showFibo && Number.isFinite(Number(meta.fib500)) && Number.isFinite(Number(meta.fib618))) {
          drawSmcBand(
            { low: Math.min(Number(meta.fib500), Number(meta.fib618)), high: Math.max(Number(meta.fib500), Number(meta.fib618)) },
            'rgba(202,138,4,0.14)',
            'rgba(202,138,4,0.82)',
            'Fibo Golden Pocket (0.5–0.618)',
            '#CA8A04'
          );
        }

        // 4. Latest Closed Candle Marker + AI Projected Arrow
        if (targetState.rows.length >= 2) {
          const closedRow = targetState.rows[targetState.rows.length - 2];
          const xClosedCss = targetState.chart.timeScale().timeToCoordinate(closedRow.time);
          const yClosed = yOf(closedRow.close);
          if (xClosedCss != null && yClosed != null) {
            const xClosed = xClosedCss * dpr;
            ctx.save();
            ctx.strokeStyle = 'rgba(0, 153, 81, 0.72)';
            ctx.lineWidth = 1.4 * dpr;
            ctx.setLineDash([4 * dpr, 4 * dpr]);
            ctx.beginPath();
            ctx.moveTo(xClosed, 26 * dpr);
            ctx.lineTo(xClosed, plotH);
            ctx.stroke();
            ctx.restore();

            // Dotted AI projected trajectory arrow
            const yEntryMid = yOf((Number(meta.entryLow) + Number(meta.entryHigh)) / 2);
            if (yEntryMid != null && yTp1 != null) {
              const xMid = Math.min(plotW - 36 * dpr, xClosed + 38 * dpr);
              const xEnd = Math.min(plotW - 10 * dpr, xClosed + 92 * dpr);
              ctx.save();
              ctx.strokeStyle = '#009951';
              ctx.lineWidth = 2.4 * dpr;
              ctx.setLineDash([6 * dpr, 4 * dpr]);
              ctx.beginPath();
              ctx.moveTo(xClosed, yClosed);
              ctx.lineTo(xMid, yEntryMid);
              ctx.lineTo(xEnd, yTp1);
              ctx.stroke();
              ctx.fillStyle = '#009951';
              ctx.beginPath();
              ctx.arc(xEnd, yTp1, 4.5 * dpr, 0, Math.PI * 2);
              ctx.fill();
              ctx.restore();
            }
          }
        }

        // 5. Crisp Top Magic AI Watermark Banner
        ctx.save();
        ctx.fillStyle = targetState.isDark ? 'rgba(10,14,12,0.88)' : 'rgba(13,20,17,0.88)';
        ctx.fillRect(0, 0, tvCanvas.width, 26 * dpr);
        ctx.fillStyle = '#10B981';
        ctx.font = `700 ${Math.round(11 * dpr)}px "JetBrains Mono", "IBM Plex Sans Thai", sans-serif`;
        ctx.textBaseline = 'middle';
        const header = `✨ กราฟ Magic AI (แคปจริงจาก TradingView) · ${meta.symbol || ''} (${meta.tf || ''}) · แท่งปิด ${meta.closedTime || ''} · ใช้ได้ถึง ${meta.validUntil || ''}`;
        ctx.fillText(header, 10 * dpr, 13 * dpr);
        ctx.restore();

        return out.toDataURL('image/png');
      } catch (_) {
        return '';
      }
    },
    downloadDataUrl: function (dataUrl, filename) {
      if (!dataUrl) return;
      const a = document.createElement('a');
      a.href = dataUrl;
      a.download = filename || 'kairo-magic-plan.png';
      document.body.appendChild(a);
      a.click();
      document.body.removeChild(a);
    },
  };
})();

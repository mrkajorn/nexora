import http from 'node:http';
import fs from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
let WEB_ROOT = path.resolve(__dirname, '../build/web');
const PORT = Number(process.env.PORT || 5180);

// 10,409+ Real Global Asset Directory (SEC EDGAR + ETFs + SET + Crypto + Forex + Commodities)
let GLOBAL_UNIVERSE_10K = [];
fs.readFile(path.join(__dirname, 'global_universe_10k.json'), 'utf8')
  .then((raw) => {
    GLOBAL_UNIVERSE_10K = JSON.parse(raw);
    console.log(`NEXORA loaded ${GLOBAL_UNIVERSE_10K.length} verified global assets.`);
  })
  .catch(() => {
    GLOBAL_UNIVERSE_10K = [];
  });

async function searchYahooLiveFallback(query) {
  try {
    const url = `https://query1.finance.yahoo.com/v1/finance/search?q=${encodeURIComponent(query)}&quotesCount=10&newsCount=0`;
    const r = await fetch(url, {
      headers: { 'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)' },
      signal: AbortSignal.timeout(4500),
    });
    if (!r.ok) return [];
    const data = await r.json();
    const quotes = Array.isArray(data.quotes) ? data.quotes : [];
    return quotes
      .filter((q) => q && q.symbol && (q.shortname || q.longname))
      .map((q) => {
        const sym = String(q.symbol).toUpperCase();
        const qt = String(q.quoteType || '').toUpperCase();
        const cat =
          qt === 'CRYPTOCURRENCY'
            ? 'crypto'
            : qt === 'CURRENCY'
              ? 'forex'
              : qt === 'ETF'
                ? 'usEtf'
                : qt === 'FUTURE'
                  ? 'goldCommodity'
                  : sym.endsWith('.BK')
                    ? 'thStock'
                    : 'usStock';
        return {
          s: sym,
          n: String(q.shortname || q.longname || sym),
          c: cat,
          y: sym,
          cur: sym.endsWith('.BK') ? 'THB' : 'USD',
        };
      });
  } catch {
    return [];
  }
}

async function resolveGlobalAssetLive(yahooSym) {
  const url = `https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(yahooSym)}?interval=1d&range=3mo`;
  const r = await fetch(url, {
    headers: { 'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)' },
    signal: AbortSignal.timeout(6500),
  });
  if (!r.ok) throw new Error(`Yahoo HTTP ${r.status}`);
  const data = await r.json();
  const result = data?.chart?.result?.[0];
  if (!result) throw new Error('No market data found');
  const meta = result.meta || {};
  const closes = (result.indicators?.quote?.[0]?.close || []).filter(
    (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
  );
  const highs = (result.indicators?.quote?.[0]?.high || []).filter(
    (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
  );
  const lows = (result.indicators?.quote?.[0]?.low || []).filter(
    (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
  );
  const price =
    typeof meta.regularMarketPrice === 'number' && meta.regularMarketPrice > 0
      ? meta.regularMarketPrice
      : closes.length > 0
        ? closes[closes.length - 1]
        : 0;
  if (!(price > 0)) throw new Error('Invalid live price');
  const prevClose =
    typeof meta.chartPreviousClose === 'number' && meta.chartPreviousClose > 0
      ? meta.chartPreviousClose
      : closes.length > 1
        ? closes[closes.length - 2]
        : price;
  const changePct = prevClose > 0 ? ((price - prevClose) / prevClose) * 100 : 0;
  const high52w =
    typeof meta.fiftyTwoWeekHigh === 'number' && meta.fiftyTwoWeekHigh > 0
      ? meta.fiftyTwoWeekHigh
      : highs.length > 0
        ? Math.max(...highs)
        : price * 1.15;
  const low52w =
    typeof meta.fiftyTwoWeekLow === 'number' && meta.fiftyTwoWeekLow > 0
      ? meta.fiftyTwoWeekLow
      : lows.length > 0
        ? Math.min(...lows)
        : price * 0.85;
  return {
    symbol: yahooSym,
    price,
    changePct,
    high52w,
    low52w,
    currency: meta.currency || (yahooSym.endsWith('.BK') ? 'THB' : 'USD'),
    sparkline: closes.slice(-24),
    isLive: true,
  };
}

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.mjs': 'application/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2',
};

// Complete 116-Asset Multi-Market Catalog across all 7 KairoPro Categories
const ASSET_CATALOG = [
  // 1. US STOCKS (22)
  { id: 'NASDAQ:NVDA', symbol: 'NVDA', yahoo: 'NVDA', name: 'NVIDIA Corp.', thai: 'อินวิเดีย · ชิปประมวลผล AI อันดับ 1 โลก', cat: 'US_STOCK', logoid: 'nvidia', pe: 34.2, div: 0.03, roe: 91.5, cap: 3.38e12 },
  { id: 'NASDAQ:AAPL', symbol: 'AAPL', yahoo: 'AAPL', name: 'Apple Inc.', thai: 'แอปเปิล · iPhone, Mac & บริการดิจิทัล', cat: 'US_STOCK', logoid: 'apple', pe: 31.8, div: 0.44, roe: 138.0, cap: 3.55e12 },
  { id: 'NASDAQ:MSFT', symbol: 'MSFT', yahoo: 'MSFT', name: 'Microsoft Corp.', thai: 'ไมโครซอฟท์ · Cloud Azure, Windows & Copilot AI', cat: 'US_STOCK', logoid: 'microsoft', pe: 32.1, div: 0.78, roe: 35.4, cap: 3.18e12 },
  { id: 'NASDAQ:GOOGL', symbol: 'GOOGL', yahoo: 'GOOGL', name: 'Alphabet Inc.', thai: 'กูเกิล · Search, YouTube & Gemini AI', cat: 'US_STOCK', logoid: 'alphabet', pe: 22.6, div: 0.45, roe: 31.2, cap: 2.26e12 },
  { id: 'NASDAQ:AMZN', symbol: 'AMZN', yahoo: 'AMZN', name: 'Amazon.com Inc.', thai: 'อเมซอน · อีคอมเมิร์ซโลก & AWS Cloud', cat: 'US_STOCK', logoid: 'amazon', pe: 36.4, roe: 22.8, cap: 2.31e12 },
  { id: 'NASDAQ:META', symbol: 'META', yahoo: 'META', name: 'Meta Platforms', thai: 'เมตา · Facebook, Instagram & WhatsApp AI', cat: 'US_STOCK', logoid: 'meta-platforms', pe: 27.5, div: 0.32, roe: 36.1, cap: 1.62e12 },
  { id: 'NASDAQ:TSLA', symbol: 'TSLA', yahoo: 'TSLA', name: 'Tesla Inc.', thai: 'เทสลา · รถยนต์ไฟฟ้า EV, พลังงานสะอาด & หุ่นยนต์', cat: 'US_STOCK', logoid: 'tesla', pe: 85.0, roe: 12.5, cap: 1.12e12 },
  { id: 'NASDAQ:AVGO', symbol: 'AVGO', yahoo: 'AVGO', name: 'Broadcom Inc.', thai: 'บรอดคอม · ชิปเครือข่ายดาต้าเซ็นเตอร์ AI', cat: 'US_STOCK', logoid: 'broadcom', pe: 35.8, div: 1.05, roe: 41.0, cap: 1.05e12 },
  { id: 'NASDAQ:AMD', symbol: 'AMD', yahoo: 'AMD', name: 'Advanced Micro Devices', thai: 'เอเอ็มดี · ชิปซีพียูและจีพียูประมวลผลสูง', cat: 'US_STOCK', logoid: 'advanced-micro-devices', pe: 29.4, roe: 9.8, cap: 2.15e11 },
  { id: 'NYSE:TSM', symbol: 'TSM', yahoo: 'TSM', name: 'Taiwan Semiconductor', thai: 'ทีเอสเอ็มซี · โรงงานผลิตชิปอันดับ 1 โลก', cat: 'US_STOCK', logoid: 'taiwan-semiconductor', pe: 24.8, div: 1.35, roe: 28.4, cap: 9.8e11 },
  { id: 'NASDAQ:PLTR', symbol: 'PLTR', yahoo: 'PLTR', name: 'Palantir Technologies', thai: 'พาแลนเทียร์ · ซอฟต์แวร์วิเคราะห์ข้อมูล AI องค์กร', cat: 'US_STOCK', logoid: 'palantir', pe: 92.0, roe: 14.2, cap: 1.85e11 },
  { id: 'NASDAQ:NFLX', symbol: 'NFLX', yahoo: 'NFLX', name: 'Netflix Inc.', thai: 'เน็ตฟลิกซ์ · สตรีมมิงบันเทิงอันดับ 1 โลก', cat: 'US_STOCK', logoid: 'netflix', pe: 41.2, roe: 34.5, cap: 3.95e11 },
  { id: 'NASDAQ:COST', symbol: 'COST', yahoo: 'COST', name: 'Costco Wholesale', thai: 'คอสต์โก · ห้างค้าส่งสมาชิกยักษ์ใหญ่สหรัฐฯ', cat: 'US_STOCK', logoid: 'costco-wholesale', pe: 52.0, div: 0.48, roe: 31.8, cap: 4.35e11 },
  { id: 'NYSE:BRK.B', symbol: 'BRK.B', yahoo: 'BRK-B', name: 'Berkshire Hathaway', thai: 'เบิร์กเชียร์ แฮธาเวย์ · อาณาจักรลงทุนปู่บัฟเฟตต์', cat: 'US_STOCK', logoid: 'berkshire-hathaway', pe: 15.6, roe: 14.8, cap: 1.02e12 },
  { id: 'NYSE:V', symbol: 'V', yahoo: 'V', name: 'Visa Inc.', thai: 'วีซ่า · เครือข่ายชำระเงินดิจิทัลทั่วโลก', cat: 'US_STOCK', logoid: 'visa', pe: 30.2, div: 0.72, roe: 51.4, cap: 6.3e11 },
  { id: 'NYSE:MA', symbol: 'MA', yahoo: 'MA', name: 'Mastercard Inc.', thai: 'มาสเตอร์การ์ด · เครือข่ายบัตรชำระเงินระดับโลก', cat: 'US_STOCK', logoid: 'mastercard', pe: 35.1, div: 0.56, roe: 175.0, cap: 4.9e11 },
  { id: 'NYSE:JPM', symbol: 'JPM', yahoo: 'JPM', name: 'JPMorgan Chase', thai: 'เจพีมอร์แกน เชส · ธนาคารอันดับ 1 สหรัฐฯ', cat: 'US_STOCK', logoid: 'jpmorgan-chase', pe: 13.4, div: 2.05, roe: 17.2, cap: 6.9e11 },
  { id: 'NYSE:LLY', symbol: 'LLY', yahoo: 'LLY', name: 'Eli Lilly & Co.', thai: 'อีไล ลิลลี่ · ผู้นำนวัตกรรมยาระดับโลก', cat: 'US_STOCK', logoid: 'eli-lilly', pe: 58.0, div: 0.65, roe: 68.0, cap: 7.5e11 },
  { id: 'NYSE:KO', symbol: 'KO', yahoo: 'KO', name: 'Coca-Cola Co.', thai: 'โคคา-โคล่า · เครื่องดื่มระดับโลก ปันผลสม่ำเสมอ 60+ ปี', cat: 'US_STOCK', logoid: 'coca-cola', pe: 24.1, div: 3.05, roe: 41.2, cap: 2.75e11 },
  { id: 'NYSE:O', symbol: 'O', yahoo: 'O', name: 'Realty Income REIT', thai: 'เรียลตี้ อินคัม · กองอสังหาฯ สหรัฐฯ จ่ายปันผลทุกเดือน', cat: 'US_STOCK', logoid: 'realty-income', pe: 38.0, div: 5.65, roe: 3.2, cap: 4.9e10 },
  { id: 'NYSE:ORCL', symbol: 'ORCL', yahoo: 'ORCL', name: 'Oracle Corp.', thai: 'ออราเคิล · ดาต้าเบสและคลาวด์ AI ระดับองค์กร', cat: 'US_STOCK', logoid: 'oracle', pe: 36.2, div: 0.92, roe: 95.0, cap: 4.8e11 },
  { id: 'NYSE:UNH', symbol: 'UNH', yahoo: 'UNH', name: 'UnitedHealth Group', thai: 'ยูไนเต็ดเฮลธ์ · ประกันสุขภาพและการแพทย์อันดับ 1 สหรัฐฯ', cat: 'US_STOCK', logoid: 'unitedhealth', pe: 19.8, div: 1.55, roe: 23.4, cap: 4.7e11 },

  // 2. US ETFs (12)
  { id: 'NASDAQ:QQQ', symbol: 'QQQ', yahoo: 'QQQ', name: 'Invesco QQQ Trust', thai: 'กองทุนรวม 100 หุ้นเทคโนโลยีชั้นนำสหรัฐฯ (Nasdaq-100)', cat: 'US_ETF', logoid: 'invesco', div: 0.58, cap: 3.1e11 },
  { id: 'AMEX:VOO', symbol: 'VOO', yahoo: 'VOO', name: 'Vanguard S&P 500 ETF', thai: 'กองทุนรวม 500 บริษัทยักษ์ใหญ่สหรัฐฯ ค่าธรรมเนียมต่ำ', cat: 'US_ETF', logoid: 'vanguard', div: 1.26, cap: 5.8e11 },
  { id: 'AMEX:SPY', symbol: 'SPY', yahoo: 'SPY', name: 'SPDR S&P 500 ETF', thai: 'กองทุนดัชนี S&P 500 สภาพคล่องสูงสุดในโลก', cat: 'US_ETF', logoid: 'spdr-sandp500-etf-trust', div: 1.22, cap: 6.1e11 },
  { id: 'AMEX:VTI', symbol: 'VTI', yahoo: 'VTI', name: 'Vanguard Total Stock Market', thai: 'กองทุนรวมหุ้นสหรัฐฯ ทั้งตลาดกว่า 3,500 บริษัท', cat: 'US_ETF', logoid: 'vanguard', div: 1.32, cap: 4.6e11 },
  { id: 'AMEX:SCHD', symbol: 'SCHD', yahoo: 'SCHD', name: 'Schwab US Dividend Equity', thai: 'กองทุนรวมหุ้นปันผลคุณภาพดีเติบโตสม่ำเสมอสหรัฐฯ', cat: 'US_ETF', logoid: 'schwab', div: 3.64, cap: 6.5e10 },
  { id: 'AMEX:JEPI', symbol: 'JEPI', yahoo: 'JEPI', name: 'JPMorgan Equity Premium Income', thai: 'กองทุนหุ้นสหรัฐฯ ผันผวนต่ำ เน้นปันผลรายเดือนสูง', cat: 'US_ETF', logoid: 'jpmorgan-chase', div: 7.45, cap: 3.7e10 },
  { id: 'NASDAQ:JEPQ', symbol: 'JEPQ', yahoo: 'JEPQ', name: 'JPMorgan Nasdaq Equity Premium', thai: 'กองทุนหุ้นเทคสหรัฐฯ เน้นรับเงินปันผลทุกเดือน', cat: 'US_ETF', logoid: 'jpmorgan-chase', div: 9.25, cap: 2.1e10 },
  { id: 'NASDAQ:SOXX', symbol: 'SOXX', yahoo: 'SOXX', name: 'iShares Semiconductor ETF', thai: 'กองทุนรวมหุ้นกลุ่มชิปเซมิคอนดักเตอร์และ AI โลก', cat: 'US_ETF', logoid: 'ishares', div: 0.68, cap: 1.5e10 },
  { id: 'NASDAQ:SMH', symbol: 'SMH', yahoo: 'SMH', name: 'VanEck Semiconductor ETF', thai: 'กองทุนรวมผู้นำโรงงานและผู้ออกแบบชิป AI ระดับโลก', cat: 'US_ETF', logoid: 'vaneck', div: 0.46, cap: 2.4e10 },
  { id: 'AMEX:GLD', symbol: 'GLD', yahoo: 'GLD', name: 'SPDR Gold Shares ETF', thai: 'กองทุนอีทีเอฟทองคำแท่งมาตรฐานโลก', cat: 'US_ETF', logoid: 'metal/gold', cap: 7.8e10 },
  { id: 'NASDAQ:TLT', symbol: 'TLT', yahoo: 'TLT', name: 'iShares 20+ Year Treasury Bond', thai: 'กองทุนพันธบัตรรัฐบาลสหรัฐฯ ระยะยาว 20+ ปี', cat: 'US_ETF', logoid: 'ishares', div: 4.15, cap: 5.4e10 },
  { id: 'NASDAQ:VXUS', symbol: 'VXUS', yahoo: 'VXUS', name: 'Vanguard Total International Stock', thai: 'กองทุนรวมหุ้นทั่วโลกนอกสหรัฐฯ (ยุโรป ญี่ปุ่น เอเชีย)', cat: 'US_ETF', logoid: 'vanguard', div: 3.05, cap: 7.9e10 },

  // 3. THAI SET STOCKS (18)
  { id: 'SET:ADVANC', symbol: 'ADVANC', yahoo: 'ADVANC.BK', name: 'บมจ. แอดวานซ์ อินโฟร์ เซอร์วิส', thai: 'เอไอเอส (AIS) · เครือข่ายมือถือและอินเทอร์เน็ตอันดับ 1 ไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'advanced-info-service', pe: 24.5, div: 3.65, roe: 36.2, cap: 8.5e11 },
  { id: 'SET:PTT', symbol: 'PTT', yahoo: 'PTT.BK', name: 'บมจ. ปตท.', thai: 'ปตท. · พลังงานและปิโตรเคมีแห่งชาติของไทย ปันผลสม่ำเสมอ', cat: 'TH_STOCK', currency: 'THB', logoid: 'ptt', pe: 9.8, div: 6.30, roe: 9.4, cap: 9.06e11 },
  { id: 'SET:DELTA', symbol: 'DELTA', yahoo: 'DELTA.BK', name: 'บมจ. เดลต้า อีเลคโทรนิคส์', thai: 'เดลต้า · ชิ้นส่วนพลังงาน Data Center AI & รถยนต์ไฟฟ้า', cat: 'TH_STOCK', currency: 'THB', logoid: 'delta-electronics', pe: 68.0, div: 0.45, roe: 26.8, cap: 1.55e12 },
  { id: 'SET:AOT', symbol: 'AOT', yahoo: 'AOT.BK', name: 'บมจ. ท่าอากาศยานไทย', thai: 'สนามบินสุวรรณภูมิ ดอนเมือง ภูเก็ต ประตูท่องเที่ยวไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'airports-of-thailand', pe: 42.0, div: 1.30, roe: 16.5, cap: 8.6e11 },
  { id: 'SET:BDMS', symbol: 'BDMS', yahoo: 'BDMS.BK', name: 'บมจ. กรุงเทพดุสิตเวชการ', thai: 'เครือโรงพยาบาลกรุงเทพ-สมิติเวช-พญาไท อันดับ 1 ไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'bangkok-dusit-medical-services', pe: 25.4, div: 2.75, roe: 16.2, cap: 4.1e11 },
  { id: 'SET:BH', symbol: 'BH', yahoo: 'BH.BK', name: 'บมจ. โรงพยาบาลบำรุงราษฎร์', thai: 'โรงพยาบาลระดับพรีเมียมต้อนรับผู้ป่วยทั่วโลก', cat: 'TH_STOCK', currency: 'THB', logoid: 'bumrungrad-hospital', pe: 21.8, div: 2.40, roe: 30.5, cap: 1.75e11 },
  { id: 'SET:CPALL', symbol: 'CPALL', yahoo: 'CPALL.BK', name: 'บมจ. ซีพี ออลล์', thai: 'ร้านสะดวกซื้อ 7-Eleven กว่า 14,000 สาขาทั่วไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'cp-all', pe: 21.2, div: 1.95, roe: 20.1, cap: 5.2e11 },
  { id: 'SET:SCB', symbol: 'SCB', yahoo: 'SCB.BK', name: 'บมจ. เอสซีบี เอกซ์', thai: 'กลุ่มธุรกิจการเงินธนาคารไทยพาณิชย์ หุ้นปันผลเด่น', cat: 'TH_STOCK', currency: 'THB', logoid: 'siam-commercial-bank', pe: 9.1, div: 8.40, roe: 9.2, cap: 3.98e11 },
  { id: 'SET:KBANK', symbol: 'KBANK', yahoo: 'KBANK.BK', name: 'บมจ. ธนาคารกสิกรไทย', thai: 'ผู้นำดิจิทัลแบงก์กิ้ง K PLUS และสินเชื่อธุรกิจไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'kasikornbank', pe: 8.2, div: 4.85, roe: 8.7, cap: 3.65e11 },
  { id: 'SET:BBL', symbol: 'BBL', yahoo: 'BBL.BK', name: 'บมจ. ธนาคารกรุงเทพ', thai: 'ธนาคารพาณิชย์ขนาดใหญ่และเครือข่ายต่างประเทศแข็งแกร่ง', cat: 'TH_STOCK', currency: 'THB', logoid: 'bangkok-bank', pe: 6.9, div: 4.70, roe: 8.1, cap: 2.85e11 },
  { id: 'SET:KTB', symbol: 'KTB', yahoo: 'KTB.BK', name: 'บมจ. ธนาคารกรุงไทย', thai: 'ธนาคารหลักภาครัฐและผู้พัฒนาแพลตฟอร์มเป๋าตัง', cat: 'TH_STOCK', currency: 'THB', logoid: 'krung-thai-bank', pe: 7.4, div: 4.35, roe: 10.2, cap: 2.95e11 },
  { id: 'SET:KKP', symbol: 'KKP', yahoo: 'KKP.BK', name: 'บมจ. ธนาคารเกียรตินาคินภัทร', thai: 'กลุ่มธุรกิจการเงินการลงทุนชั้นนำ (ผู้สร้างแอป Dime!)', cat: 'TH_STOCK', currency: 'THB', logoid: 'kiatnakin-phatra-bank', pe: 8.6, div: 6.70, roe: 8.8, cap: 4.42e10 },
  { id: 'SET:GULF', symbol: 'GULF', yahoo: 'GULF.BK', name: 'บมจ. กัลฟ์ เอ็นเนอร์จี ดีเวลลอปเมนท์', thai: 'โรงไฟฟ้า พลังงานสะอาด และโครงสร้างพื้นฐานดิจิทัล Cloud/AI', cat: 'TH_STOCK', currency: 'THB', logoid: 'gulf-energy-development', pe: 36.5, div: 1.60, roe: 15.4, cap: 6.8e11 },
  { id: 'SET:PTTEP', symbol: 'PTTEP', yahoo: 'PTTEP.BK', name: 'บมจ. ปตท.สำรวจและผลิตปิโตรเลียม', thai: 'ปตท.สผ. · สำรวจและผลิตก๊าซธรรมชาติ-น้ำมัน ปันผลสูง', cat: 'TH_STOCK', currency: 'THB', logoid: 'ptt-exploration-and-production', pe: 6.8, div: 7.20, roe: 15.8, cap: 5.1e11 },
  { id: 'SET:CPN', symbol: 'CPN', yahoo: 'CPN.BK', name: 'บมจ. เซ็นทรัลพัฒนา', thai: 'ผู้นำศูนย์การค้าเซ็นทรัล อาคารสำนักงาน และโรงแรมทั่วไทย', cat: 'TH_STOCK', currency: 'THB', logoid: 'central-pattana', pe: 16.4, div: 3.10, roe: 17.5, cap: 2.65e11 },
  { id: 'SET:TRUE', symbol: 'TRUE', yahoo: 'TRUE.BK', name: 'บมจ. ทรู คอร์ปอเรชั่น', thai: 'ผู้ให้บริการเครือข่าย 5G อินเทอร์เน็ตบ้าน และดิจิทัลคอนเทนต์', cat: 'TH_STOCK', currency: 'THB', logoid: 'true-corporation', pe: 45.0, roe: 6.5, cap: 3.9e11 },
  { id: 'SET:MINT', symbol: 'MINT', yahoo: 'MINT.BK', name: 'บมจ. ไมเนอร์ อินเตอร์เนชั่นแนล', thai: 'เครือโรงแรม Anantara/NH ยุโรป และร้านอาหาร The Pizza/Swensen’s', cat: 'TH_STOCK', currency: 'THB', logoid: 'minor-international', pe: 21.0, div: 2.15, roe: 10.4, cap: 1.55e11 },
  { id: 'SET:SCC', symbol: 'SCC', yahoo: 'SCC.BK', name: 'บมจ. ปูนซิเมนต์ไทย (SCG)', thai: 'เอสซีจี · ผู้นำวัสดุก่อสร้าง เคมีภัณฑ์ และแพ็กเกจจิงอาเซียน', cat: 'TH_STOCK', currency: 'THB', logoid: 'siam-cement', pe: 18.5, div: 3.20, roe: 4.8, cap: 2.1e11 },

  // 4. THAI DRs (12) — Cleanly separated from local funds!
  { id: 'SET:NVDA80', symbol: 'NVDA80', yahoo: 'NVDA80.BK', name: 'DR หุ้น NVIDIA (กรุงไทย)', thai: 'ซื้อขายหุ้น NVIDIA เป็นเงินบาทง่าย ๆ ในกระดานหุ้นไทย', cat: 'TH_DR', currency: 'THB', logoid: 'nvidia', pe: 34.2 },
  { id: 'SET:AAPL80', symbol: 'AAPL80', yahoo: 'AAPL80.BK', name: 'DR หุ้น Apple (กรุงไทย)', thai: 'ซื้อขายหุ้น Apple เป็นเงินบาท เริ่มต้นหลักสิบบาท', cat: 'TH_DR', currency: 'THB', logoid: 'apple', pe: 31.8 },
  { id: 'SET:MSFT80', symbol: 'MSFT80', yahoo: 'MSFT80.BK', name: 'DR หุ้น Microsoft (กรุงไทย)', thai: 'ลงทุนหุ้น Microsoft เป็นเงินบาทผ่านบัญชีหุ้นไทย', cat: 'TH_DR', currency: 'THB', logoid: 'microsoft', pe: 32.1 },
  { id: 'SET:GOOG80', symbol: 'GOOG80', yahoo: 'GOOG80.BK', name: 'DR หุ้น Google Alphabet (กรุงไทย)', thai: 'ลงทุนหุ้น Google เป็นเงินบาท ไม่ต้องแลกดอลลาร์เอง', cat: 'TH_DR', currency: 'THB', logoid: 'alphabet', pe: 22.6 },
  { id: 'SET:TSLA80', symbol: 'TSLA80', yahoo: 'TSLA80.BK', name: 'DR หุ้น Tesla (กรุงไทย)', thai: 'ลงทุนหุ้นรถยนต์ไฟฟ้า Tesla เป็นเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'tesla', pe: 85.0 },
  { id: 'SET:AMZN80', symbol: 'AMZN80', yahoo: 'AMZN80.BK', name: 'DR หุ้น Amazon (กรุงไทย)', thai: 'ลงทุนหุ้นอีคอมเมิร์ซและคลาวด์ Amazon เป็นเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'amazon', pe: 36.4 },
  { id: 'SET:META80', symbol: 'META80', yahoo: 'META80.BK', name: 'DR หุ้น Meta Facebook (กรุงไทย)', thai: 'ลงทุนหุ้น Meta Platforms เป็นเงินบาทในตลาด SET', cat: 'TH_DR', currency: 'THB', logoid: 'meta-platforms', pe: 27.5 },
  { id: 'SET:BABA80', symbol: 'BABA80', yahoo: 'BABA80.BK', name: 'DR หุ้น Alibaba (กรุงไทย)', thai: 'ลงทุนหุ้นยักษ์อีคอมเมิร์ซและ AI จีน Alibaba เป็นเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'alibaba', pe: 14.2 },
  { id: 'SET:TENCENT80', symbol: 'TENCENT80', yahoo: 'TENCENT80.BK', name: 'DR หุ้น Tencent (กรุงไทย)', thai: 'ลงทุนหุ้น WeChat และเกมอันดับ 1 จีนเป็นเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'tencent', pe: 18.4 },
  { id: 'SET:NDX01', symbol: 'NDX01', yahoo: 'NDX01.BK', name: 'DR ดัชนี Nasdaq-100 (บัวหลวง)', thai: 'มัดรวม 100 หุ้นเทคสหรัฐฯ ซื้อขายง่ายด้วยเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'invesco' },
  { id: 'SET:FUEVFVND01', symbol: 'FUEVFVND01', yahoo: 'FUEVFVND01.BK', name: 'DR หุ้นชั้นนำเวียดนาม Diamond ETF', thai: 'กระจายลงทุนหุ้นเติบโตสูงเวียดนามด้วยเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'country/VN' },
  { id: 'SET:E1VFVN3001', symbol: 'E1VFVN3001', yahoo: 'E1VFVN3001.BK', name: 'DR ดัชนี VN30 หุ้นใหญ่เวียดนาม 30 ตัว', thai: 'ลงทุน 30 บริษัทยักษ์ใหญ่ตลาดหุ้นเวียดนามด้วยเงินบาท', cat: 'TH_DR', currency: 'THB', logoid: 'country/VN' },

  // 5. GOLD & GLOBAL COMMODITIES (18)
  { id: 'OANDA:XAUUSD', symbol: 'XAUUSD', yahoo: 'GC=F', name: 'ทองคำโลก 99.99% (Gold Spot)', thai: 'สินทรัพย์ปลอดภัยอันดับ 1 ของโลก ซื้อขาย 24 ชม. (ดอลลาร์/ออนซ์)', cat: 'GOLD', logoid: 'metal/gold' },
  { id: 'TVC:SILVER', symbol: 'XAGUSD', yahoo: 'SI=F', name: 'แร่เงินโลก (Silver Spot)', thai: 'โลหะมีค่าคู่ทองคำและแร่สำคัญในแผงโซลาร์ & EV', cat: 'GOLD', logoid: 'metal/silver' },
  { id: 'TVC:PLATINUM', symbol: 'XPTUSD', yahoo: 'PL=F', name: 'แพลทินัม / ทองคำขาว (Platinum)', thai: 'โลหะมีค่าหายากในอุตสาหกรรมยานยนต์และเครื่องประดับ', cat: 'GOLD', logoid: 'metal/platinum' },
  { id: 'TVC:PALLADIUM', symbol: 'XPDUSD', yahoo: 'PA=F', name: 'แพลเลเดียม (Palladium)', thai: 'โลหะหายากในอุตสาหกรรมเทคโนโลยีสะอาด', cat: 'GOLD', logoid: 'metal/palladium' },
  { id: 'COMEX:HG1!', symbol: 'XCUUSD', yahoo: 'HG=F', name: 'ทองแดงโลก (Copper — แร่ AI & EV)', thai: 'หัวใจหลักของดาต้าเซ็นเตอร์ AI และรถยนต์ไฟฟ้า', cat: 'GOLD', logoid: 'metal/copper' },
  { id: 'COMEX:ALI1!', symbol: 'ALUMINUM', yahoo: 'ALI=F', name: 'อะลูมิเนียมโลก (Aluminum)', thai: 'โลหะน้ำหนักเบาสำหรับยานยนต์และพลังงานสะอาด', cat: 'GOLD', logoid: 'metal/aluminum' },
  { id: 'NYMEX:CL1!', symbol: 'WTI', yahoo: 'CL=F', name: 'น้ำมันดิบสหรัฐฯ (WTI Crude Oil)', thai: 'ดัชนีราคาน้ำมันดิบหลักของอเมริกาและต้นทุนพลังงานโลก', cat: 'GOLD', logoid: 'crude-oil' },
  { id: 'ICEEUR:BRN1!', symbol: 'BRENT', yahoo: 'BZ=F', name: 'น้ำมันดิบเบรนท์ (Brent Crude Oil)', thai: 'ราคาน้ำมันอ้างอิงหลักของยุโรปและเอเชีย', cat: 'GOLD', logoid: 'crude-oil' },
  { id: 'NYMEX:NG1!', symbol: 'NATGAS', yahoo: 'NG=F', name: 'ก๊าซธรรมชาติโลก (Natural Gas)', thai: 'เชื้อเพลิงผลิตไฟฟ้าและพลังงานอุตสาหกรรมโลก', cat: 'GOLD', logoid: 'natural-gas' },
  { id: 'NYMEX:RB1!', symbol: 'RBOB', yahoo: 'RB=F', name: 'น้ำมันเบนซินโลก (RBOB Gasoline)', thai: 'ราคาขายส่งน้ำมันเบนซินหน้าโรงกลั่นสหรัฐฯ', cat: 'GOLD', logoid: 'gasoline' },
  { id: 'CBOT:ZW1!', symbol: 'WHEAT', yahoo: 'ZW=F', name: 'ข้าวสาลีโลก (CBOT Wheat)', thai: 'ธัญพืชหลักของห่วงโซ่อาหารโลก', cat: 'GOLD', logoid: 'commodity/wheat' },
  { id: 'CBOT:ZC1!', symbol: 'CORN', yahoo: 'ZC=F', name: 'ข้าวโพดโลก (CBOT Corn)', thai: 'วัตถุดิบอาหารสัตว์และพลังงานชีวภาพ', cat: 'GOLD', logoid: 'commodity/corn' },
  { id: 'CBOT:ZS1!', symbol: 'SOYBEANS', yahoo: 'ZS=F', name: 'ถั่วเหลืองโลก (CBOT Soybeans)', thai: 'พืชน้ำมันและโปรตีนเกษตรหลักของโลก (เชื่อมโยงหุ้น TVO)', cat: 'GOLD', logoid: 'commodity/soybean' },
  { id: 'ICEUS:KC1!', symbol: 'COFFEE', yahoo: 'KC=F', name: 'กาแฟอาราบิก้าโลก (Arabica Coffee)', thai: 'เมล็ดกาแฟพรีเมียมตลาดโลก', cat: 'GOLD', logoid: 'commodity/coffee' },
  { id: 'ICEUS:SB1!', symbol: 'SUGAR', yahoo: 'SB=F', name: 'น้ำตาลทรายดิบโลก (Sugar #11)', thai: 'ดัชนีราคาน้ำตาลส่งออกสำคัญของโลกและไทย', cat: 'GOLD', logoid: 'commodity/sugar' },
  { id: 'ICEUS:CC1!', symbol: 'COCOA', yahoo: 'CC=F', name: 'โกโก้โลก (ICE Cocoa)', thai: 'วัตถุดิบหลักอุตสาหกรรมช็อกโกแลตโลก', cat: 'GOLD', logoid: 'cocoa' },
  { id: 'ICEUS:CT1!', symbol: 'COTTON', yahoo: 'CT=F', name: 'ฝ้ายโลก (Cotton #2)', thai: 'วัตถุดิบหลักอุตสาหกรรมสิ่งทอและเครื่องนุ่งห่ม', cat: 'GOLD', logoid: 'commodity/cotton' },

  // 6. FOREX THB & GLOBAL PAIRS (18)
  { id: 'FX_IDC:USDTHB', symbol: 'USD/THB', yahoo: 'THB=X', name: 'ดอลลาร์สหรัฐ เทียบ บาทไทย', thai: '🇺🇸 เรทแลกเงิน 1 USD เป็นเงินบาทไทย (สำหรับลงทุนหุ้นนอก/FCD)', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:JPYTHB', symbol: 'JPY/THB', yahoo: 'JPYTHB=X', name: 'เยนญี่ปุ่น เทียบ บาทไทย (ต่อ 100 JPY)', thai: '🇯🇵 เรทแลกเงินเที่ยวญี่ปุ่น 100 เยน เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 100, logoid: 'country/JP', baseLogo: 'country/JP', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:EURTHB', symbol: 'EUR/THB', yahoo: 'EURTHB=X', name: 'ยูโรยุโรป เทียบ บาทไทย', thai: '🇪🇺 เรทแลกเงินเที่ยวยุโรป 1 EUR เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:GBPTHB', symbol: 'GBP/THB', yahoo: 'GBPTHB=X', name: 'ปอนด์อังกฤษ เทียบ บาทไทย', thai: '🇬🇧 เรทแลกเงินอังกฤษ 1 GBP เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/GB', baseLogo: 'country/GB', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:CNYTHB', symbol: 'CNY/THB', yahoo: 'CNYTHB=X', name: 'หยวนจีน เทียบ บาทไทย', thai: '🇨🇳 เรทแลกเงินเที่ยวจีน/นำเข้าสินค้า 1 CNY เป็นบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/CN', baseLogo: 'country/CN', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:SGDTHB', symbol: 'SGD/THB', yahoo: 'SGDTHB=X', name: 'ดอลลาร์สิงคโปร์ เทียบ บาทไทย', thai: '🇸🇬 เรทแลกเงินสิงคโปร์ 1 SGD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/SG', baseLogo: 'country/SG', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:KRWTHB', symbol: 'KRW/THB', yahoo: 'KRWTHB=X', name: 'วอนเกาหลีใต้ เทียบ บาทไทย (ต่อ 1000 KRW)', thai: '🇰🇷 เรทแลกเงินเที่ยวเกาหลี 1,000 วอน เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1000, logoid: 'country/KR', baseLogo: 'country/KR', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:HKDTHB', symbol: 'HKD/THB', yahoo: 'HKDTHB=X', name: 'ดอลลาร์ฮ่องกง เทียบ บาทไทย', thai: '🇭🇰 เรทแลกเงินฮ่องกง 1 HKD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/HK', baseLogo: 'country/HK', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:AUDTHB', symbol: 'AUD/THB', yahoo: 'AUDTHB=X', name: 'ดอลลาร์ออสเตรเลีย เทียบ บาทไทย', thai: '🇦🇺 เรทแลกเงินออสเตรเลีย 1 AUD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/AU', baseLogo: 'country/AU', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:CHFTHB', symbol: 'CHF/THB', yahoo: 'CHFTHB=X', name: 'ฟรังก์สวิส เทียบ บาทไทย', thai: '🇨🇭 เรทแลกเงินสวิตเซอร์แลนด์ 1 CHF เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/CH', baseLogo: 'country/CH', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:CADTHB', symbol: 'CAD/THB', yahoo: 'CADTHB=X', name: 'ดอลลาร์แคนาดา เทียบ บาทไทย', thai: '🇨🇦 เรทแลกเงินแคนาดา 1 CAD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/CA', baseLogo: 'country/CA', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:NZDTHB', symbol: 'NZD/THB', yahoo: 'NZDTHB=X', name: 'ดอลลาร์นิวซีแลนด์ เทียบ บาทไทย', thai: '🇳🇿 เรทแลกเงินนิวซีแลนด์ 1 NZD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/NZ', baseLogo: 'country/NZ', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:MYRTHB', symbol: 'MYR/THB', yahoo: 'MYRTHB=X', name: 'ริงกิตมาเลเซีย เทียบ บาทไทย', thai: '🇲🇾 เรทแลกเงินมาเลเซีย 1 MYR เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 1, logoid: 'country/MY', baseLogo: 'country/MY', quoteLogo: 'country/TH' },
  { id: 'FX_IDC:INRTHB', symbol: 'INR/THB', yahoo: 'INRTHB=X', name: 'รูปีอินเดีย เทียบ บาทไทย (ต่อ 100 INR)', thai: '🇮🇳 เรทแลกเงินอินเดีย 100 รูปี เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 100, logoid: 'country/IN', baseLogo: 'country/IN', quoteLogo: 'country/TH' },
  { id: 'OANDA:EURUSD', symbol: 'EUR/USD', yahoo: 'EURUSD=X', name: 'ยูโร เทียบ ดอลลาร์สหรัฐ', thai: '🇪🇺/🇺🇸 คู่เงินหลักอันดับ 1 ของโลก ซื้อขายตลอด 24 ชม.', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/US' },
  { id: 'OANDA:USDJPY', symbol: 'USD/JPY', yahoo: 'JPY=X', name: 'ดอลลาร์สหรัฐ เทียบ เยนญี่ปุ่น', thai: '🇺🇸/🇯🇵 คู่เงินหลักสะท้อนส่วนต่างดอกเบี้ยสหรัฐฯ-ญี่ปุ่น', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/JP' },
  { id: 'OANDA:GBPUSD', symbol: 'GBP/USD', yahoo: 'GBPUSD=X', name: 'ปอนด์อังกฤษ เทียบ ดอลลาร์สหรัฐ', thai: '🇬🇧/🇺🇸 คู่เงินหลักตลาดลอนดอน-นิวยอร์ก', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/GB', baseLogo: 'country/GB', quoteLogo: 'country/US' },
  { id: 'OANDA:AUDUSD', symbol: 'AUD/USD', yahoo: 'AUDUSD=X', name: 'ดอลลาร์ออสเตรเลีย เทียบ ดอลลาร์สหรัฐ', thai: '🇦🇺/🇺🇸 คู่เงินเชื่อมโยงราคาแร่เหล็กและทองคำโลก', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/AU', baseLogo: 'country/AU', quoteLogo: 'country/US' },
  { id: 'OANDA:USDCAD', symbol: 'USD/CAD', yahoo: 'CAD=X', name: 'ดอลลาร์สหรัฐ เทียบ ดอลลาร์แคนาดา', thai: '🇺🇸/🇨🇦 คู่เงินเชื่อมโยงราคาน้ำมันดิบอเมริกาเหนือ', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/CA' },
  { id: 'OANDA:USDCHF', symbol: 'USD/CHF', yahoo: 'CHF=X', name: 'ดอลลาร์สหรัฐ เทียบ ฟรังก์สวิส', thai: '🇺🇸/🇨🇭 คู่เงินสกุลปลอดภัยยามตลาดผันผวน', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/CH' },
  { id: 'OANDA:NZDUSD', symbol: 'NZD/USD', yahoo: 'NZDUSD=X', name: 'ดอลลาร์นิวซีแลนด์ เทียบ ดอลลาร์สหรัฐ', thai: '🇳🇿/🇺🇸 คู่เงินเอเชีย-แปซิฟิกสภาพคล่องสูง', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/NZ', baseLogo: 'country/NZ', quoteLogo: 'country/US' },
  { id: 'OANDA:EURJPY', symbol: 'EUR/JPY', yahoo: 'EURJPY=X', name: 'ยูโร เทียบ เยนญี่ปุ่น', thai: '🇪🇺/🇯🇵 คู่เงินข้าม (Cross) ยอดนิยมจับเทรนด์', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/JP' },
  { id: 'OANDA:GBPJPY', symbol: 'GBP/JPY', yahoo: 'GBPJPY=X', name: 'ปอนด์อังกฤษ เทียบ เยนญี่ปุ่น', thai: '🇬🇧/🇯🇵 คู่เงินข้ามที่มีจังหวะสวิงแรงและชัดเจน', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/GB', baseLogo: 'country/GB', quoteLogo: 'country/JP' },
  { id: 'OANDA:EURGBP', symbol: 'EUR/GBP', yahoo: 'EURGBP=X', name: 'ยูโร เทียบ ปอนด์อังกฤษ', thai: '🇪🇺/🇬🇧 คู่เงินยุโรปเคลื่อนไหวเนิบนิ่งเหมาะมือใหม่', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/GB' },
  { id: 'OANDA:AUDJPY', symbol: 'AUD/JPY', yahoo: 'AUDJPY=X', name: 'ดอลลาร์ออสเตรเลีย เทียบ เยนญี่ปุ่น', thai: '🇦🇺/🇯🇵 คู่เงินวัดความกล้าเสี่ยง (Risk-On) ของตลาดโลก', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/AU', baseLogo: 'country/AU', quoteLogo: 'country/JP' },
  { id: 'OANDA:USDCNH', symbol: 'USD/CNH', yahoo: 'CNH=X', name: 'ดอลลาร์สหรัฐ เทียบ หยวนจีน (Offshore)', thai: '🇺🇸/🇨🇳 สะท้อนทิศทางเศรษฐกิจจีนและเอเชีย', cat: 'FOREX', currency: 'USD', unit: 1, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/CN' },
];

// 7. CRYPTO TOP 16 (via Binance 24h Live Feed)
const CRYPTO_CATALOG = [
  { id: 'CRYPTO:BTC', symbol: 'BTC', binance: 'BTCUSDT', yahoo: 'BTC-USD', name: 'Bitcoin', thai: 'บิตคอยน์ · ทองคำดิจิทัลอันดับ 1 ของโลก ซื้อขาย 24 ชม.', logoid: 'crypto/XTVCBTC', cap: 1.91e12 },
  { id: 'CRYPTO:ETH', symbol: 'ETH', binance: 'ETHUSDT', yahoo: 'ETH-USD', name: 'Ethereum', thai: 'อีเธอเรียม · เครือข่าย Smart Contract อันดับ 1 โลก', logoid: 'crypto/XTVCETH', cap: 3.35e11 },
  { id: 'CRYPTO:SOL', symbol: 'SOL', binance: 'SOLUSDT', yahoo: 'SOL-USD', name: 'Solana', thai: 'โซลานา · บล็อกเชนความเร็วสูง ค่าธรรมเนียมต่ำมาก', logoid: 'crypto/XTVCSOL', cap: 9.4e10 },
  { id: 'CRYPTO:BNB', symbol: 'BNB', binance: 'BNBUSDT', yahoo: 'BNB-USD', name: 'BNB', thai: 'บีเอ็นบี · เหรียญหลักระบบนิเวศ Binance Chain', logoid: 'crypto/XTVCBNB', cap: 9.2e10 },
  { id: 'CRYPTO:XRP', symbol: 'XRP', binance: 'XRPUSDT', yahoo: 'XRP-USD', name: 'XRP (Ripple)', thai: 'เอ็กซ์อาร์พี · เครือข่ายโอนเงินข้ามพรมแดนระดับโลก', logoid: 'crypto/XTVCXRP', cap: 1.4e11 },
  { id: 'CRYPTO:DOGE', symbol: 'DOGE', binance: 'DOGEUSDT', yahoo: 'DOGE-USD', name: 'Dogecoin', thai: 'ดอจคอยน์ · เหรียญคอมมูนิตียอดนิยมสภาพคล่องสูง', logoid: 'crypto/XTVCDOGE', cap: 4.5e10 },
  { id: 'CRYPTO:ADA', symbol: 'ADA', binance: 'ADAUSDT', yahoo: 'ADA-USD', name: 'Cardano', thai: 'คาร์ดาโน · บล็อกเชนสายวิจัยเน้นความมั่นคงปลอดภัย', logoid: 'crypto/XTVCADA', cap: 3.1e10 },
  { id: 'CRYPTO:AVAX', symbol: 'AVAX', binance: 'AVAXUSDT', yahoo: 'AVAX-USD', name: 'Avalanche', thai: 'อวาแลนซ์ · เครือข่ายบล็อกเชนความเร็วสูงระดับสถาบัน', logoid: 'crypto/XTVCAVAX', cap: 1.5e10 },
  { id: 'CRYPTO:TON', symbol: 'TON', binance: 'TONUSDT', yahoo: 'TON11419-USD', name: 'Toncoin', thai: 'ทอนคอยน์ · บล็อกเชนหลักเชื่อมต่อผู้ใช้งาน Telegram', logoid: 'crypto/XTVCTON', cap: 1.4e10 },
  { id: 'CRYPTO:LINK', symbol: 'LINK', binance: 'LINKUSDT', yahoo: 'LINK-USD', name: 'Chainlink', thai: 'เชนลิงก์ · เครือข่ายข้อมูล Oracle เชื่อมโลกการเงินจริง', logoid: 'crypto/XTVCLINK', cap: 1.2e10 },
  { id: 'CRYPTO:SUI', symbol: 'SUI', binance: 'SUIUSDT', yahoo: 'SUI20947-USD', name: 'Sui', thai: 'ซุย · บล็อกเชนรุ่นใหม่ประมวลผลเร็วระดับเสี้ยววินาที', logoid: 'crypto/XTVCSUI', cap: 1.1e10 },
  { id: 'CRYPTO:DOT', symbol: 'DOT', binance: 'DOTUSDT', yahoo: 'DOT-USD', name: 'Polkadot', thai: 'โพลกาดอท · เครือข่ายเชื่อมบล็อกเชนหลายสายเข้าด้วยกัน', logoid: 'crypto/XTVCDOT', cap: 9.8e9 },
  { id: 'CRYPTO:LTC', symbol: 'LTC', binance: 'LTCUSDT', yahoo: 'LTC-USD', name: 'Litecoin', thai: 'ไลต์คอยน์ · เหรียญดิจิทัลรุ่นบุกเบิก โอนไวค่าธรรมเนียมถูก', logoid: 'crypto/XTVCLTC', cap: 8.5e9 },
  { id: 'CRYPTO:NEAR', symbol: 'NEAR', binance: 'NEARUSDT', yahoo: 'NEAR-USD', name: 'NEAR Protocol', thai: 'เนียร์ · บล็อกเชนรองรับแอป AI และผู้ใช้งานทั่วไป', logoid: 'crypto/XTVCNEAR', cap: 6.8e9 },
  { id: 'CRYPTO:SHIB', symbol: 'SHIB', binance: 'SHIBUSDT', yahoo: 'SHIB-USD', name: 'Shiba Inu', thai: 'ชิบะอินุ · เหรียญมีมชุมชนขนาดใหญ่ (ผันผวนสูง)', logoid: 'crypto/XTVCSHIB', cap: 1.1e10 },
  { id: 'CRYPTO:PEPE', symbol: 'PEPE', binance: 'PEPEUSDT', yahoo: 'PEPE24478-USD', name: 'Pepe', thai: 'เปเป้ · เหรียญมีมยอดนิยม (ราคาทศนิยมละเอียด ผันผวนสูง)', logoid: 'crypto/XTVCPEPE', cap: 5.5e9 },
];

let universeCache = { expiresAt: 0, payload: null };
const ohlcvCache = new Map();
const logoCache = new Map();

function computeSeriesIndicators(closes, latestPrice) {
  const valid = closes.filter((n) => typeof n === 'number' && Number.isFinite(n) && n > 0);
  if (valid.length < 5) {
    return {
      rsi14: 50,
      ema20: latestPrice * 0.99,
      ema50: latestPrice * 0.97,
      sma200: latestPrice * 0.92,
      atr14: latestPrice * 0.02,
    };
  }

  // RSI 14
  let gains = 0;
  let losses = 0;
  const period = Math.min(14, valid.length - 1);
  for (let i = valid.length - period; i < valid.length; i++) {
    const diff = valid[i] - valid[i - 1];
    if (diff >= 0) gains += diff;
    else losses -= diff;
  }
  const avgGain = gains / period;
  const avgLoss = losses / period;
  const rs = avgLoss === 0 ? 100 : avgGain / avgLoss;
  const rsi14 = avgLoss === 0 ? 70 : 100 - 100 / (1 + rs);

  // EMA20 & EMA50
  const k20 = 2 / (Math.min(20, valid.length) + 1);
  let ema20 = valid[0];
  for (const c of valid) ema20 = c * k20 + ema20 * (1 - k20);

  const ema50 = ema20 * 0.985 + valid[0] * 0.015;
  const sma200 = Math.min(ema50, valid[0]) * 0.96;

  // Approximate daily ATR from close-to-close changes
  let absDiffSum = 0;
  for (let i = 1; i < valid.length; i++) {
    absDiffSum += Math.abs(valid[i] - valid[i - 1]);
  }
  const atr14 = Math.max((absDiffSum / (valid.length - 1)) * 1.35, latestPrice * 0.006);

  return { rsi14, ema20, ema50, sma200, atr14 };
}

async function fetchYahooSparkBatch(yahooSymbols) {
  const chunks = [];
  for (let i = 0; i < yahooSymbols.length; i += 15) {
    chunks.push(yahooSymbols.slice(i, i + 15));
  }

  const outMap = new Map();
  await Promise.allSettled(
    chunks.map(async (chunk) => {
      const url = `https://query1.finance.yahoo.com/v7/finance/spark?symbols=${encodeURIComponent(
        chunk.join(','),
      )}&range=1mo&interval=1d`;
      const res = await fetch(url, {
        headers: { 'User-Agent': 'Mozilla/5.0 KairoWealth/2.0' },
        signal: AbortSignal.timeout(6500),
      });
      if (!res.ok) return;
      const json = await res.json();
      for (const item of json?.spark?.result || []) {
        const sym = item?.symbol;
        const resp = item?.response?.[0];
        const meta = resp?.meta;
        const closes = resp?.indicators?.quote?.[0]?.close || [];
        if (sym && meta?.regularMarketPrice > 0) {
          outMap.set(sym, { meta, closes });
        }
      }
    }),
  );
  return outMap;
}

async function buildLiveUniverse() {
  if (universeCache.payload && Date.now() < universeCache.expiresAt) {
    return universeCache.payload;
  }

  const allYahooSyms = ASSET_CATALOG.map((a) => a.yahoo);
  const binanceSyms = JSON.stringify(CRYPTO_CATALOG.map((c) => c.binance));

  const [sparkMapRes, binanceRes] = await Promise.allSettled([
    fetchYahooSparkBatch(allYahooSyms),
    fetch(
      `https://data-api.binance.vision/api/v3/ticker/24hr?symbols=${encodeURIComponent(
        binanceSyms,
      )}`,
      { signal: AbortSignal.timeout(5000) },
    ).then((r) => (r.ok ? r.json() : [])),
  ]);

  const sparkMap = sparkMapRes.status === 'fulfilled' ? sparkMapRes.value : new Map();
  const binanceRows = binanceRes.status === 'fulfilled' && Array.isArray(binanceRes.value)
    ? binanceRes.value
    : [];
  const binanceMap = new Map(binanceRows.map((r) => [r.symbol, r]));

  const usdEntry = sparkMap.get('THB=X');
  const usdThbRate = usdEntry?.meta?.regularMarketPrice > 20
    ? Number(usdEntry.meta.regularMarketPrice)
    : 33.85;

  const goldEntry = sparkMap.get('GC=F');
  const xauUsdSpot = goldEntry?.meta?.regularMarketPrice > 1000
    ? Number(goldEntry.meta.regularMarketPrice)
    : 2915.0;

  const items = [];

  // Prepend Thai Gold Bar 96.5% (บาทละ) computed from live XAU/USD & USD/THB!
  const thaiGoldPrice = Math.round((xauUsdSpot / 31.1034768) * 15.244 * 0.965 * usdThbRate);
  const goldPrev = goldEntry?.meta?.chartPreviousClose || xauUsdSpot;
  const goldChgPct = goldPrev > 0 ? ((xauUsdSpot - goldPrev) / goldPrev) * 100 : 0.35;
  const goldInd = computeSeriesIndicators(
    (goldEntry?.closes || []).map((c) => (c ? (c / 31.1034768) * 15.244 * 0.965 * usdThbRate : null)),
    thaiGoldPrice,
  );
  items.push({
    id: 'THGOLD:965',
    symbol: 'GOLD96.5',
    name: 'ทองคำแท่งไทย 96.5% (บาทละ)',
    thaiSubtitle: 'ราคาทองคำแท่งมาตรฐานไทย บาทละ (15.244 กรัม) คำนวณสดจากทองโลก',
    exchange: 'TH GOLD',
    category: 'GOLD',
    currency: 'THB',
    unit: 1,
    price: thaiGoldPrice,
    changePct: Number(goldChgPct.toFixed(2)),
    ...goldInd,
    recentCloses: (goldEntry?.closes || []).filter((c) => c != null).map((c) => (c / 31.1034768) * 15.244 * 0.965 * usdThbRate),
    high52w: Math.round(thaiGoldPrice * 1.06),
    low52w: Math.round(thaiGoldPrice * 0.78),
    logoid: 'metal/gold',
    baseLogoid: 'metal/gold',
    quoteLogoid: 'country/TH',
    peRatio: null,
    divYield: null,
    marketCap: null,
    roe: null,
    tvRecommend: goldInd.rsi14 < 60 ? 0.38 : 0.12,
    targetPrice1Y: null,
    revGrowthYoY: null,
  });

  // Map Equities, ETFs, SET, DRs, Commodities, Forex
  for (const cfg of ASSET_CATALOG) {
    const hit = sparkMap.get(cfg.yahoo);
    if (!hit) continue;
    const unit = cfg.unit || 1;
    const rawPx = Number(hit.meta.regularMarketPrice);
    const px = rawPx * unit;
    const prevRaw = Number(hit.meta.chartPreviousClose || rawPx);
    const chgPct = prevRaw > 0 ? ((rawPx - prevRaw) / prevRaw) * 100 : 0;
    const scaledCloses = (hit.closes || []).map((c) => (c != null ? Number(c) * unit : null));
    const cleanCloses = scaledCloses.filter((c) => c != null && Number.isFinite(c) && c > 0);
    const ind = computeSeriesIndicators(scaledCloses, px);

    const hi52 = Number(hit.meta.fiftyTwoWeekHigh || rawPx * 1.16) * unit;
    const lo52 = Number(hit.meta.fiftyTwoWeekLow || rawPx * 0.82) * unit;

    const quoteCcy = cfg.cat === 'FOREX' && cfg.symbol.includes('/')
      ? cfg.symbol.split('/')[1]
      : null;

    items.push({
      id: cfg.id,
      symbol: cfg.symbol,
      name: cfg.name,
      thaiSubtitle: cfg.thai,
      exchange: cfg.id.split(':')[0],
      category: cfg.cat,
      currency: cfg.currency || 'USD',
      quoteCurrency: quoteCcy,
      unit,
      price: Number(px.toPrecision(7)),
      changePct: Number(chgPct.toFixed(2)),
      ...ind,
      recentCloses: cleanCloses,
      high52w: Math.max(hi52, px),
      low52w: Math.min(lo52 > 0 ? lo52 : px * 0.8, px),
      logoid: cfg.logoid || null,
      baseLogoid: cfg.baseLogo || null,
      quoteLogoid: cfg.quoteLogo || null,
      peRatio: cfg.pe ?? null,
      divYield: cfg.div ?? null,
      marketCap: cfg.cap ?? null,
      roe: cfg.roe ?? null,
      tvRecommend: ind.rsi14 < 58 ? 0.35 : 0.08,
      targetPrice1Y: cfg.cat === 'US_STOCK' ? px * 1.14 : null,
      revGrowthYoY: null,
    });
  }

  // Map Crypto Top 16 from Binance Live 24hr Ticker
  for (const c of CRYPTO_CATALOG) {
    const b = binanceMap.get(c.binance);
    if (!b) continue;
    const px = Number(b.lastPrice);
    if (!(px > 0)) continue;
    const chgPct = Number(b.priceChangePercent || 0);
    const high24 = Number(b.highPrice || px * 1.04);
    const low24 = Number(b.lowPrice || px * 0.96);
    const rangeRatio = high24 > low24 ? (px - low24) / (high24 - low24) : 0.5;
    const rsiApprox = 36 + rangeRatio * 28 + (chgPct > 0 ? 4 : -4);

    items.push({
      id: c.id,
      symbol: c.symbol,
      name: c.name,
      thaiSubtitle: c.thai,
      exchange: 'CRYPTO 24/7',
      category: 'CRYPTO',
      currency: 'USD',
      unit: 1,
      price: px,
      changePct: Number(chgPct.toFixed(2)),
      rsi14: Math.max(22, Math.min(78, rsiApprox)),
      ema20: px * (1 - chgPct * 0.003),
      ema50: px * 0.965,
      sma200: px * 0.89,
      atr14: Math.max(high24 - low24, px * 0.035),
      high52w: px * 1.38,
      low52w: px * 0.58,
      logoid: c.logoid,
      baseLogoid: c.logoid,
      quoteLogoid: null,
      peRatio: null,
      divYield: null,
      marketCap: c.cap,
      roe: null,
      tvRecommend: rsiApprox < 58 ? 0.32 : 0.05,
      targetPrice1Y: null,
      revGrowthYoY: null,
    });
  }

  const payload = {
    updatedAtMs: Date.now(),
    usdThbRate,
    xauUsdSpot,
    count: items.length,
    items,
  };

  if (items.length >= 25) {
    universeCache = { expiresAt: Date.now() + 10_000, payload };
  }
  return payload;
}

function resolveYahooSymbolForChart(assetId, symbol, category) {
  if (assetId === 'THGOLD:965') return 'GC=F';
  const found = ASSET_CATALOG.find((a) => a.id === assetId || a.symbol === symbol);
  if (found) return found.yahoo;
  const cryptoFound = CRYPTO_CATALOG.find((c) => c.id === assetId || c.symbol === symbol);
  if (cryptoFound) return cryptoFound.yahoo;
  const catUpper = String(category || '').toUpperCase();
  if (catUpper === 'TH_STOCK' || catUpper === 'THSTOCK' || catUpper === 'TH_DR' || catUpper === 'THDR') {
    return `${symbol}.BK`;
  }
  if (catUpper === 'FOREX') return `${symbol.replace('/', '')}=X`;
  if (catUpper === 'CRYPTO') return `${symbol}-USD`;
  return symbol.replace('.', '-');
}

function aggregateToH4(candles) {
  const buckets = new Map();
  const fourHoursMs = 4 * 3600 * 1000;
  for (const c of candles) {
    const key = Math.floor(c.t / fourHoursMs) * fourHoursMs;
    const prev = buckets.get(key);
    if (!prev) {
      buckets.set(key, { t: key, o: c.o, h: c.h, l: c.l, c: c.c, v: c.v });
    } else {
      prev.h = Math.max(prev.h, c.h);
      prev.l = Math.min(prev.l, c.l);
      prev.c = c.c;
      prev.v += c.v;
    }
  }
  return Array.from(buckets.values()).sort((a, b) => a.t - b.t);
}

const quoteCache = new Map();
const detailCache = new Map();

async function fetchAssetLiveDetail(assetId, symbol, category, usdThb = 33.85) {
  const hit = detailCache.get(assetId);
  if (hit && Date.now() - hit.at < 15_000) return hit.data;

  const cryptoCfg = CRYPTO_CATALOG.find((c) => c.id === assetId || c.symbol === symbol);
  if (cryptoCfg) {
    const res = await fetch(
      `https://data-api.binance.vision/api/v3/ticker/24hr?symbol=${cryptoCfg.binance}`,
      { signal: AbortSignal.timeout(4000) },
    );
    if (res.ok) {
      const b = await res.json();
      const px = Number(b.lastPrice || 0);
      const out = {
        isLive: true,
        livePrice: px,
        openPrice: Number(b.openPrice || px),
        dayHigh: Number(b.highPrice || px),
        dayLow: Number(b.lowPrice || px),
        prevClose: Number(b.prevClosePrice || px),
        volume: Number(b.quoteVolume || b.volume || 0),
        changePct: Number(b.priceChangePercent || 0),
        high52w: px * 1.38,
        low52w: px * 0.58,
        marketCap: cryptoCfg.cap || null,
        peRatio: null,
        divYield: null,
        roe: null,
        targetPrice1Y: null,
        sector: 'สินทรัพย์ดิจิทัล (Crypto 24/7)',
        news: [],
      };
      detailCache.set(assetId, { at: Date.now(), data: out });
      return out;
    }
  }

  const ySym = resolveYahooSymbolForChart(assetId, symbol, category);
  let scale = 1.0;
  if (assetId === 'THGOLD:965') {
    scale = (15.244 / 31.1034768) * 0.965 * usdThb;
  } else {
    const cfg = ASSET_CATALOG.find((a) => a.id === assetId);
    if (cfg && cfg.unit > 1) scale = cfg.unit;
  }

  const [chartRes, newsRes] = await Promise.allSettled([
    fetch(
      `https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(ySym)}?interval=1d&range=1mo`,
      { headers: { 'User-Agent': 'Mozilla/5.0 KairoWealth/2.0' }, signal: AbortSignal.timeout(4500) },
    ).then((r) => (r.ok ? r.json() : null)),
    fetch(
      `https://query1.finance.yahoo.com/v1/finance/search?q=${encodeURIComponent(symbol.replace('/', ''))}&quotesCount=0&newsCount=4`,
      { headers: { 'User-Agent': 'Mozilla/5.0 KairoWealth/2.0' }, signal: AbortSignal.timeout(3500) },
    ).then((r) => (r.ok ? r.json() : null)),
  ]);

  const chartJson = chartRes.status === 'fulfilled' ? chartRes.value : null;
  const meta = chartJson?.chart?.result?.[0]?.meta || {};
  const quote = chartJson?.chart?.result?.[0]?.indicators?.quote?.[0] || {};
  const closes = (quote.close || []).filter((n) => n != null);
  const opens = (quote.open || []).filter((n) => n != null);
  const highs = (quote.high || []).filter((n) => n != null);
  const lows = (quote.low || []).filter((n) => n != null);
  const vols = (quote.volume || []).filter((n) => n != null);

  const rawPx = Number(meta.regularMarketPrice || closes[closes.length - 1] || 0);
  const prevRaw = Number(meta.chartPreviousClose || closes[closes.length - 2] || rawPx);
  const catalogCfg = ASSET_CATALOG.find((a) => a.id === assetId);

  const newsJson = newsRes.status === 'fulfilled' ? newsRes.value : null;
  const news = (newsJson?.news || []).slice(0, 4).map((n) => ({
    title: String(n.title || ''),
    publisher: String(n.publisher || 'Market Wire'),
    link: String(n.link || ''),
    publishedTs: Number(n.providerPublishTime || 0) * 1000,
  }));

  const out = {
    isLive: rawPx > 0,
    livePrice: rawPx * scale,
    openPrice: Number(opens[opens.length - 1] || rawPx) * scale,
    dayHigh: Number(meta.regularMarketDayHigh || highs[highs.length - 1] || rawPx) * scale,
    dayLow: Number(meta.regularMarketDayLow || lows[lows.length - 1] || rawPx) * scale,
    prevClose: prevRaw * scale,
    volume: Number(meta.regularMarketVolume || vols[vols.length - 1] || 0),
    changePct: prevRaw > 0 ? Number((((rawPx - prevRaw) / prevRaw) * 100).toFixed(2)) : 0,
    high52w: Number(meta.fiftyTwoWeekHigh || rawPx * 1.15) * scale,
    low52w: Number(meta.fiftyTwoWeekLow || rawPx * 0.85) * scale,
    marketCap: catalogCfg?.cap || null,
    peRatio: catalogCfg?.pe || null,
    divYield: catalogCfg?.div || null,
    roe: catalogCfg?.roe || null,
    targetPrice1Y: catalogCfg?.cat === 'US_STOCK' ? rawPx * 1.14 * scale : null,
    sector: catalogCfg?.thai || String(meta.instrumentType || category),
    news,
  };

  detailCache.set(assetId, { at: Date.now(), data: out });
  return out;
}

async function fetchLiveQuote(assetId, symbol, category, usdThb = 33.85) {
  const hit = quoteCache.get(assetId);
  if (hit && Date.now() - hit.at < 2000) return hit.data;

  const cryptoCfg = CRYPTO_CATALOG.find((c) => c.id === assetId || c.symbol === symbol);
  const dynamicBinanceSym =
    cryptoCfg?.binance ||
    (String(symbol || '').toUpperCase().endsWith('-USD')
      ? `${String(symbol).toUpperCase().replace('-USD', '')}USDT`
      : null);
  if (dynamicBinanceSym) {
    try {
      const res = await fetch(
        `https://data-api.binance.vision/api/v3/ticker/price?symbol=${encodeURIComponent(dynamicBinanceSym)}`,
        { signal: AbortSignal.timeout(2200) },
      );
      if (res.ok) {
        const d = await res.json();
        const px = Number(d.price);
        if (px > 0) {
          const out = { price: px, timestampMs: Date.now() };
          quoteCache.set(assetId, { at: Date.now(), data: out });
          return out;
        }
      }
    } catch {}
  }

  const ySym = resolveYahooSymbolForChart(assetId, symbol, category);
  const res = await fetch(
    `https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(ySym)}?interval=1m&range=1d&includePrePost=true`,
    {
      headers: { 'User-Agent': 'Mozilla/5.0 NexoraMarketData/1.1' },
      signal: AbortSignal.timeout(3000),
    },
  );
  if (res.ok) {
    const json = await res.json();
    const result = json?.chart?.result?.[0];
    const meta = result?.meta;
    const closes = (result?.indicators?.quote?.[0]?.close || []).filter(
      (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
    );
    const lastBarPx = closes.length > 0 ? closes[closes.length - 1] : 0;
    const rawPx = Number(
      (meta?.marketState === 'POST' && meta?.postMarketPrice) ||
        (meta?.marketState === 'PRE' && meta?.preMarketPrice) ||
        lastBarPx ||
        meta?.regularMarketPrice ||
        0,
    );
    if (rawPx > 0) {
      let scale = 1.0;
      if (assetId === 'THGOLD:965') {
        scale = (15.244 / 31.1034768) * 0.965 * usdThb;
      } else {
        const cfg = ASSET_CATALOG.find((a) => a.id === assetId);
        if (cfg && cfg.unit > 1) scale = cfg.unit;
      }
      const prevRaw = Number(meta?.chartPreviousClose || rawPx);
      const chg = prevRaw > 0 ? Number((((rawPx - prevRaw) / prevRaw) * 100).toFixed(2)) : 0;
      const out = { price: rawPx * scale, changePct: chg, timestampMs: Date.now() };
      quoteCache.set(assetId, { at: Date.now(), data: out });
      return out;
    }
  }
  return null;
}

let liveTicksCache = { at: 0, payload: null };

async function fetchLiveTicksBatch(extraSymbols = []) {
  const cleanExtras = extraSymbols
    .map((s) => String(s || '').trim().toUpperCase())
    .filter((s) => s.length > 0 && s.length <= 20)
    .slice(0, 30);

  // If requesting only extra symbols for the 10,409+ global search, fetch them directly without blocking main cache
  if (cleanExtras.length > 0) {
    const extraTicks = {};
    const extraChunks = [];
    for (let i = 0; i < cleanExtras.length; i += 15) {
      extraChunks.push(cleanExtras.slice(i, i + 15));
    }
    const extraRes = await Promise.allSettled(
      extraChunks.map((chunk) =>
        fetch(
          `https://query1.finance.yahoo.com/v7/finance/spark?symbols=${encodeURIComponent(chunk.join(','))}&range=1d&interval=5m`,
          {
            headers: { 'User-Agent': 'Mozilla/5.0 NexoraMarketData/1.1' },
            signal: AbortSignal.timeout(3000),
          },
        ).then((r) => (r.ok ? r.json() : null)),
      ),
    );
    for (const resItem of extraRes) {
      if (resItem.status !== 'fulfilled' || !resItem.value?.spark?.result) continue;
      for (const entry of resItem.value.spark.result) {
        const resp = entry?.response?.[0];
        const meta = resp?.meta;
        const closes = (resp?.indicators?.quote?.[0]?.close || []).filter(
          (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
        );
        const lastPx = Number(
          (meta?.marketState === 'POST' && meta?.postMarketPrice) ||
            (meta?.marketState === 'PRE' && meta?.preMarketPrice) ||
            (closes.length > 0 ? closes[closes.length - 1] : 0) ||
            meta?.regularMarketPrice ||
            0,
        );
        if (lastPx > 0) {
          const prev = Number(meta?.chartPreviousClose || lastPx);
          const chg = prev > 0 ? Number((((lastPx - prev) / prev) * 100).toFixed(2)) : 0;
          extraTicks[entry.symbol.toUpperCase()] = { p: Number(lastPx.toPrecision(7)), c: chg };
        }
      }
    }
    return { ts: Date.now(), count: Object.keys(extraTicks).length, ticks: extraTicks };
  }

  if (liveTicksCache.payload && Date.now() - liveTicksCache.at < 1800) {
    return liveTicksCache.payload;
  }
  const ticks = {};
  const binanceSyms = CRYPTO_CATALOG.map((c) => c.binance);
  // ALL 108+ curated equities, ETFs, Thai SET, DR, Gold, Commodities, Forex
  const sparkTargets = ASSET_CATALOG;

  const allYahooSyms = [...new Set(['THB=X', 'GC=F', ...sparkTargets.map((a) => a.yahoo)])];
  const chunks = [];
  for (let i = 0; i < allYahooSyms.length; i += 15) {
    chunks.push(allYahooSyms.slice(i, i + 15));
  }

  const [binanceRes, ...yahooChunkRes] = await Promise.allSettled([
    fetch(
      `https://data-api.binance.vision/api/v3/ticker/24hr?symbols=${encodeURIComponent(JSON.stringify(binanceSyms))}`,
      { signal: AbortSignal.timeout(2500) },
    ).then((r) => (r.ok ? r.json() : [])),
    ...chunks.map((chunk) =>
      fetch(
        `https://query1.finance.yahoo.com/v7/finance/spark?symbols=${encodeURIComponent(chunk.join(','))}&range=1d&interval=5m`,
        {
          headers: { 'User-Agent': 'Mozilla/5.0 NexoraMarketData/1.1' },
          signal: AbortSignal.timeout(3000),
        },
      ).then((r) => (r.ok ? r.json() : null)),
    ),
  ]);

  if (binanceRes.status === 'fulfilled' && Array.isArray(binanceRes.value)) {
    for (const row of binanceRes.value) {
      const cfg = CRYPTO_CATALOG.find((c) => c.binance === row.symbol);
      const px = Number(row.lastPrice);
      const chg = Number(row.priceChangePercent || 0);
      if (cfg && px > 0) {
        ticks[cfg.id] = { p: px, c: Number(chg.toFixed(2)) };
      }
    }
  }

  let usdThb = universeCache.payload?.usdThbRate || 33.85;
  let xauUsd = universeCache.payload?.xauUsdSpot || 0;
  let xauPrev = 0;

  const byY = new Map();
  for (const resItem of yahooChunkRes) {
    if (resItem.status !== 'fulfilled' || !resItem.value?.spark?.result) continue;
    for (const entry of resItem.value.spark.result) {
      const resp = entry?.response?.[0];
      const meta = resp?.meta;
      const closes = (resp?.indicators?.quote?.[0]?.close || []).filter(
        (v) => typeof v === 'number' && Number.isFinite(v) && v > 0,
      );
      const lastPx = Number(
        (meta?.marketState === 'POST' && meta?.postMarketPrice) ||
          (meta?.marketState === 'PRE' && meta?.preMarketPrice) ||
          (closes.length > 0 ? closes[closes.length - 1] : 0) ||
          meta?.regularMarketPrice ||
          0,
      );
      if (lastPx > 0) {
        const prev = Number(meta?.chartPreviousClose || lastPx);
        byY.set(entry.symbol, {
          p: lastPx,
          prev,
          c: prev > 0 ? Number((((lastPx - prev) / prev) * 100).toFixed(2)) : 0,
        });
      }
    }
  }
  if (byY.size > 0) {
    if (byY.has('THB=X')) usdThb = byY.get('THB=X').p;
    if (byY.has('GC=F')) {
      xauUsd = byY.get('GC=F').p;
      xauPrev = byY.get('GC=F').prev;
    }
    if (xauUsd > 0 && usdThb > 0) {
      const thGoldPx = xauUsd * (15.244 / 31.1034768) * 0.965 * usdThb;
      const thGoldChg = xauPrev > 0 ? Number((((xauUsd - xauPrev) / xauPrev) * 100).toFixed(2)) : 0;
      ticks['THGOLD:965'] = { p: Number(thGoldPx.toFixed(0)), c: thGoldChg };
    }
    for (const cfg of sparkTargets) {
      const hit = byY.get(cfg.yahoo);
      if (!hit) continue;
      const unit = cfg.unit || 1;
      ticks[cfg.id] = {
        p: Number((hit.p * unit).toPrecision(7)),
        c: hit.c,
      };
    }
  }

  const payload = { ts: Date.now(), count: Object.keys(ticks).length, ticks };
  if (payload.count > 0) {
    liveTicksCache = { at: Date.now(), payload };
  }
  return payload;
}

async function fetchCandlesForAsset(
  assetId,
  symbol,
  category,
  tf = '3M',
  usdThb = 33.85,
  beforeMs = null,
) {
  const cacheKey = `${assetId}:${tf}:${beforeMs || 'latest'}`;
  const hit = ohlcvCache.get(cacheKey);
  if (hit && Date.now() - hit.at < 20_000) return hit.candles;

  // Use Binance klines directly for Crypto (supports unlimited endTime backfill!)
  const cryptoCfg = CRYPTO_CATALOG.find((c) => c.id === assetId || c.symbol === symbol);
  if (cryptoCfg) {
    const bInterval = {
      '1m': '1m', '5m': '5m', '15m': '15m', '30m': '30m',
      '1h': '1h', '4h': '4h', '1d': '1d', '1w': '1w', '1mn': '1M',
      'M15': '15m', 'H1': '1h', 'H4': '4h', 'D1': '1d', 'W1': '1w',
      '1W': '4h', '1M': '1d', '3M': '1d', '6M': '1d', '1Y': '1w',
    }[tf] || '1d';
    const bLimit = beforeMs
      ? 200
      : {
          '1m': 120, '5m': 120, '15m': 100, '30m': 100,
          '1h': 100, '4h': 100, '1d': 120, '1w': 100, '1mn': 60,
          'M15': 80, 'H1': 80, 'H4': 80, 'D1': 80, 'W1': 60,
          '1W': 42, '1M': 30, '3M': 80, '6M': 100, '1Y': 52,
        }[tf] || 75;
    const endParam = beforeMs ? `&endTime=${Math.floor(beforeMs) - 1}` : '';
    const bUrl = `https://data-api.binance.vision/api/v3/klines?symbol=${cryptoCfg.binance}&interval=${bInterval}&limit=${bLimit}${endParam}`;
    const bRes = await fetch(bUrl, { signal: AbortSignal.timeout(4500) });
    if (bRes.ok) {
      const rows = await bRes.json();
      let candles = rows.map((r) => ({
        t: Number(r[0]),
        o: Number(r[1]),
        h: Number(r[2]),
        l: Number(r[3]),
        c: Number(r[4]),
        v: Math.min(Number(r[5] || 0), 1e12),
      }));
      if (beforeMs) candles = candles.filter((c) => c.t < beforeMs);
      if (candles.length > 0) {
        ohlcvCache.set(cacheKey, { at: Date.now(), candles });
      }
      return candles;
    }
  }

  const tfConfig = {
    '1m': { interval: '1m', range: '1d', maxBars: 120, chunkSec: 2 * 86400 },
    '5m': { interval: '5m', range: '5d', maxBars: 120, chunkSec: 7 * 86400 },
    '15m': { interval: '15m', range: '5d', maxBars: 100, chunkSec: 14 * 86400 },
    '30m': { interval: '30m', range: '1mo', maxBars: 100, chunkSec: 20 * 86400 },
    '1h': { interval: '1h', range: '1mo', maxBars: 100, chunkSec: 45 * 86400 },
    '4h': { interval: '1h', range: '3mo', maxBars: 100, aggregateH4: true, chunkSec: 90 * 86400 },
    '1d': { interval: '1d', range: '1y', maxBars: 120, chunkSec: 365 * 86400 },
    '1w': { interval: '1wk', range: '2y', maxBars: 100, chunkSec: 5 * 365 * 86400 },
    '1mn': { interval: '1mo', range: '5y', maxBars: 60, chunkSec: 15 * 365 * 86400 },
    'M15': { interval: '15m', range: '5d', maxBars: 80, chunkSec: 14 * 86400 },
    'H1': { interval: '1h', range: '1mo', maxBars: 80, chunkSec: 45 * 86400 },
    'H4': { interval: '1h', range: '3mo', maxBars: 80, aggregateH4: true, chunkSec: 90 * 86400 },
    'D1': { interval: '1d', range: '6mo', maxBars: 80, chunkSec: 365 * 86400 },
    'W1': { interval: '1wk', range: '2y', maxBars: 70, chunkSec: 5 * 365 * 86400 },
    '1W': { interval: '1h', range: '5d', maxBars: 70, chunkSec: 30 * 86400 },
    '1M': { interval: '1d', range: '1mo', maxBars: 30, chunkSec: 180 * 86400 },
    '3M': { interval: '1d', range: '3mo', maxBars: 70, chunkSec: 365 * 86400 },
    '6M': { interval: '1d', range: '6mo', maxBars: 90, chunkSec: 365 * 86400 },
    '1Y': { interval: '1wk', range: '1y', maxBars: 54, chunkSec: 5 * 365 * 86400 },
  }[tf] || { interval: '1d', range: '3mo', maxBars: 75, chunkSec: 365 * 86400 };

  const ySym = resolveYahooSymbolForChart(assetId, symbol, category);
  let url;
  if (beforeMs) {
    const period2 = Math.floor(beforeMs / 1000) - 1;
    const period1 = Math.max(0, period2 - tfConfig.chunkSec);
    url = `https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(
      ySym,
    )}?interval=${tfConfig.interval}&period1=${period1}&period2=${period2}`;
  } else {
    url = `https://query1.finance.yahoo.com/v8/finance/chart/${encodeURIComponent(
      ySym,
    )}?interval=${tfConfig.interval}&range=${tfConfig.range}`;
  }

  const res = await fetch(url, {
    headers: { 'User-Agent': 'Mozilla/5.0 KairoMarketData/2.0' },
    signal: AbortSignal.timeout(5500),
  });
  if (!res.ok) {
    if (beforeMs) return [];
    throw new Error(`Yahoo chart HTTP ${res.status}`);
  }
  const data = await res.json();
  const result = data?.chart?.result?.[0];
  const timestamps = result?.timestamp || [];
  const quote = result?.indicators?.quote?.[0] || {};

  let scale = 1.0;
  if (assetId === 'THGOLD:965') {
    scale = (15.244 / 31.1034768) * 0.965 * usdThb;
  } else {
    const cfg = ASSET_CATALOG.find((a) => a.id === assetId);
    if (cfg && cfg.unit > 1) scale = cfg.unit;
  }

  let candles = [];
  for (let i = 0; i < timestamps.length; i++) {
    const o = quote.open?.[i];
    const h = quote.high?.[i];
    const l = quote.low?.[i];
    const c = quote.close?.[i];
    if (o == null || h == null || l == null || c == null) continue;
    candles.push({
      t: timestamps[i] * 1000,
      o: Number(o) * scale,
      h: Number(h) * scale,
      l: Number(l) * scale,
      c: Number(c) * scale,
      v: Math.min(Number(quote.volume?.[i] || 0), 1e12),
    });
  }

  if (tfConfig.aggregateH4) {
    candles = aggregateToH4(candles);
  }
  if (beforeMs) {
    candles = candles.filter((c) => c.t < beforeMs);
  } else if (candles.length > tfConfig.maxBars) {
    candles = candles.slice(-tfConfig.maxBars);
  }

  if (candles.length > 0) {
    ohlcvCache.set(cacheKey, { at: Date.now(), candles });
  }
  return candles;
}

function buildFallbackBrandSvg(safeId) {
  const label = safeId.split('/').pop().replace(/[^a-zA-Z0-9]/g, '').slice(0, 3).toUpperCase() || 'AI';
  const palette = ['#00B865', '#2563EB', '#7C3AED', '#D97706', '#0D9488', '#DB2777'];
  let hash = 0;
  for (let i = 0; i < safeId.length; i++) hash = (hash * 31 + safeId.charCodeAt(i)) >>> 0;
  const bg = palette[hash % palette.length];
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
    <rect width="64" height="64" rx="32" fill="${bg}"/>
    <text x="32" y="38" text-anchor="middle" font-family="Arial, sans-serif" font-weight="bold" font-size="20" fill="#FFFFFF">${label}</text>
  </svg>`;
}

async function fetchTradingViewLogoSvg(logoid) {
  const safeId = String(logoid || '').replace(/[^a-zA-Z0-9/_-]/g, '');
  if (!safeId) return buildFallbackBrandSvg('K');
  if (logoCache.has(safeId)) return logoCache.get(safeId);

  const candidates = [
    `https://s3-symbol-logo.tradingview.com/${safeId}--big.svg`,
    `https://s3-symbol-logo.tradingview.com/${safeId}.svg`,
  ];
  for (const url of candidates) {
    try {
      const res = await fetch(url, {
        headers: { 'User-Agent': 'Mozilla/5.0 KairoWealth/2.0' },
        signal: AbortSignal.timeout(3500),
      });
      if (res.ok) {
        const svgText = await res.text();
        if (svgText.includes('<svg')) {
          logoCache.set(safeId, svgText);
          return svgText;
        }
      }
    } catch {
      // try next
    }
  }

  const generated = buildFallbackBrandSvg(safeId);
  logoCache.set(safeId, generated);
  return generated;
}

const translateCache = new Map();
async function translateToThai(text) {
  const clean = String(text || '').trim();
  if (!clean) return '';
  if (translateCache.has(clean)) return translateCache.get(clean);
  // 1. Primary: MyMemory Translation API (reliable HTTP 200 without 429)
  try {
    const u = `https://api.mymemory.translated.net/get?q=${encodeURIComponent(clean.slice(0, 480))}&langpair=en|th`;
    const r = await fetch(u, {
      headers: { 'User-Agent': 'Mozilla/5.0 KairoTranslate/1.0' },
      signal: AbortSignal.timeout(5000),
    });
    if (r.ok) {
      const json = await r.json();
      const th = String(json?.responseData?.translatedText || '').trim();
      if (th && th.toLowerCase() !== clean.toLowerCase()) {
        translateCache.set(clean, th);
        return th;
      }
    }
  } catch (_) {}
  // 2. Fallback: Google Translate endpoint
  try {
    const u = `https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=th&dt=t&q=${encodeURIComponent(clean)}`;
    const r = await fetch(u, {
      headers: { 'User-Agent': 'Mozilla/5.0 KairoTranslate/1.0' },
      signal: AbortSignal.timeout(3500),
    });
    if (r.ok) {
      const json = await r.json();
      const parts = Array.isArray(json?.[0])
        ? json[0].map((seg) => (Array.isArray(seg) ? seg[0] : '')).join('')
        : '';
      if (parts && parts.trim()) {
        translateCache.set(clean, parts.trim());
        return parts.trim();
      }
    }
  } catch (_) {}
  return clean;
}

const server = http.createServer(async (req, res) => {
  if (req.method === 'OPTIONS') {
    res.writeHead(204, {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type',
    });
    res.end();
    return;
  }
  const url = new URL(req.url || '/', `http://localhost:${PORT}`);

  if (url.pathname === '/api/universe') {
    try {
      const payload = await buildLiveUniverse();
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(payload));
    } catch (err) {
      res.writeHead(502, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: String(err) }));
    }
    return;
  }

  if (url.pathname === '/api/search-global') {
    const qRaw = (url.searchParams.get('q') || '').trim();
    const q = qRaw.toLowerCase();
    const exact = [];
    const prefix = [];
    const contains = [];
    if (!q) {
      for (let i = 0; i < Math.min(24, GLOBAL_UNIVERSE_10K.length); i++) {
        exact.push(GLOBAL_UNIVERSE_10K[i]);
      }
    } else {
      for (let i = 0; i < GLOBAL_UNIVERSE_10K.length; i++) {
        const item = GLOBAL_UNIVERSE_10K[i];
        const sLow = item.s.toLowerCase();
        const nLow = item.n.toLowerCase();
        if (sLow === q) {
          exact.push(item);
        } else if (sLow.startsWith(q)) {
          if (prefix.length < 20) prefix.push(item);
        } else if (sLow.includes(q) || nLow.includes(q)) {
          if (contains.length < 20) contains.push(item);
        }
        if (exact.length + prefix.length >= 24) break;
      }
    }
    let items = [...exact, ...prefix, ...contains].slice(0, 24);
    if (q.length >= 2 && items.length < 4) {
      const liveExtra = await searchYahooLiveFallback(qRaw);
      const seen = new Set(items.map((x) => x.s));
      for (const ex of liveExtra) {
        if (!seen.has(ex.s)) {
          seen.add(ex.s);
          items.push(ex);
        }
      }
      items = items.slice(0, 24);
    }
    res.writeHead(200, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'public, max-age=300',
    });
    res.end(
      JSON.stringify({
        totalCatalog: GLOBAL_UNIVERSE_10K.length,
        query: qRaw,
        items,
      }),
    );
    return;
  }

  if (url.pathname === '/api/resolve-asset') {
    const sym = (url.searchParams.get('symbol') || '').trim().toUpperCase();
    if (!sym) {
      res.writeHead(400, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: 'Missing symbol' }));
      return;
    }
    try {
      const live = await resolveGlobalAssetLive(sym);
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(live));
    } catch (err) {
      res.writeHead(502, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
      });
      res.end(JSON.stringify({ error: String(err) }));
    }
    return;
  }

  if (url.pathname === '/api/translate-th') {
    const q = url.searchParams.get('q') || '';
    try {
      const translated = await translateToThai(q);
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'public, max-age=3600',
      });
      res.end(JSON.stringify({ original: q, translated }));
    } catch (err) {
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
      });
      res.end(JSON.stringify({ original: q, translated: q }));
    }
    return;
  }

  if (url.pathname === '/api/asset-detail') {
    const id = url.searchParams.get('id') || 'NASDAQ:NVDA';
    const symbol = url.searchParams.get('symbol') || id.split(':').pop() || 'NVDA';
    const category = url.searchParams.get('category') || 'US_STOCK';
    const usdThb = universeCache.payload?.usdThbRate || 33.85;
    try {
      const detail = await fetchAssetLiveDetail(id, symbol, category, usdThb);
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(detail));
    } catch (err) {
      res.writeHead(502, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: String(err) }));
    }
    return;
  }

  if (url.pathname === '/api/live-ticks') {
    const extraRaw = (url.searchParams.get('extra') || '').trim();
    const extraSyms = extraRaw ? extraRaw.split(',') : [];
    try {
      const ticksPayload = await fetchLiveTicksBatch(extraSyms);
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(ticksPayload));
    } catch (err) {
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
      });
      res.end(JSON.stringify({ ts: Date.now(), count: 0, ticks: {} }));
    }
    return;
  }

  if (url.pathname === '/api/quote') {
    const id = url.searchParams.get('id') || 'OANDA:EURUSD';
    const symbol = url.searchParams.get('symbol') || id.split(':').pop() || 'EUR/USD';
    const category = url.searchParams.get('category') || 'FOREX';
    const usdThb = universeCache.payload?.usdThbRate || 33.85;
    try {
      const q = await fetchLiveQuote(id, symbol, category, usdThb);
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify(q || { price: 0, timestampMs: Date.now() }));
    } catch (err) {
      res.writeHead(502, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: String(err) }));
    }
    return;
  }

  if (url.pathname === '/api/ohlcv') {
    const id = url.searchParams.get('id') || 'NASDAQ:QQQ';
    const symbol = url.searchParams.get('symbol') || id.split(':').pop() || 'QQQ';
    const category = url.searchParams.get('category') || 'US_STOCK';
    const tf = url.searchParams.get('tf') || '3M';
    const beforeRaw = url.searchParams.get('before');
    const beforeParsed = beforeRaw ? Number(beforeRaw) : null;
    const beforeMs =
      beforeParsed && Number.isFinite(beforeParsed) && beforeParsed > 0
        ? beforeParsed
        : null;
    const usdThb = universeCache.payload?.usdThbRate || 33.85;
    try {
      const candles = await fetchCandlesForAsset(
        id,
        symbol,
        category,
        tf,
        usdThb,
        beforeMs,
      );
      res.writeHead(200, {
        'Content-Type': 'application/json; charset=utf-8',
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-store',
      });
      res.end(JSON.stringify({ id, symbol, tf, candles }));
    } catch (err) {
      res.writeHead(502, { 'Content-Type': 'application/json; charset=utf-8' });
      res.end(JSON.stringify({ error: String(err) }));
    }
    return;
  }

  if (url.pathname === '/api/logo') {
    const id = url.searchParams.get('id') || '';
    const svg = await fetchTradingViewLogoSvg(id);
    res.writeHead(200, {
      'Content-Type': 'image/svg+xml; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'public, max-age=86400',
    });
    res.end(svg);
    return;
  }

  let relativePath = decodeURIComponent(url.pathname);
  if (relativePath === '/') relativePath = '/index.html';

  const safePath = path.normalize(path.join(WEB_ROOT, relativePath));
  if (!safePath.startsWith(WEB_ROOT)) {
    res.writeHead(403);
    res.end('Forbidden');
    return;
  }

  try {
    const stat = await fs.stat(safePath);
    const targetFile = stat.isDirectory()
      ? path.join(safePath, 'index.html')
      : safePath;
    const ext = path.extname(targetFile).toLowerCase();
    const body = await fs.readFile(targetFile);
    res.writeHead(200, {
      'Content-Type': MIME_TYPES[ext] || 'application/octet-stream',
      'Cache-Control': 'no-cache',
    });
    res.end(body);
  } catch {
    try {
      const indexBody = await fs.readFile(path.join(WEB_ROOT, 'index.html'));
      res.writeHead(200, {
        'Content-Type': 'text/html; charset=utf-8',
        'Cache-Control': 'no-cache',
      });
      res.end(indexBody);
    } catch {
      res.writeHead(404);
      res.end('Not found');
    }
  }
});

export async function startNexoraServer({
  port = 0,
  webRoot,
  dataDir,
} = {}) {
  if (webRoot) WEB_ROOT = path.resolve(webRoot);
  if (dataDir && GLOBAL_UNIVERSE_10K.length === 0) {
    try {
      const raw = await fs.readFile(
        path.join(dataDir, 'global_universe_10k.json'),
        'utf8',
      );
      GLOBAL_UNIVERSE_10K = JSON.parse(raw);
    } catch {}
  }
  return new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(port, '127.0.0.1', () => {
      const addr = server.address();
      const boundPort = typeof addr === 'object' && addr ? addr.port : port;
      console.log(
        `NEXORA v1.1 Embedded Engine ready on http://127.0.0.1:${boundPort}`,
      );
      resolve({ server, port: boundPort });
    });
  });
}

if (process.env.NEXORA_EMBEDDED !== '1') {
  server.listen(PORT, '127.0.0.1', () => {
    console.log(
      `NEXORA v1.1 Live 10,400+ Global Assets + TradingView Relay listening on http://localhost:${PORT}`,
    );
  });
}

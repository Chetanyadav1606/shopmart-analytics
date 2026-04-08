/* ============================================================
   app.js — Dynamic ShopMart Analytics Dashboard
   All filters are LIVE: year / top-N / categories / brands
   ============================================================ */

// ── Chart defaults ──────────────────────────────────────
Chart.defaults.color = '#8892a4';
Chart.defaults.font.family = 'Inter, sans-serif';
Chart.defaults.plugins.legend.labels.boxWidth = 10;
Chart.defaults.plugins.legend.labels.padding = 14;
Chart.defaults.animation.duration = 600;

const PALETTE = ['#7c6df0','#3b82f6','#06b6d4','#10b981','#f59e0b','#ec4899','#a855f7','#14b8a6','#ef4444','#84cc16','#f97316','#e879f9'];
const API = 'http://localhost:8000/api';

// ── GLOBAL STATE ─────────────────────────────────────────
const state = {
  year: 'all',
  topN: 10,
  categories: new Set(['electronics','clothing','home','books','beauty']),
  brands: new Set(['apple','samsung','dell','hp','sony','asus','bose','oneplus','nike','adidas','wakefit','urban ladder','philips','ikea','penguin','mamaearth']),
  apiMode: false,
};

// Live charts registry
const CH = {};

// ── HELPERS ──────────────────────────────────────────────
const $ = id => document.getElementById(id);
const fmt   = (n,d=0) => new Intl.NumberFormat('en-IN',{maximumFractionDigits:d}).format(n);
const fmtC  = n => n>=1e7?`₹${(n/1e7).toFixed(2)}Cr`:n>=1e5?`₹${(n/1e5).toFixed(2)}L`:n>=1e3?`₹${(n/1e3).toFixed(1)}K`:`₹${fmt(n)}`;
const pct   = (a,b) => b ? ((a-b)/b*100).toFixed(1) : null;

function animCount(el, endVal, duration, isFloat, formatter) {
  const start = performance.now();
  const startVal = parseFloat(el.dataset.val || 0) || 0;
  el.dataset.val = endVal;
  const tick = now => {
    const p = Math.min((now-start)/duration,1);
    const ease = 1 - Math.pow(1-p, 3);
    const cur = startVal + (endVal - startVal) * ease;
    el.textContent = formatter ? formatter(cur) : (isFloat ? cur.toFixed(2) : fmt(Math.round(cur)));
    if (p < 1) requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
}

function setTrend(elId, curr, prev) {
  const el = $(elId);
  if (!el || prev == null) return;
  const d = pct(curr, prev);
  el.textContent = d > 0 ? `▲ ${d}%` : d < 0 ? `▽ ${Math.abs(d)}%` : '→ 0%';
  el.className = 'kpi-trend ' + (d > 0 ? 'positive' : d < 0 ? 'negative' : 'neutral');
}

function stars(rating) {
  const full = Math.floor(rating);
  const half = rating - full >= 0.5;
  return '★'.repeat(full) + (half ? '½' : '') + '☆'.repeat(5 - full - (half?1:0));
}

// ── DEMO DATA ────────────────────────────────────────────
const MONTHS = [
  {period:'Jan 2023',revenue:1120000,total_orders:28,unique_customers:22,avg_order_value:40000,mom_growth_pct:null},
  {period:'Feb 2023',revenue:1450000,total_orders:31,unique_customers:25,avg_order_value:46774,mom_growth_pct:29.5},
  {period:'Mar 2023',revenue:1680000,total_orders:35,unique_customers:28,avg_order_value:48000,mom_growth_pct:15.9},
  {period:'Apr 2023',revenue:1320000,total_orders:29,unique_customers:23,avg_order_value:45517,mom_growth_pct:-21.4},
  {period:'May 2023',revenue:1550000,total_orders:32,unique_customers:26,avg_order_value:48438,mom_growth_pct:17.4},
  {period:'Jun 2023',revenue:1720000,total_orders:36,unique_customers:30,avg_order_value:47778,mom_growth_pct:10.9},
  {period:'Jul 2023',revenue:1890000,total_orders:39,unique_customers:31,avg_order_value:48462,mom_growth_pct:9.9},
  {period:'Aug 2023',revenue:2100000,total_orders:43,unique_customers:35,avg_order_value:48837,mom_growth_pct:11.1},
  {period:'Sep 2023',revenue:2350000,total_orders:48,unique_customers:38,avg_order_value:48958,mom_growth_pct:11.9},
  {period:'Oct 2023',revenue:4200000,total_orders:78,unique_customers:55,avg_order_value:53846,mom_growth_pct:78.7},
  {period:'Nov 2023',revenue:3800000,total_orders:71,unique_customers:50,avg_order_value:53521,mom_growth_pct:-9.5},
  {period:'Dec 2023',revenue:2900000,total_orders:56,unique_customers:42,avg_order_value:51786,mom_growth_pct:-23.7},
  {period:'Jan 2024',revenue:1650000,total_orders:34,unique_customers:28,avg_order_value:48529,mom_growth_pct:-43.1},
  {period:'Feb 2024',revenue:1920000,total_orders:38,unique_customers:31,avg_order_value:50526,mom_growth_pct:16.4},
  {period:'Mar 2024',revenue:2250000,total_orders:44,unique_customers:36,avg_order_value:51136,mom_growth_pct:17.2},
  {period:'Apr 2024',revenue:2100000,total_orders:41,unique_customers:34,avg_order_value:51220,mom_growth_pct:-6.7},
  {period:'May 2024',revenue:2400000,total_orders:46,unique_customers:38,avg_order_value:52174,mom_growth_pct:14.3},
  {period:'Jun 2024',revenue:2650000,total_orders:51,unique_customers:42,avg_order_value:51961,mom_growth_pct:10.4},
  {period:'Jul 2024',revenue:2850000,total_orders:55,unique_customers:45,avg_order_value:51818,mom_growth_pct:7.5},
  {period:'Aug 2024',revenue:3100000,total_orders:60,unique_customers:48,avg_order_value:51667,mom_growth_pct:8.8},
  {period:'Sep 2024',revenue:2950000,total_orders:58,unique_customers:46,avg_order_value:50862,mom_growth_pct:-4.8},
  {period:'Oct 2024',revenue:5200000,total_orders:92,unique_customers:65,avg_order_value:56522,mom_growth_pct:76.3},
  {period:'Nov 2024',revenue:4500000,total_orders:82,unique_customers:58,avg_order_value:54878,mom_growth_pct:-13.5},
  {period:'Dec 2024',revenue:3450000,total_orders:65,unique_customers:50,avg_order_value:53077,mom_growth_pct:-23.3},
];

const PRODUCTS = [
  {name:'iPhone 15 Pro',      brand:'Apple',        cat:'Smartphones',          grp:'electronics', r23:3200000,r24:3939400,u23:25,u24:30},
  {name:'MacBook Air M2',     brand:'Apple',        cat:'Laptops',              grp:'electronics', r23:2800000,r24:2830100,u23:24,u24:25},
  {name:'Galaxy S24 Ultra',   brand:'Samsung',      cat:'Smartphones',          grp:'electronics', r23:2400000,r24:2669961,u23:19,u24:20},
  {name:'Dell XPS 15',        brand:'Dell',         cat:'Laptops',              grp:'electronics', r23:2300000,r24:2649670,u23:15,u24:18},
  {name:'HP Spectre x360',    brand:'HP',           cat:'Laptops',              grp:'electronics', r23:1900000,r24:2014971,u23:14,u24:15},
  {name:'Urban Ladder Sofa',  brand:'Urban Ladder', cat:'Furniture & Decor',    grp:'home',        r23:1500000,r24:1739910,u23:42,u24:48},
  {name:'OnePlus 12',         brand:'OnePlus',      cat:'Smartphones',          grp:'electronics', r23:1300000,r24:1624955,u23:20,u24:25},
  {name:'Sony WH-1000XM5',    brand:'Sony',         cat:'Audio & Accessories',  grp:'electronics', r23:1100000,r24:1299200,u23:37,u24:43},
  {name:'Wakefit Mattress',   brand:'Wakefit',      cat:'Furniture & Decor',    grp:'home',        r23:950000, r24:1149860,u23:63,u24:77},
  {name:'ASUS ROG Zephyrus',  brand:'ASUS',         cat:'Laptops',              grp:'electronics', r23:870000, r24:1079850,u23:7, u24:8},
  {name:'AirPods Pro 2',      brand:'Apple',        cat:'Audio & Accessories',  grp:'electronics', r23:750000, r24:870900, u23:30,u24:35},
  {name:'Bose QC45',          brand:'Bose',         cat:'Audio & Accessories',  grp:'electronics', r23:650000, r24:784000, u23:23,u24:28},
  {name:'Philips Air Fryer',  brand:'Philips',      cat:'Kitchen Appliances',   grp:'home',        r23:350000, r24:424925, u23:47,u24:57},
  {name:'Nike Air Max 270',   brand:'Nike',         cat:"Men's Fashion",        grp:'clothing',    r23:380000, r24:431800, u23:35,u24:40},
  {name:'Adidas Ultraboost',  brand:'Adidas',       cat:'Sports & Fitness',     grp:'clothing',    r23:350000, r24:431976, u23:19,u24:25},
  {name:'IKEA KALLAX Shelf',  brand:'IKEA',         cat:'Furniture & Decor',    grp:'home',        r23:200000, r24:249950, u23:40,u24:50},
  {name:'Pepperfry Table',    brand:'Pepperfry',    cat:'Furniture & Decor',    grp:'home',        r23:420000, r24:494999, u23:47,u24:55},
  {name:'Atomic Habits',      brand:'Penguin',      cat:'Business & Finance',   grp:'books',       r23:280000, r24:336000, u23:312,u24:436},
  {name:'Clean Code',         brand:'Pearson',      cat:'Technology Books',     grp:'books',       r23:180000, r24:239600, u23:150,u24:250},
  {name:'Mamaearth Face Wash',brand:'Mamaearth',   cat:'Beauty & Personal Care',grp:'beauty',      r23:120000, r24:153900, u23:200,u24:315},
];

const PAYMENTS = {
  all:  [{method:'UPI',total:20800000,pct:28.1,done:188,fail:8},{method:'Credit Card',total:16800000,pct:22.7,done:142,fail:5},{method:'Debit Card',total:12150000,pct:16.4,done:112,fail:6},{method:'Net Banking',total:10800000,pct:14.6,done:94,fail:4},{method:'COD',total:6750000,pct:9.1,done:85,fail:5},{method:'Wallet',total:4020000,pct:5.4,done:66,fail:3},{method:'EMI',total:2700000,pct:3.6,done:42,fail:2}],
  2023: [{method:'UPI',total:9800000,pct:26.2,done:88,fail:4},{method:'Credit Card',total:7900000,pct:21.1,done:68,fail:3},{method:'Debit Card',total:6200000,pct:16.6,done:55,fail:3},{method:'Net Banking',total:5500000,pct:14.7,done:46,fail:2},{method:'COD',total:3500000,pct:9.4,done:42,fail:3},{method:'Wallet',total:2200000,pct:5.9,done:33,fail:1},{method:'EMI',total:1200000,pct:3.2,done:20,fail:1}],
  2024: [{method:'UPI',total:11000000,pct:30.1,done:100,fail:4},{method:'Credit Card',total:8900000,pct:24.4,done:74,fail:2},{method:'Debit Card',total:5950000,pct:16.3,done:57,fail:3},{method:'Net Banking',total:5300000,pct:14.5,done:48,fail:2},{method:'COD',total:3250000,pct:8.9,done:43,fail:2},{method:'Wallet',total:1820000,pct:5.0,done:33,fail:2},{method:'EMI',total:1500000,pct:4.1,done:22,fail:1}],
};

const CITIES = {
  all:  [{city:'Mumbai',orders:98,customers:42,revenue:8200000},{city:'Bangalore',orders:89,customers:38,revenue:7400000},{city:'Delhi',orders:85,customers:36,revenue:7100000},{city:'Hyderabad',orders:72,customers:30,revenue:5800000},{city:'Chennai',orders:65,customers:28,revenue:4900000},{city:'Pune',orders:58,customers:25,revenue:4400000},{city:'Kolkata',orders:52,customers:22,revenue:3800000},{city:'Ahmedabad',orders:48,customers:20,revenue:3200000}],
  2023: [{city:'Mumbai',orders:48,customers:22,revenue:4100000},{city:'Delhi',orders:44,customers:19,revenue:3600000},{city:'Bangalore',orders:42,customers:18,revenue:3500000},{city:'Hyderabad',orders:36,customers:15,revenue:2800000},{city:'Chennai',orders:31,customers:14,revenue:2300000},{city:'Pune',orders:28,customers:12,revenue:2100000},{city:'Kolkata',orders:25,customers:11,revenue:1800000},{city:'Ahmedabad',orders:22,customers:10,revenue:1500000}],
  2024: [{city:'Mumbai',orders:50,customers:24,revenue:4100000},{city:'Bangalore',orders:47,customers:22,revenue:3900000},{city:'Delhi',orders:41,customers:20,revenue:3500000},{city:'Hyderabad',orders:36,customers:16,revenue:3000000},{city:'Chennai',orders:34,customers:15,revenue:2600000},{city:'Pune',orders:30,customers:14,revenue:2300000},{city:'Kolkata',orders:27,customers:12,revenue:2000000},{city:'Ahmedabad',orders:26,customers:11,revenue:1700000}],
};

const RFM_DATA = [
  {seg:'Champions',count:18,recency:15,orders:6.2,ltv:312000,rev:5616000,pct:11.2},
  {seg:'Loyal Customers',count:32,recency:28,orders:4.8,ltv:198000,rev:6336000,pct:19.9},
  {seg:'Potential Loyalists',count:28,recency:45,orders:3.2,ltv:124000,rev:3472000,pct:17.4},
  {seg:'New Customers',count:22,recency:12,orders:1.4,ltv:65000,rev:1430000,pct:13.7},
  {seg:'Needs Attention',count:24,recency:95,orders:2.8,ltv:89000,rev:2136000,pct:14.9},
  {seg:'At Risk',count:20,recency:160,orders:4.1,ltv:142000,rev:2840000,pct:12.4},
  {seg:'Hibernating',count:16,recency:280,orders:2.0,ltv:48000,rev:768000,pct:9.9},
  {seg:'Lost Champions',count:6,recency:420,orders:5.5,ltv:210000,rev:1260000,pct:3.7},
];

const TOP_CUSTOMERS = [
  {name:'Ananya Patel',city:'Mumbai',seg:'platinum',orders:9,ltv:498000,aov:55333,days:8},
  {name:'Kabir Sharma',city:'Bangalore',seg:'gold',orders:8,ltv:432000,aov:54000,days:14},
  {name:'Riya Mehta',city:'Delhi',seg:'platinum',orders:7,ltv:389000,aov:55571,days:21},
  {name:'Aditya Singh',city:'Hyderabad',seg:'gold',orders:8,ltv:342000,aov:42750,days:5},
  {name:'Diya Nair',city:'Chennai',seg:'platinum',orders:6,ltv:318000,aov:53000,days:32},
  {name:'Vikram Gupta',city:'Pune',seg:'gold',orders:7,ltv:274000,aov:39143,days:18},
  {name:'Priya Reddy',city:'Bangalore',seg:'silver',orders:9,ltv:248000,aov:27556,days:7},
  {name:'Rahul Joshi',city:'Mumbai',seg:'gold',orders:5,ltv:231000,aov:46200,days:45},
];

const BASKET_DATA = [
  {a:'iPhone 15 Pro',b:'AirPods Pro 2',co:18,support:2.25,conf:32.7,lift:4.82,cat:'Electronics'},
  {a:'MacBook Air M2',b:'AirPods Pro 2',co:15,support:1.88,conf:60.0,lift:4.32,cat:'Electronics'},
  {a:'Galaxy S24 Ultra',b:'Sony WH-1000XM5',co:12,support:1.50,conf:30.8,lift:3.98,cat:'Electronics'},
  {a:'Instant Pot Duo',b:'Philips Air Fryer',co:10,support:1.25,conf:16.7,lift:3.62,cat:'Home'},
  {a:'Clean Code',b:'System Design Interview',co:22,support:2.75,conf:44.0,lift:3.40,cat:'Books'},
  {a:'Clean Code',b:'Designing Data-Intensive Apps',co:18,support:2.25,conf:36.0,lift:3.12,cat:'Books'},
  {a:'Nike Air Max 270',b:'Adidas Ultraboost',co:9,support:1.13,conf:25.7,lift:2.91,cat:'Clothing'},
  {a:'Atomic Habits',b:'The Lean Startup',co:25,support:3.13,conf:31.3,lift:2.76,cat:'Books'},
  {a:'Wakefit Mattress',b:'IKEA KALLAX Shelf',co:8,support:1.00,conf:19.2,lift:2.54,cat:'Home'},
  {a:'Mamaearth Face Wash',b:'WOW Shampoo',co:14,support:1.75,conf:38.9,lift:2.31,cat:'Beauty'},
];

// ── FILTER HELPERS ───────────────────────────────────────
function filteredMonths() {
  if (state.year === 'all') return MONTHS;
  return MONTHS.filter(m => m.period.endsWith(state.year));
}

function getProductRevenue(p) {
  if (state.year === '2023') return { rev: p.r23, units: p.u23 };
  if (state.year === '2024') return { rev: p.r24, units: p.u24 };
  return { rev: p.r23 + p.r24, units: p.u23 + p.u24 };
}

function filteredProducts() {
  return PRODUCTS
    .filter(p => state.categories.has(p.grp))
    .filter(p => state.brands.has(p.brand.toLowerCase()))
    .map(p => ({ ...p, ...getProductRevenue(p) }))
    .sort((a, b) => b.rev - a.rev)
    .slice(0, state.topN);
}

function computeKPIs(months) {
  const rev    = months.reduce((s,m) => s + m.revenue, 0);
  const orders = months.reduce((s,m) => s + m.total_orders, 0);
  const custs  = months.reduce((s,m) => s + m.unique_customers, 0);
  return {
    revenue: rev,
    orders,
    customers: custs,
    aov: orders ? rev / orders : 0,
    delivered: Math.round(orders * 0.446),
    deliveredPct: 44.6,
  };
}

// ── CHART BUILDERS ───────────────────────────────────────
function buildRevenueChart(months) {
  const ctx = $('revenueChart');
  if (CH.revenue) CH.revenue.destroy();
  // Recalc running total
  let run = 0;
  const runData = months.map(m => { run += m.revenue; return run; });

  CH.revenue = new Chart(ctx, {
    type: 'line',
    data: {
      labels: months.map(m => m.period),
      datasets: [
        {
          label:'Revenue (₹)', data: months.map(m => m.revenue),
          borderColor:'#7c6df0', backgroundColor:'rgba(124,109,240,0.12)',
          fill:true, tension:0.4, pointRadius:3, pointHoverRadius:7,
          yAxisID:'y', pointBackgroundColor:'#7c6df0',
        },
        {
          label:'MoM Growth %', data: months.map(m => m.mom_growth_pct),
          borderColor:'#10b981', backgroundColor:'transparent',
          borderDash:[5,4], tension:0.3, pointRadius:2,
          yAxisID:'y1',
        },
        {
          label:'Running Total', data: runData,
          borderColor:'rgba(6,182,212,0.5)', backgroundColor:'transparent',
          borderDash:[2,3], tension:0.4, pointRadius:0,
          yAxisID:'y',
        },
      ],
    },
    options: {
      responsive:true,
      interaction:{mode:'index',intersect:false},
      plugins:{
        legend:{position:'top'},
        tooltip:{callbacks:{label:c=>c.datasetIndex===1?` ${c.raw?.toFixed(1)??'—'}%`:` ${fmtC(c.raw)}`}}
      },
      scales:{
        y: {position:'left', ticks:{callback:v=>fmtC(v)}, grid:{color:'rgba(255,255,255,0.04)'}},
        y1:{position:'right',ticks:{callback:v=>`${v}%`},grid:{drawOnChartArea:false}},
        x: {grid:{color:'rgba(255,255,255,0.04)'},ticks:{maxRotation:45,font:{size:10}}},
      },
    },
  });
}

function buildStatusChart(months) {
  const totalOrders = months.reduce((s,m)=>s+m.total_orders,0);
  const d = Math.round(totalOrders*0.446);
  const s = Math.round(totalOrders*0.122);
  const p = Math.round(totalOrders*0.110);
  const c = Math.round(totalOrders*0.121);
  const r = Math.round(totalOrders*0.076);
  const cf= Math.round(totalOrders*0.091);
  const pe= totalOrders-d-s-p-c-r-cf;
  const ctx = $('statusChart');
  if (CH.status) CH.status.destroy();
  CH.status = new Chart(ctx, {
    type:'doughnut',
    data:{
      labels:['Delivered','Confirmed','Processing','Shipped','Cancelled','Refunded','Pending'],
      datasets:[{data:[d,cf,p,s,c,r,pe],
        backgroundColor:['#10b981','#06b6d4','#f59e0b','#7c6df0','#ef4444','#ec4899','#5c6580'],
        borderWidth:0, hoverOffset:8}]
    },
    options:{plugins:{legend:{position:'right',labels:{font:{size:11}}}},cutout:'68%'},
  });
}

function buildTopProductsChart(prods) {
  const ctx = $('topProductsChart');
  if (CH.top) CH.top.destroy();
  $('prodChartTitle').innerHTML = `Top ${state.topN} Products by Revenue <span class="sql-tag">RANK() OVER (PARTITION BY category)</span>`;
  CH.top = new Chart(ctx, {
    type:'bar',
    data:{
      labels: prods.map(p=>p.name.length>26?p.name.substring(0,26)+'…':p.name),
      datasets:[{
        label:'Revenue',
        data: prods.map(p=>p.rev),
        backgroundColor: prods.map((_,i)=>PALETTE[i%PALETTE.length]+'cc'),
        borderRadius:6, borderSkipped:false,
      }]
    },
    options:{
      indexAxis:'y', responsive:true,
      plugins:{legend:{display:false},tooltip:{callbacks:{label:c=>` ${fmtC(c.raw)} · ${prods[c.dataIndex].units} units`}}},
      scales:{
        x:{ticks:{callback:v=>fmtC(v)},grid:{color:'rgba(255,255,255,0.04)'}},
        y:{grid:{display:false},ticks:{font:{size:11}}},
      },
    },
  });
}

function buildCategoryChart(prods) {
  const cats = {};
  prods.forEach(p=>{cats[p.cat]=(cats[p.cat]||0)+p.rev;});
  if (!Object.keys(cats).length) { $('categoryChart').parentElement.innerHTML += ''; return; }
  const ctx = $('categoryChart');
  if (CH.cat) CH.cat.destroy();
  CH.cat = new Chart(ctx, {
    type:'doughnut',
    data:{
      labels:Object.keys(cats),
      datasets:[{data:Object.values(cats),backgroundColor:PALETTE,borderWidth:0,hoverOffset:8}]
    },
    options:{plugins:{legend:{position:'bottom',labels:{font:{size:10},padding:8}}},cutout:'58%'},
  });
}

function buildRfmChart() {
  const ctx = $('rfmChart');
  if (CH.rfm) CH.rfm.destroy();
  CH.rfm = new Chart(ctx, {
    type:'bar',
    data:{
      labels: RFM_DATA.map(d=>d.seg),
      datasets:[{
        label:'Customers', data:RFM_DATA.map(d=>d.count),
        backgroundColor:PALETTE, borderRadius:6,
      }]
    },
    options:{
      indexAxis:'y', responsive:true,
      plugins:{
        legend:{display:false},
        tooltip:{callbacks:{label:c=>`${c.raw} customers · Avg LTV ${fmtC(RFM_DATA[c.dataIndex].ltv)}`}}
      },
      scales:{x:{grid:{color:'rgba(255,255,255,0.04)'}},y:{grid:{display:false},ticks:{font:{size:11}}}},
    },
  });
}

function buildPaymentPie(year) {
  const data = PAYMENTS[year] || PAYMENTS.all;
  const ctx = $('paymentPieChart');
  if (CH.payPie) CH.payPie.destroy();
  CH.payPie = new Chart(ctx, {
    type:'pie',
    data:{
      labels:data.map(d=>d.method),
      datasets:[{data:data.map(d=>d.total),backgroundColor:PALETTE,borderWidth:0,hoverOffset:8}]
    },
    options:{plugins:{legend:{position:'bottom',labels:{font:{size:11},padding:8}},tooltip:{callbacks:{label:c=>` ${c.label}: ${fmtC(c.raw)} (${data[c.dataIndex].pct}%)`}}}},
  });
}

function buildPaymentBar(year) {
  const data = PAYMENTS[year] || PAYMENTS.all;
  const ctx = $('paymentBarChart');
  if (CH.payBar) CH.payBar.destroy();
  CH.payBar = new Chart(ctx, {
    type:'bar',
    data:{
      labels:data.map(d=>d.method),
      datasets:[
        {label:'Completed',data:data.map(d=>d.done),backgroundColor:'rgba(16,185,129,0.7)',borderRadius:4},
        {label:'Failed',   data:data.map(d=>d.fail),backgroundColor:'rgba(239,68,68,0.7)',borderRadius:4},
      ]
    },
    options:{
      responsive:true, plugins:{legend:{position:'top'}},
      scales:{x:{stacked:false,grid:{display:false}},y:{grid:{color:'rgba(255,255,255,0.04)'}}},
    },
  });
}

// ── TABLE BUILDERS ───────────────────────────────────────
function buildProductsTable(prods) {
  if (!prods.length) {
    $('productsTable').innerHTML = `<div class="empty-state"><div class="empty-icon">🔍</div>No products match your filters. Try selecting more categories or brands.</div>`;
    return;
  }
  const maxRev = prods[0].rev;
  const grpColors = {electronics:'badge-electronics',clothing:'badge-clothing',home:'badge-home',books:'badge-books',beauty:'badge-beauty'};
  const rows = prods.map((p,i) => {
    const barW = Math.round(p.rev/maxRev*100);
    return `<tr>
      <td><span class="rank-badge rank-${i<3?i+1:'n'}">${i+1}</span></td>
      <td><strong>${p.name}</strong></td>
      <td><span class="badge ${grpColors[p.grp]||'badge-default'}">${p.cat}</span></td>
      <td>${p.brand}</td>
      <td><div class="rev-bar-wrap"><div class="rev-bar" style="width:${barW}%"></div><span>${fmtC(p.rev)}</span></div></td>
      <td>${fmt(p.units)}</td>
      <td>${p.rev&&p.units?fmtC(Math.round(p.rev/p.units)):'—'}</td>
    </tr>`;
  }).join('');
  $('productsTable').innerHTML = `<table class="data-table">
    <thead><tr><th>#</th><th>Product</th><th>Category</th><th>Brand</th><th>Revenue</th><th>Units</th><th>AOV</th></tr></thead>
    <tbody>${rows}</tbody>
  </table>`;
}

function buildRfmTable() {
  const seg2badge = {Champions:'badge-champ','Loyal Customers':'badge-loyal','At Risk':'badge-risk','Lost Champions':'badge-risk'};
  const rows = RFM_DATA.map(d=>{
    const bc = seg2badge[d.seg] || 'badge-default';
    return `<tr>
      <td><span class="badge ${bc}">${d.seg}</span></td>
      <td>${d.count}</td>
      <td>${d.recency}d</td>
      <td>${d.orders}</td>
      <td>${fmtC(d.ltv)}</td>
      <td>${fmtC(d.rev)}</td>
      <td><div class="rev-bar-wrap"><div class="rev-bar" style="width:${d.pct}%"></div><span>${d.pct}%</span></div></td>
    </tr>`;
  }).join('');
  $('rfmTable').innerHTML = `<table class="data-table">
    <thead><tr><th>Segment</th><th>Customers</th><th>Recency</th><th>Avg Orders</th><th>Avg LTV</th><th>Total Revenue</th><th>% of Base</th></tr></thead>
    <tbody>${rows}</tbody>
  </table>`;
}

function buildTopCustomersTable() {
  const rows = TOP_CUSTOMERS.map((c,i)=>`<tr>
    <td><span class="rank-badge rank-${i<3?i+1:'n'}">${i+1}</span></td>
    <td><strong>${c.name}</strong></td>
    <td>${c.city}</td>
    <td><span class="badge badge-${c.seg}">${c.seg}</span></td>
    <td>${c.orders}</td>
    <td>${fmtC(c.ltv)}</td>
    <td>${fmtC(c.aov)}</td>
    <td>${c.days}d ago</td>
  </tr>`).join('');
  $('topCustomersTable').innerHTML = `<table class="data-table">
    <thead><tr><th>#</th><th>Customer</th><th>City</th><th>Segment</th><th>Orders</th><th>Lifetime Value</th><th>Avg Order</th><th>Last Order</th></tr></thead>
    <tbody>${rows}</tbody>
  </table>`;
}

function buildBasketTable(filterCat) {
  let data = BASKET_DATA;
  // Filter basket by selected categories if not all selected
  const hasCatFilter = state.categories.size < 5;
  if (hasCatFilter) {
    const catMap = {electronics:'Electronics',clothing:'Clothing',home:'Home',books:'Books',beauty:'Beauty'};
    const allowed = new Set([...state.categories].map(k=>catMap[k]));
    data = data.filter(d=>allowed.has(d.cat));
  }
  if (!data.length) {
    $('basketTable').innerHTML = `<div class="empty-state"><div class="empty-icon">🤝</div>No basket pairs for selected categories.</div>`;
    return;
  }
  const rows = data.map(d=>{
    const lc = d.lift>=4?'lift-high':d.lift>=2.5?'lift-mid':'lift-low';
    return `<tr>
      <td><strong>${d.a}</strong></td>
      <td>➔ ${d.b}</td>
      <td>${d.co}</td>
      <td>${d.support}%</td>
      <td>${d.conf}%</td>
      <td class="${lc}">${d.lift}×</td>
    </tr>`;
  }).join('');
  $('basketTable').innerHTML = `<table class="data-table">
    <thead><tr><th>Product A</th><th>Product B (Recommended)</th><th>Co-Orders</th><th>Support</th><th>Confidence</th><th>Lift ↑</th></tr></thead>
    <tbody>${rows}</tbody>
  </table>`;
}

function buildCityTable(year) {
  const data = CITIES[year] || CITIES.all;
  const maxRev = data[0].revenue;
  const rows = data.map((d,i)=>`<tr>
    <td><span class="rank-badge rank-${i<3?i+1:'n'}">${i+1}</span></td>
    <td><strong>${d.city}</strong></td>
    <td>${d.orders}</td>
    <td>${d.customers}</td>
    <td><div class="rev-bar-wrap"><div class="rev-bar" style="width:${Math.round(d.revenue/maxRev*100)}%"></div><span>${fmtC(d.revenue)}</span></div></td>
  </tr>`).join('');
  $('cityTable').innerHTML = `<table class="data-table">
    <thead><tr><th>#</th><th>City</th><th>Orders</th><th>Customers</th><th>Revenue</th></tr></thead>
    <tbody>${rows}</tbody>
  </table>`;
}

// ── KPI UPDATE ───────────────────────────────────────────
function updateKPIs(months) {
  const k = computeKPIs(months);
  const allK = computeKPIs(MONTHS);

  // Previous period for trend
  let prev = null;
  if (state.year === '2024') prev = computeKPIs(MONTHS.filter(m=>m.period.endsWith('2023')));
  if (state.year === '2023') prev = computeKPIs(MONTHS.filter(m=>m.period.endsWith('2024')));

  animCount($('kv-revenue'),   k.revenue,   800, false, fmtC);
  animCount($('kv-orders'),    k.orders,    700, false, v=>fmt(Math.round(v)));
  animCount($('kv-customers'), k.customers, 600, false, v=>fmt(Math.round(v)));
  animCount($('kv-aov'),       k.aov,       700, false, fmtC);
  animCount($('kv-delivered'), k.delivered, 650, false, v=>fmt(Math.round(v)));

  // Trends
  if (prev) {
    setTrend('trend-revenue',   k.revenue,   prev.revenue);
    setTrend('trend-orders',    k.orders,    prev.orders);
    setTrend('trend-customers', k.customers, prev.customers);
    setTrend('trend-aov',       k.aov,       prev.aov);
  } else {
    ['trend-revenue','trend-orders','trend-customers','trend-aov'].forEach(id=>{
      const el=$(id); if(el){el.textContent='All Time';el.className='kpi-trend neutral';}
    });
  }

  // Delivered progress bar
  setTimeout(()=>{ const el=$('bar-delivered'); if(el) el.style.width=k.deliveredPct+'%'; }, 200);

  // Stars
  $('starRow').textContent = stars(3.22);

  // Section note
  const note = state.year !== 'all' ? `Showing ${state.year} data only` : 'Jan 2023 – Dec 2024';
  $('revNote').textContent = note;

  const prods = filteredProducts();
  $('prodNote').textContent = prods.length
    ? `${prods.length} products · ${[...state.categories].join(', ')}`
    : 'No products — adjust filters';
}

// ── CHIPS ────────────────────────────────────────────────
const CAT_LABELS = {electronics:'📱 Electronics',clothing:'👕 Clothing',home:'🏠 Home & Kitchen',books:'📚 Books',beauty:'💄 Beauty'};

function renderChips() {
  const bar = $('chipsBar');
  bar.innerHTML = '';
  let count = 0;

  // Year chip
  if (state.year !== 'all') {
    const c = document.createElement('span');
    c.className = 'chip';
    c.innerHTML = `📅 ${state.year} <span class="chip-x" onclick="clearYear()">✕</span>`;
    bar.appendChild(c); count++;
  }

  // Top N chip if not 10
  if (state.topN !== 10) {
    const c = document.createElement('span');
    c.className = 'chip';
    c.innerHTML = `Top ${state.topN} <span class="chip-x" onclick="clearTopN()">✕</span>`;
    bar.appendChild(c); count++;
  }

  // Category chips (only show excluded ones)
  const allCats = ['electronics','clothing','home','books','beauty'];
  allCats.forEach(cat => {
    if (!state.categories.has(cat)) {
      const c = document.createElement('span');
      c.className = 'chip';
      c.style.cssText = 'background:rgba(239,68,68,0.1);border-color:rgba(239,68,68,0.25);color:#fca5a5;';
      c.innerHTML = `✗ ${CAT_LABELS[cat]} <span class="chip-x" onclick="restoreCat('${cat}')">↩</span>`;
      bar.appendChild(c); count++;
    }
  });

  // Brand chips (only show if brands are deselected)
  const allBrands = ['apple','samsung','dell','hp','sony','asus','bose','oneplus','nike','adidas','wakefit','urban ladder','philips','ikea','penguin','mamaearth'];
  const excluded = allBrands.filter(b=>!state.brands.has(b));
  if (excluded.length > 0 && excluded.length <= 4) {
    excluded.forEach(b => {
      const c = document.createElement('span');
      c.className = 'chip';
      c.style.cssText = 'background:rgba(239,68,68,0.1);border-color:rgba(239,68,68,0.25);color:#fca5a5;';
      c.innerHTML = `✗ ${b.charAt(0).toUpperCase()+b.slice(1)} <span class="chip-x" onclick="restoreBrand('${b}')">↩</span>`;
      bar.appendChild(c); count++;
    });
  } else if (excluded.length > 4) {
    const c = document.createElement('span');
    c.className = 'chip';
    c.style.cssText = 'background:rgba(239,68,68,0.1);border-color:rgba(239,68,68,0.25);color:#fca5a5;';
    c.innerHTML = `✗ ${excluded.length} brands hidden`;
    bar.appendChild(c); count++;
  }

  // Clear all
  if (count > 0) {
    const c = document.createElement('span');
    c.className = 'chip chip-clear';
    c.innerHTML = `✕ Clear All`;
    c.onclick = clearAllFilters;
    bar.appendChild(c);
  }

  // Filter badge count
  const badge = $('filterBadge');
  const activeFilters = (5 - state.categories.size) + (allBrands.length - state.brands.size);
  badge.textContent = activeFilters;
  badge.classList.toggle('visible', activeFilters > 0);
}

window.clearYear     = () => { state.year='all'; syncYearPills(); applyAll(); };
window.clearTopN     = () => { state.topN=10; syncTopNPills(); applyAll(); };
window.restoreCat    = (cat) => { state.categories.add(cat); applyAll(); };
window.restoreBrand  = (brand) => { state.brands.add(brand); applyAll(); };
window.clearAllFilters = () => {
  state.year='all'; state.topN=10;
  state.categories = new Set(['electronics','clothing','home','books','beauty']);
  state.brands = new Set(['apple','samsung','dell','hp','sony','asus','bose','oneplus','nike','adidas','wakefit','urban ladder','philips','ikea','penguin','mamaearth']);
  // Sync checkboxes
  document.querySelectorAll('#categoryChecks input').forEach(cb=>cb.checked=true);
  document.querySelectorAll('#brandChecks input').forEach(cb=>cb.checked=true);
  syncYearPills(); syncTopNPills();
  applyAll();
};

function syncYearPills() {
  document.querySelectorAll('#yearPills .pill').forEach(p=>{
    p.classList.toggle('active', p.dataset.year===state.year);
  });
}
function syncTopNPills() {
  document.querySelectorAll('#topNPills .pill').forEach(p=>{
    p.classList.toggle('active', +p.dataset.n===state.topN);
  });
}

// ── MAIN RENDER ──────────────────────────────────────────
function applyAll() {
  const months = filteredMonths();
  const prods  = filteredProducts();
  const year   = state.year;

  renderChips();
  updateKPIs(months);
  buildRevenueChart(months);
  buildStatusChart(months);
  buildTopProductsChart(prods);
  buildCategoryChart(prods);
  buildProductsTable(prods);
  buildRfmChart();
  buildRfmTable();
  buildTopCustomersTable();
  buildBasketTable();
  buildPaymentPie(year);
  buildPaymentBar(year);
  buildCityTable(year);
}

// ── DRAWER LOGIC ─────────────────────────────────────────
function openDrawer()  { $('filterDrawer').classList.add('open'); $('drawerOverlay').classList.add('open'); }
function closeDrawer() { $('filterDrawer').classList.remove('open'); $('drawerOverlay').classList.remove('open'); }

$('openDrawer').addEventListener('click', openDrawer);
$('drawerClose').addEventListener('click', closeDrawer);
$('drawerOverlay').addEventListener('click', closeDrawer);

// Apply button → read checkboxes → update state → re-render
$('applyFilters').addEventListener('click', () => {
  state.categories.clear();
  document.querySelectorAll('#categoryChecks input:checked').forEach(cb => state.categories.add(cb.value));
  state.brands.clear();
  document.querySelectorAll('#brandChecks input:checked').forEach(cb => state.brands.add(cb.value));
  closeDrawer();
  applyAll();
});

$('resetFilters').addEventListener('click', () => {
  document.querySelectorAll('#categoryChecks input, #brandChecks input').forEach(cb=>cb.checked=true);
});

// Checkbox visual pill toggle
document.querySelectorAll('.check-pill').forEach(label => {
  const cb = label.querySelector('input');
  const update = () => label.classList.toggle('checked', cb.checked);
  cb.addEventListener('change', update);
  update();
});

// ── YEAR PILLS ───────────────────────────────────────────
document.querySelectorAll('#yearPills .pill').forEach(btn => {
  btn.addEventListener('click', () => {
    state.year = btn.dataset.year;
    syncYearPills();
    applyAll();
  });
});

// ── TOP-N PILLS ──────────────────────────────────────────
document.querySelectorAll('#topNPills .pill').forEach(btn => {
  btn.addEventListener('click', () => {
    state.topN = parseInt(btn.dataset.n);
    syncTopNPills();
    applyAll();
  });
});

// ── REFRESH ──────────────────────────────────────────────
$('refreshBtn').addEventListener('click', () => {
  $('refreshBtn').classList.add('spinning');
  setTimeout(() => { $('refreshBtn').classList.remove('spinning'); applyAll(); }, 700);
});

// ── NAV ──────────────────────────────────────────────────
document.querySelectorAll('.nav-item').forEach(link => {
  link.addEventListener('click', () => {
    document.querySelectorAll('.nav-item').forEach(l=>l.classList.remove('active'));
    link.classList.add('active');
  });
});

// ── API STATUS ───────────────────────────────────────────
async function checkApi() {
  const dot = $('statusDot'); const txt = $('apiStatusText');
  try {
    await fetch('http://localhost:8000/health');
    dot.className='status-dot online'; txt.textContent='API Online';
  } catch {
    dot.className='status-dot offline'; txt.textContent='Demo Mode';
  }
}

// ── INIT ─────────────────────────────────────────────────
checkApi();
applyAll();

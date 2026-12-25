<%@ page language='java' contentType='text/html; charset=UTF-8' pageEncoding='UTF-8' isELIgnored="true" session="false" %>
<%@ include file="/WEB-INF/auth.jspf" %>
<%
  response.setHeader("Cache-Control", "no-store");
  boolean canLogin = loginEnabled();      // false when HOME_ID / HOME_PW are not set
  boolean loggedIn = isLoggedIn(request);
%>
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <meta name="theme-color" content="#12241F">
  <title>Server Dashboard</title>
  <link rel="shortcut icon" href="/favicon.ico" type="image/x-icon">
  <link rel="stylesheet" href="style/tailwind.css">
  <!-- Chart.js 4.4.0 official build (identical to npm package dist/chart.umd.js).
       integrity = SHA-384 of that file; the browser refuses to run it if the bytes differ. -->
  <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.js"
          integrity="sha384-FcQlsUOd0TJjROrBxhJdUhXTUgNJQxTMcxZe6nHbaEfFL1zjQ+bq/uRoBQxb0KMo"
          crossorigin="anonymous"></script>
  <style>
    /* ── Design tokens (design.md) ─────────────────────────────── */
    :root {
      --green-starbucks: #006241;   /* headings */
      --green-accent:    #00754A;   /* CTA, primary data */
      --green-house:     #1E3932;   /* deep bands */
      --green-header:    #12241F;   /* header band — darker than house green */
      --green-uplift:    #2b5148;   /* decorative */
      --green-light:     #d4e9e2;   /* pale mint wash */
      --neutral-warm:    #f2f0eb;   /* page canvas */
      --ceramic:         #edebe9;   /* zone separators */
      --white:           #ffffff;
      --text-black:      rgba(0,0,0,0.87);
      --text-black-soft: rgba(0,0,0,0.58);
      --text-white-soft: rgba(255,255,255,0.70);
      --hairline:        #e7e7e7;
      --red:             #c82014;   /* error / danger */
      --yellow:          #fbbc05;   /* warning */
      --yellow-text:     #9a6b00;   /* warning, darkened for legibility on white */
      --card-shadow: 0 0 0.5px rgba(0,0,0,0.14), 0 1px 1px rgba(0,0,0,0.24);
      --nav-shadow:  0 1px 3px rgba(0,0,0,0.1), 0 2px 2px rgba(0,0,0,0.06), 0 0 2px rgba(0,0,0,0.07);
    }

    /* Inconsolata (SIL OFL 1.1, font/Inconsolata-OFL.txt) — self-hosted so phones match PC.
       Variable font: one file covers weights 200–900. Latin only; Hangul falls back to the system font. */
    @font-face {
      font-family: 'Inconsolata';
      src: url('font/Inconsolata-Variable.woff2') format('woff2');
      font-weight: 200 900;
      font-style: normal;
      font-display: swap;
    }

    * { font-family: 'Inconsolata', 'Consolas', 'Monaco', 'Courier New', monospace; }
    body { background: var(--neutral-warm); color: var(--text-black); letter-spacing: -0.01em; }

    /* Header band (House Green) */
    .band-header { background: var(--green-header); color: #fff; box-shadow: var(--nav-shadow); }
    .band-header h1 { font-size: 24px; line-height: 1.5; font-weight: 600; letter-spacing: -0.16px; }
    .band-header .title-row { display: flex; align-items: center; gap: 14px; }
    .update-pill {
      border: 1px solid rgba(255,255,255,0.3); border-radius: 50px;
      padding: 7px 16px; font-size: 12px; color: var(--text-white-soft);
      display: flex; flex-wrap: wrap; gap: 4px 16px;
    }
    .update-pill b { color: #fff; font-weight: 600; }
    /* Phone: title left, button right, both edges lined up with the cards below */
    @media (max-width: 639px) {
      .band-header .title-row { width: 100%; justify-content: space-between; }
      .update-pill { width: 100%; border-radius: 12px; }
    }

    /* Cards */
    .card { background: var(--white); border-radius: 12px; box-shadow: var(--card-shadow); }
    .card-pad { padding: 16px; }
    .label { font-size: 12px; color: var(--text-black-soft); text-transform: uppercase; letter-spacing: 0.1em; }
    .meta  { font-size: 12px; color: var(--text-black-soft); }
    .stat-val { font-size: 24px; line-height: 1.3; font-weight: 600; }

    /* Section headings: weight + colour carry hierarchy */
    .section-title { font-size: 18px; font-weight: 600; color: var(--green-starbucks); letter-spacing: -0.16px; }
    .card-title    { font-size: 14px; font-weight: 600; color: var(--text-black); }

    /* Pills */
    .pill-mint { background: var(--green-light); color: var(--green-starbucks); border-radius: 50px; padding: 2px 10px; font-size: 12px; font-weight: 600; }
    .btn-outline {
      background: transparent; color: var(--green-accent); border: 1px solid var(--green-accent);
      border-radius: 50px; padding: 5px 16px; font-size: 13px; font-weight: 600;
      transition: all 0.2s ease;
    }
    .btn-outline:hover  { background: var(--green-accent); color: #fff; }
    .btn-outline:active { transform: scale(0.95); }

    /* Login / logout */
    [hidden] { display: none !important; }
    .btn-header {
      background: transparent; color: #fff; border: 1px solid #fff; border-radius: 50px;
      padding: 6px 16px; font-size: 13px; font-weight: 600; white-space: nowrap; transition: all 0.2s ease;
    }
    .btn-header:hover  { background: #fff; color: var(--green-header); }
    .btn-header:active, .btn-primary:active { transform: scale(0.95); }
    .btn-primary {
      background: var(--green-accent); color: #fff; border: 1px solid var(--green-accent);
      border-radius: 50px; padding: 5px 20px; font-size: 13px; font-weight: 600; transition: all 0.2s ease;
    }
    .btn-primary:disabled { opacity: 0.5; }
    .login-layer {
      margin: auto; padding: 24px; width: 340px; max-width: calc(100vw - 32px);
      border: 0; border-radius: 12px; background: var(--white); color: var(--text-black);
      box-shadow: 0 8px 32px rgba(0,0,0,0.3);
    }
    .login-layer::backdrop { background: rgba(0,0,0,0.5); }
    .login-layer label { display: block; margin-top: 16px; font-size: 13px; color: var(--text-black-soft); }
    /* 16px keeps iOS Safari from zooming in when the field gets focus */
    .login-layer input {
      display: block; width: 100%; margin-top: 4px; padding: 9px 12px; font-size: 16px;
      border: 1px solid #d6dbde; border-radius: 4px; background: #fff; color: var(--text-black);
    }
    .login-layer input:focus { outline: 2px solid var(--green-accent); outline-offset: -1px; }
    .login-error { min-height: 20px; margin-top: 12px; font-size: 13px; color: var(--red); }
    .login-actions { display: flex; justify-content: flex-end; gap: 8px; margin-top: 12px; }

    /* Status colours */
    .st-ok   { color: var(--green-accent); }
    .st-warn { color: var(--yellow-text); }
    .st-bad  { color: var(--red); }
    .st-info { color: var(--green-starbucks); }
    .bar-ok   { background: var(--green-accent); }
    .bar-warn { background: var(--yellow); }
    .bar-bad  { background: var(--red); }

    /* Progress bars */
    .track { width: 100%; height: 6px; background: rgba(0,0,0,0.06); border-radius: 50px; overflow: hidden; }
    .fill  { height: 100%; border-radius: 50px; }
    .bar { transition: width 0.6s ease; }

    /* Docker card */
    .docker-name { font-size: 15px; font-weight: 600; color: var(--green-starbucks); }
    .divider { border-top: 1px solid var(--hairline); }

    /* Log table */
    .log-table th { color: var(--text-black-soft); font-weight: 400; text-transform: uppercase; letter-spacing: 0.1em; font-size: 11px; }
    .log-table tr.row { border-top: 1px solid var(--hairline); }
    .log-table tr.row:hover { background: rgba(0,0,0,0.03); }
    .log-table tr.latest { background: rgba(212,233,226,0.45); }
    .log-table td.muted { color: var(--text-black-soft); }

    ::-webkit-scrollbar { width: 6px; height: 6px; }
    ::-webkit-scrollbar-track { background: var(--ceramic); }
    ::-webkit-scrollbar-thumb { background: rgba(0,0,0,0.2); border-radius: 50px; }
  </style>
</head>
<body class="min-h-screen">

<!-- Header band -->
<header class="band-header mb-6">
  <div class="max-w-screen-xl mx-auto px-4 py-5 md:px-6 flex flex-col sm:flex-row justify-between items-start sm:items-center gap-3">
    <div class="title-row">
      <h1>Server Dashboard</h1>
<% if (canLogin) { %>
      <button type="button" id="loginBtn" class="btn-header" onclick="openLogin()"<%= loggedIn ? " hidden" : "" %>>로그인</button>
      <button type="button" id="logoutBtn" class="btn-header" onclick="logout()"<%= loggedIn ? "" : " hidden" %>>로그아웃</button>
<% } %>
    </div>
    <div class="update-pill">
      <span>데이터 측정 <b id="lastUpdate">-</b></span>
      <span>마지막 확인 <b id="lastCheck">-</b></span>
      <span>다음 갱신 <b id="countdown">-</b></span>
    </div>
  </div>
</header>

<% if (canLogin) { %>
<!-- Login layer popup -->
<dialog id="loginLayer" class="login-layer" aria-labelledby="loginTitle">
  <form id="loginForm" onsubmit="submitLogin(event)">
    <h2 id="loginTitle" class="section-title">로그인</h2>
    <label>아이디
      <input type="text" id="loginId" autocomplete="username" autocapitalize="none" spellcheck="false" required>
    </label>
    <label>비밀번호
      <input type="password" id="loginPw" autocomplete="current-password" required>
    </label>
    <div id="loginError" class="login-error" role="alert"></div>
    <div class="login-actions">
      <button type="button" class="btn-outline" onclick="closeLogin()">취소</button>
      <button type="submit" id="loginSubmit" class="btn-primary">로그인</button>
    </div>
  </form>
</dialog>
<% } %>

<div class="max-w-screen-xl mx-auto px-4 pb-4 md:px-6">

  <!-- System Stats Cards -->
  <div class="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4 mb-6">
    <div class="card card-pad text-center">
      <div class="label mb-2">CPU</div>
      <div id="cpuVal" class="stat-val st-ok">-</div>
      <div class="track mt-2">
        <div id="cpuBar" class="fill bar bar-ok" style="width:0%"></div>
      </div>
    </div>
    <div class="card card-pad text-center">
      <div class="label mb-2">Temp</div>
      <div id="tempVal" class="stat-val st-ok">-</div>
      <div class="meta mt-2">celsius</div>
    </div>
    <div class="card card-pad text-center">
      <div class="label mb-2">Memory</div>
      <div id="memVal" class="stat-val st-ok">-</div>
      <div id="memDetail" class="meta mt-1">-</div>
      <div class="track mt-1">
        <div id="memBar" class="fill bar bar-ok" style="width:0%"></div>
      </div>
    </div>
    <div class="card card-pad text-center">
      <div class="label mb-2">Disk</div>
      <div id="diskVal" class="stat-val st-ok">-</div>
      <div id="diskDetail" class="meta mt-1">-</div>
      <div class="track mt-1">
        <div id="diskBar" class="fill bar bar-ok" style="width:0%"></div>
      </div>
    </div>
    <div class="card card-pad text-center">
      <div class="label mb-2">SSD</div>
      <div id="ssdVal" class="stat-val st-ok">-</div>
      <div id="ssdDetail" class="meta mt-1">-</div>
      <div class="track mt-1">
        <div id="ssdBar" class="fill bar bar-ok" style="width:0%"></div>
      </div>
    </div>
    <div class="card card-pad text-center">
      <div class="label mb-2">Uptime</div>
      <div id="uptimeVal" class="text-base font-bold st-info leading-snug">-</div>
      <div class="meta mt-1">online</div>
    </div>
  </div>

  <!-- Charts -->
  <div class="grid grid-cols-1 md:grid-cols-2 gap-4 mb-6">
    <div class="card card-pad">
      <div class="flex justify-between items-center mb-3">
        <h2 class="card-title">CPU Usage History</h2>
        <span class="pill-mint">24h</span>
      </div>
      <div style="position:relative; height:140px;">
        <canvas id="cpuChart"></canvas>
      </div>
    </div>
    <div class="card card-pad">
      <div class="flex justify-between items-center mb-3">
        <h2 class="card-title">Memory Usage History</h2>
        <span class="pill-mint">24h</span>
      </div>
      <div style="position:relative; height:140px;">
        <canvas id="memChart"></canvas>
      </div>
    </div>
  </div>

  <!-- Docker Containers -->
  <div class="mb-6">
    <h2 class="section-title mb-3">Docker Containers</h2>
    <div id="dockerGrid" class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-5 gap-4">
      <div class="card card-pad text-center meta col-span-full">
        loading...
      </div>
    </div>
  </div>

  <!-- System Log (logged-in users only) -->
  <div id="logCard" class="card mb-6"<%= loggedIn ? "" : " hidden" %>>
    <div class="flex justify-between items-center px-4 py-3 select-none">
      <h2 class="section-title">System Log</h2>
      <button type="button" id="logToggle" class="btn-outline" onclick="toggleLog()">접기</button>
    </div>
    <div id="logSection" class="divider">
      <div class="overflow-x-auto px-4 pb-4 pt-3">
        <table class="w-full text-xs log-table">
          <thead>
            <tr>
              <th class="text-left pb-2 pr-4 whitespace-nowrap">Date</th>
              <th class="text-right pb-2 pr-4">CPU</th>
              <th class="text-right pb-2 pr-4">Temp</th>
              <th class="text-right pb-2 pr-4">Memory</th>
              <th class="text-right pb-2 pr-4">Disk</th>
              <th class="text-right pb-2">SSD</th>
            </tr>
          </thead>
          <tbody id="logBody">
            <tr><td colspan="6" class="text-center meta py-4">loading...</td></tr>
          </tbody>
        </table>
      </div>
    </div>
  </div>

</div>

<script>
  let cpuChart = null;
  let memChart = null;
  var REFRESH_SEC = 600;   // normal refresh interval (matches the 10-min cron)
  var RETRY_SEC   = 60;    // retry interval after a failed fetch
  var nextRefreshAt = 0;
  var isRefreshing  = false;

  // ── Parsing ──────────────────────────────────────────────────────────────

  function parseDataHtml(text) {
    return text.split('<hr/>')
      .map(function(s) { return s.trim(); })
      .filter(function(s) { return s.length > 0; })
      .map(function(entry) {
        var dateM = entry.match(/Check Date:\s*([\d\-]+ [\d:]+)/);
        if (!dateM) return null;
        var cpuM    = entry.match(/CPU Usage:\s*([\d.]+)%/);
        var tempM   = entry.match(/CPU Temperature:\s*([\d.]+)/);
        var memM    = entry.match(/Memory Usage:\s*([\d*]+)\/([\d*]+)MB\s*\(([\d.]+)%\)/);
        var diskM   = entry.match(/Disk Usage:\s*([\d.A-Za-z*]+)\/([\d.A-Za-z*]+)\s*\((\d+)%\)/);
        var ssdM    = entry.match(/SSD Usage:\s*([\d.A-Za-z*]+)\/([\d.A-Za-z*]+)\s*\((\d+)%\)/);
        var upM     = entry.match(/Up-Time:\s*(.+?)<\/div>/);
        return {
          date:      dateM[1],
          cpu:       cpuM   ? parseFloat(cpuM[1])   : 0,
          temp:      tempM  ? parseFloat(tempM[1])  : 0,
          memUsed:   memM   ? memM[1]               : '-',
          memTotal:  memM   ? memM[2]               : '-',
          memPct:    memM   ? parseFloat(memM[3])   : 0,
          diskUsed:  diskM  ? diskM[1]              : '-',
          diskTotal: diskM  ? diskM[2]              : '-',
          diskPct:   diskM  ? parseInt(diskM[3])    : 0,
          ssdUsed:   ssdM   ? ssdM[1]              : '-',
          ssdTotal:  ssdM   ? ssdM[2]              : '-',
          ssdPct:    ssdM   ? parseInt(ssdM[3])     : 0,
          uptime:    upM    ? upM[1].replace(/<[^>]+>/g, '').trim() : '-'
        };
      })
      .filter(Boolean);
  }

  function parseDockerHtml(text) {
    var parser = new DOMParser();
    var doc = parser.parseFromString(text, 'text/html');
    return Array.from(doc.querySelectorAll('table')).map(function(table) {
      var data = {};
      table.querySelectorAll('tr').forEach(function(row) {
        var cells = row.querySelectorAll('td');
        if (cells.length === 2) {
          data[cells[0].textContent.trim()] = cells[1].textContent.trim();
        }
      });
      return data;
    }).filter(function(c) { return c['NAME']; });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  function statusLevel(pct, isTemp) {
    var badAt = isTemp ? 70 : 80;
    if (pct < 50)     return 'ok';
    if (pct < badAt)  return 'warn';
    return 'bad';
  }

  function statusTextClass(pct, isTemp) {
    return 'st-' + statusLevel(pct, isTemp);
  }

  function barColorClass(pct) {
    return 'bar-' + statusLevel(pct, false);
  }

  function fmtStartup(raw) {
    var months = { Jan:'01', Feb:'02', Mar:'03', Apr:'04', May:'05', Jun:'06',
                   Jul:'07', Aug:'08', Sep:'09', Oct:'10', Nov:'11', Dec:'12' };
    var m = raw.match(/(\w{3})\s+(\d{1,2})\s+(\d{2}:\d{2}:\d{2})\s+\S+\s+(\d{4})/);
    if (!m) return raw;
    return m[4] + '-' + (months[m[1]] || '??') + '-' + m[2].padStart(2, '0') + ' ' + m[3];
  }

  function fmtUptime(raw) {
    var wM = raw.match(/(\d+)\s*weeks?/);
    var dM = raw.match(/(\d+)\s*days?/);
    var hM = raw.match(/(\d+)\s*hours?/);
    var mM = raw.match(/(\d+)\s*minutes?/);
    var parts = [];
    if (wM) parts.push(wM[1] + 'w');
    if (dM) parts.push(dM[1] + 'd');
    if (hM) parts.push(hM[1] + 'h');
    if (!wM && !dM && mM) parts.push(mM[1] + 'm');
    return parts.length ? parts.join(' ') : raw;
  }

  function setCard(id, html, pct, isTemp) {
    var el = document.getElementById(id);
    if (!el) return;
    el.innerHTML = html;
    var cls = statusTextClass(pct, isTemp);
    el.className = 'stat-val ' + cls;
  }

  function setBar(id, pct) {
    var el = document.getElementById(id);
    if (!el) return;
    el.style.width = Math.min(pct, 100) + '%';
    el.className = 'fill bar ' + barColorClass(pct);
  }

  // ── Render Stats ─────────────────────────────────────────────────────────

  function renderStats(cur) {
    var upEl = document.getElementById('lastUpdate');
    if (upEl) upEl.textContent = cur.date;

    setCard('cpuVal',  cur.cpu + '%',                  cur.cpu, false);
    setCard('tempVal', cur.temp.toFixed(1) + '°C',      cur.temp, true);
    setCard('memVal',  cur.memPct.toFixed(1) + '%',     cur.memPct, false);
    setCard('diskVal', cur.diskPct + '%',               cur.diskPct, false);
    setCard('ssdVal',  cur.ssdPct + '%',                cur.ssdPct, false);

    var memDetail = document.getElementById('memDetail');
    if (memDetail) memDetail.textContent = cur.memUsed + '/' + cur.memTotal + 'MB';
    var diskDetail = document.getElementById('diskDetail');
    if (diskDetail) diskDetail.textContent = cur.diskUsed + '/' + cur.diskTotal;
    var ssdDetail = document.getElementById('ssdDetail');
    if (ssdDetail) ssdDetail.textContent = cur.ssdUsed + '/' + cur.ssdTotal;
    var uptimeEl = document.getElementById('uptimeVal');
    if (uptimeEl) uptimeEl.textContent = fmtUptime(cur.uptime);

    setBar('cpuBar',  cur.cpu);
    setBar('memBar',  cur.memPct);
    setBar('diskBar', cur.diskPct);
    setBar('ssdBar',  cur.ssdPct);
  }

  // ── Render Docker ─────────────────────────────────────────────────────────

  function renderDocker(containers) {
    var grid = document.getElementById('dockerGrid');
    if (!containers.length) {
      grid.innerHTML = '<div class="card card-pad col-span-full text-center meta">No containers found</div>';
      return;
    }
    grid.innerHTML = containers.map(function(c) {
      var name    = c['NAME'] || '-';
      var cpuPct  = parseFloat(c['CPU%'])  || 0;
      var memPct  = parseFloat(c['MEM%'])  || 0;
      var memStr  = c['MEM USAGE / LIMIT'] || '-';
      var netStr  = c['NET I/O']           || '-';
      var blkStr  = c['BLOCK I/O']         || '-';
      var startStr = fmtStartup(c['STARTUP'] || '');
      var cpuCls  = statusTextClass(cpuPct);
      var memCls  = statusTextClass(memPct);
      var cpuBar  = barColorClass(cpuPct);
      var memBar  = barColorClass(memPct);
      var cpuW    = Math.min(cpuPct, 100).toFixed(1);
      var memW    = Math.min(memPct, 100).toFixed(1);

      return '<div class="card card-pad">'
        + '<div class="docker-name mb-3 truncate" title="' + name + '">' + name + '</div>'
        + '<div class="space-y-2.5">'
        + '<div>'
        + '<div class="flex justify-between text-xs mb-1">'
        + '<span class="label">CPU</span>'
        + '<span class="' + cpuCls + ' font-bold">' + (c['CPU%'] || '-') + '</span>'
        + '</div>'
        + '<div class="track">'
        + '<div class="fill ' + cpuBar + ' bar" style="width:' + cpuW + '%"></div>'
        + '</div>'
        + '</div>'
        + '<div>'
        + '<div class="flex justify-between text-xs mb-1">'
        + '<span class="label">MEM</span>'
        + '<span class="' + memCls + ' font-bold">' + (c['MEM%'] || '-') + '</span>'
        + '</div>'
        + '<div class="track">'
        + '<div class="fill ' + memBar + ' bar" style="width:' + memW + '%"></div>'
        + '</div>'
        + '</div>'
        + '<div class="pt-1 space-y-1">'
        + '<div class="meta truncate" title="' + memStr + '">'
        + '<span class="font-bold">Mem </span>' + memStr
        + '</div>'
        + '<div class="meta truncate" title="' + netStr + '">'
        + '<span class="font-bold">Net </span>' + netStr
        + '</div>'
        + '<div class="meta truncate" title="' + blkStr + '">'
        + '<span class="font-bold">Blk </span>' + blkStr
        + '</div>'
        + '<div class="meta truncate divider pt-1 mt-1" title="' + startStr + '">'
        + '<span class="font-bold">Start </span>' + startStr
        + '</div>'
        + '</div>'
        + '</div>'
        + '</div>';
    }).join('');
  }

  // ── Render Log ────────────────────────────────────────────────────────────

  function renderLog(history) {
    var body = document.getElementById('logBody');
    if (!history.length) {
      body.innerHTML = '<tr><td colspan="6" class="text-center meta py-4">No data</td></tr>';
      return;
    }
    body.innerHTML = history.map(function(e, i) {
      var rowCls = i === 0 ? 'latest' : '';
      var cpuCls  = statusTextClass(e.cpu);
      var tempCls = statusTextClass(e.temp, true);
      var memCls  = statusTextClass(e.memPct);
      return '<tr class="row ' + rowCls + '">'
        + '<td class="py-1.5 pr-4 whitespace-nowrap muted">' + e.date + '</td>'
        + '<td class="py-1.5 pr-4 text-right ' + cpuCls + '">' + e.cpu + '%</td>'
        + '<td class="py-1.5 pr-4 text-right ' + tempCls + '">' + e.temp.toFixed(1) + '°C</td>'
        + '<td class="py-1.5 pr-4 text-right ' + memCls + '">' + e.memPct.toFixed(1) + '%</td>'
        + '<td class="py-1.5 pr-4 text-right muted">' + e.diskPct + '%</td>'
        + '<td class="py-1.5 text-right muted">' + e.ssdPct + '%</td>'
        + '</tr>';
    }).join('');
  }

  // ── Charts ────────────────────────────────────────────────────────────────

  // Same font stack as the page (see @font-face in <style>).
  var CHART_FONT = "'Inconsolata', 'Consolas', 'Monaco', 'Courier New', monospace";

  // Charts are drawn on a canvas, which does not re-render when a web font finishes
  // loading. Redraw once the font is ready so the first paint isn't stuck on a fallback.
  if (document.fonts && document.fonts.ready) {
    document.fonts.ready.then(function() {
      if (cpuChart) cpuChart.update('none');
      if (memChart) memChart.update('none');
    });
  }

  var chartBaseOptions = {
    responsive: true,
    maintainAspectRatio: false,
    animation: false,
    plugins: {
      legend: { display: false },
      tooltip: {
        mode: 'index',
        intersect: false,
        backgroundColor: '#1E3932',
        titleColor: 'rgba(255,255,255,0.70)',
        bodyColor: '#ffffff',
        borderWidth: 0,
        cornerRadius: 12,
        padding: 10
      }
    },
    scales: {
      x: {
        grid: { color: 'rgba(0,0,0,0.06)', drawBorder: false },
        ticks: { color: 'rgba(0,0,0,0.58)', maxTicksLimit: 8, font: { size: 10 }, maxRotation: 0 }
      },
      y: {
        min: 0, max: 100,
        grid: { color: 'rgba(0,0,0,0.06)', drawBorder: false },
        ticks: { color: 'rgba(0,0,0,0.58)', font: { size: 10 }, callback: function(v) { return v + '%'; } }
      }
    },
    interaction: { mode: 'nearest', axis: 'x', intersect: false }
  };

  function initCharts(history) {
    // Chart.js missing (e.g. blocked by the integrity check) -> skip charts, keep the rest working.
    if (typeof Chart !== 'function') {
      console.error('Chart.js not loaded - charts skipped');
      return;
    }
    Chart.defaults.font.family = CHART_FONT;
    var chron = history.slice().reverse();
    var data144 = chron.slice(-144);
    var labels   = data144.map(function(e) { return e.date.slice(5, 16); });
    var cpuData  = data144.map(function(e) { return e.cpu; });
    var memData  = data144.map(function(e) { return e.memPct; });

    if (cpuChart) {
      cpuChart.data.labels = labels;
      cpuChart.data.datasets[0].data = cpuData;
      cpuChart.update('none');
    } else {
      cpuChart = new Chart(document.getElementById('cpuChart'), {
        type: 'line',
        data: {
          labels: labels,
          datasets: [{
            label: 'CPU %',
            data: cpuData,
            borderColor: '#00754A',
            backgroundColor: 'rgba(0,117,74,0.10)',
            borderWidth: 1.5,
            pointRadius: 1.5,
            pointHoverRadius: 4,
            tension: 0.3,
            fill: true
          }]
        },
        options: chartBaseOptions
      });
    }

    if (memChart) {
      memChart.data.labels = labels;
      memChart.data.datasets[0].data = memData;
      memChart.update('none');
    } else {
      memChart = new Chart(document.getElementById('memChart'), {
        type: 'line',
        data: {
          labels: labels,
          datasets: [{
            label: 'MEM %',
            data: memData,
            borderColor: '#1E3932',
            backgroundColor: 'rgba(30,57,50,0.10)',
            borderWidth: 1.5,
            pointRadius: 1.5,
            pointHoverRadius: 4,
            tension: 0.3,
            fill: true
          }]
        },
        options: chartBaseOptions
      });
    }
  }

  // ── Countdown ─────────────────────────────────────────────────────────────
  // Counts down to a fixed wall-clock deadline instead of decrementing a counter,
  // so background-tab timer throttling cannot make it drift.

  function scheduleRefresh(delaySec) {
    nextRefreshAt = Date.now() + delaySec * 1000;
    tickCountdown();
  }

  function tickCountdown() {
    var el = document.getElementById('countdown');
    if (isRefreshing) {
      if (el) el.textContent = '갱신 중...';
      return;
    }
    var remain = Math.max(0, Math.ceil((nextRefreshAt - Date.now()) / 1000));
    var m = Math.floor(remain / 60);
    var s = remain % 60;
    if (el) el.textContent = m + '분 ' + (s < 10 ? '0' : '') + s + '초';
    if (remain <= 0) refresh();
  }

  setInterval(tickCountdown, 1000);

  // When the tab becomes visible again, refresh right away if a refresh is overdue.
  document.addEventListener('visibilitychange', function() {
    if (!document.hidden) tickCountdown();
  });

  // ── Log Toggle ────────────────────────────────────────────────────────────

  function toggleLog() {
    var section = document.getElementById('logSection');
    var toggle  = document.getElementById('logToggle');
    if (section.style.display === 'none') {
      section.style.display = '';
      toggle.textContent = '접기';
    } else {
      section.style.display = 'none';
      toggle.textContent = '펼치기';
    }
  }

  // ── Login / Logout ────────────────────────────────────────────────────────
  // The server decides what is masked. After login/logout the page is reloaded, so no
  // unmasked value can stay behind on screen or in memory.

  function postAuth(params) {
    return fetch('auth.jsp', {
      method: 'POST',
      headers: { 'X-Requested-With': 'fetch' },
      body: new URLSearchParams(params)
    });
  }

  var isLoggedIn = false;

  function showLoginState(loggedIn) {
    isLoggedIn = loggedIn;
    document.getElementById('logCard').hidden = !loggedIn;
    var inBtn  = document.getElementById('loginBtn');
    var outBtn = document.getElementById('logoutBtn');
    if (!inBtn || !outBtn) return;
    inBtn.hidden  = loggedIn;
    outBtn.hidden = !loggedIn;
  }

  function openLogin() {
    document.getElementById('loginForm').reset();
    document.getElementById('loginError').textContent = '';
    document.getElementById('loginLayer').showModal();
    document.getElementById('loginId').focus();
  }

  function closeLogin() {
    document.getElementById('loginLayer').close();
  }

  function submitLogin(ev) {
    ev.preventDefault();
    var btn = document.getElementById('loginSubmit');
    var err = document.getElementById('loginError');
    var pw  = document.getElementById('loginPw');
    btn.disabled = true;
    err.textContent = '';
    postAuth({ action: 'login', id: document.getElementById('loginId').value, pw: pw.value })
      .then(function(r) {
        if (r.ok) { location.reload(); return; }
        btn.disabled = false;
        pw.value = '';
        pw.focus();
        err.textContent = r.status === 401 ? '아이디 또는 비밀번호가 맞지 않습니다.'
          : r.status === 429 ? '여러 번 틀렸습니다. ' + Math.ceil((Number(r.headers.get('Retry-After')) || 60) / 60) + '분 뒤에 다시 시도해 주세요.'
          : '로그인할 수 없습니다. 잠시 후 다시 시도해 주세요.';
      })
      .catch(function() {
        btn.disabled = false;
        err.textContent = '서버에 연결할 수 없습니다.';
      });
  }

  function logout() {
    postAuth({ action: 'logout' }).then(function(r) {
      if (!r.ok) throw new Error('HTTP ' + r.status);
      location.reload();
    }).catch(function() {
      alert('로그아웃하지 못했습니다. 다시 시도해 주세요.');
    });
  }

  // ── Main Refresh ──────────────────────────────────────────────────────────

  function fetchText(url) {
    return fetch(url).then(function(r) {
      if (!r.ok) throw new Error(url + ' HTTP ' + r.status);
      showLoginState(r.headers.get('X-Logged-In') === '1');   // session may have expired
      return r.text();
    });
  }

  function nowStr() {
    var d = new Date();
    var p = function(n) { return (n < 10 ? '0' : '') + n; };
    return p(d.getHours()) + ':' + p(d.getMinutes()) + ':' + p(d.getSeconds());
  }

  function refresh() {
    if (isRefreshing) return;          // never fire overlapping requests
    isRefreshing = true;
    tickCountdown();
    Promise.all([
      fetchText('stats.jsp?type=data'),
      fetchText('stats.jsp?type=docker')
    ]).then(function(results) {
      var history    = parseDataHtml(results[0]);
      var containers = parseDockerHtml(results[1]);
      if (history.length) {
        renderStats(history[0]);
        renderLog(isLoggedIn ? history : []);
        initCharts(history);
      }
      renderDocker(containers);
      var chk = document.getElementById('lastCheck');
      if (chk) chk.textContent = nowStr();
      isRefreshing = false;
      scheduleRefresh(REFRESH_SEC);
    }).catch(function(err) {
      console.error('Refresh error:', err);
      var chk = document.getElementById('lastCheck');
      if (chk) chk.textContent = '실패 ' + nowStr();
      isRefreshing = false;
      scheduleRefresh(RETRY_SEC);      // retry sooner after a failure
    });
  }

  refresh();
</script>
</body>
</html>

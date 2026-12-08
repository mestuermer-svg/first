const MAX_ACTIVE_PER_AGENT = 30;
const STORAGE_KEY_BASE = 'gitlabor_docs_pitwall_base';
const STORAGE_KEY_PAGED = 'gitlabor_docs_pitwall_paged_mode';

const state = {
  baseUrl: '',
  pagedMode: true,
  activeTab: 'panelEval',
  evalSubView: 'summary',
  evalSummaryPage: 0,
  evalProtoPage: 0,
  evalData: null,

  logs: [],
  logsPage: 0,
  selectedLogIndex: -1,
  logDetailTab: 'meta',
  logDetailPage: 0,
  selectedTaskLogText: '',
  activeProtoTaskId: '',

  protoDialogRecord: null,
  protoDialogTaskLog: '',
  protoDialogTab: 'info',
  protoDialogPage: 0,

  docsHits: [],
  docsHitsPage: 0,
  selectedDocHitIndex: 0,
  docSectionData: null,
  docTextPage: 0,

  autoTimer: null,
  resizeRaf: 0,
};

function loadPagedModePref() {
  const saved = localStorage.getItem(STORAGE_KEY_PAGED);
  return saved === null ? true : saved === '1';
}

function applyPagedMode() {
  document.body.classList.toggle('paged-mode', state.pagedMode);
  const btn = document.getElementById('btnTogglePagedMode');
  if (btn) {
    btn.textContent = state.pagedMode ? '📄 Seiten-Modus: AN' : '📜 Scroll-Modus: AN';
    btn.setAttribute('aria-pressed', String(state.pagedMode));
    btn.className = `btn ${state.pagedMode ? 'primary' : 'secondary'}`;
  }
}

function detectDefaultBaseUrl() {
  const saved = (localStorage.getItem(STORAGE_KEY_BASE) || '').trim();
  if (saved) return saved.replace(/\/+$/, '');
  if (window.location.protocol === 'http:' || window.location.protocol === 'https:') {
    return '';
  }
  return 'http://192.168.178.86';
}

function apiUrl(path) {
  return `${state.baseUrl}${path}`;
}

function normalizeIsoForParse(rawTs) {
  let s = String(rawTs ?? '').trim();
  if (!s) return '';
  if (/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}/.test(s)) {
    s = `${s.slice(0, 10)}T${s.slice(11)}`;
  }
  return s;
}

function parseTimestampNs(rawTs) {
  if (rawTs == null) return 0n;
  if (typeof rawTs === 'number' && Number.isFinite(rawTs)) {
    return BigInt(Math.round(rawTs * 1_000_000)) * 1000n;
  }
  const iso = normalizeIsoForParse(rawTs);
  if (!iso) return 0n;

  if (typeof globalThis.Temporal !== 'undefined') {
    try {
      const hasOffset = /(?:Z|[+-]\d{2}:?\d{2})$/i.test(iso);
      const instantIso = hasOffset ? iso : `${iso}+01:00`;
      return globalThis.Temporal.Instant.from(instantIso).epochNanoseconds;
    } catch {
      // Fallback below
    }
  }

  const ms = Date.parse(iso.replace(/\.(\d{3})\d+/, '.$1'));
  return Number.isFinite(ms) ? BigInt(Math.trunc(ms)) * 1_000_000n : 0n;
}

function sortAndCapPerAgent(entries, maxPerAgent = MAX_ACTIVE_PER_AGENT) {
  const cap = Math.max(1, Math.min(MAX_ACTIVE_PER_AGENT, Number(maxPerAgent) || MAX_ACTIVE_PER_AGENT));
  const sorted = (entries || []).toSorted((a, b) => {
    const diff = parseTimestampNs(b.timestamp) - parseTimestampNs(a.timestamp);
    return diff > 0n ? 1 : diff < 0n ? -1 : 0;
  });
  const counts = {};
  const result = [];
  for (const entry of sorted) {
    const ag = String(entry.agent || entry.agent_id || 'unknown').toLowerCase();
    const cur = counts[ag] ?? 0;
    if (cur >= cap) continue;
    counts[ag] = cur + 1;
    result.push(entry);
  }
  return result;
}

function formatTs(rawTs, fallbackLocal = '') {
  const target = String(fallbackLocal || rawTs || '').trim();
  if (!target) return '-';
  return target.replace('T', ' ').slice(0, 19);
}

function badgeClassForStatus(statusText) {
  const s = String(statusText || '').toLowerCase();
  if (s.includes('succ') || s === 'ok' || s.includes('approv') || s.includes('done')) return 'ok';
  if (s.includes('err') || s.includes('fail') || s.includes('block') || s.includes('reject')) return 'err';
  return 'warn';
}

function el(tag, className = '', text = null) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  if (text !== null && text !== undefined) node.textContent = String(text);
  return node;
}

async function fetchJson(path, timeoutMs = 15_000) {
  const res = await fetch(apiUrl(path), { signal: AbortSignal.timeout(timeoutMs) });
  if (!res.ok) {
    let msg = `HTTP ${res.status}`;
    try {
      const errBody = await res.json();
      if (errBody?.detail) msg += `: ${errBody.detail}`;
    } catch {
      // ignore non-json error body
    }
    throw new Error(msg);
  }
  return await res.json();
}

function computeItemCapacity(containerEl, itemHeightPx, overheadPx = 8, fallback = 6) {
  if (!state.pagedMode) return 10_000;
  const h = containerEl?.clientHeight || 0;
  if (h <= overheadPx + itemHeightPx) return h > 0 ? 1 : fallback;
  return Math.max(1, Math.floor((h - overheadPx) / itemHeightPx));
}

function slicePage(items, pageIndex, pageSize) {
  const total = items.length;
  const size = Math.max(1, pageSize);
  const totalPages = Math.max(1, Math.ceil(total / size));
  const safePage = Math.max(0, Math.min(totalPages - 1, pageIndex));
  const start = safePage * size;
  const end = Math.min(total, start + size);
  return {
    page: safePage,
    totalPages,
    total,
    start,
    end,
    slice: items.slice(start, end),
  };
}

function renderPagerBar(navEl, meta, onPageChange, itemLabel = 'Einträge') {
  if (!navEl) return;
  if (!state.pagedMode && meta.totalPages <= 1) {
    navEl.hidden = true;
    navEl.replaceChildren();
    return;
  }
  navEl.hidden = false;

  const infoText = meta.total === 0
    ? `0 ${itemLabel}`
    : `Seite ${meta.page + 1} / ${meta.totalPages} · ${meta.start + 1}–${meta.end} von ${meta.total} ${itemLabel}`;

  const btnPrev = el('button', 'btn secondary', '◀ Vorherige Seite');
  btnPrev.type = 'button';
  btnPrev.disabled = meta.page <= 0;
  btnPrev.addEventListener('click', () => onPageChange(meta.page - 1));

  const btnNext = el('button', 'btn primary', 'Nächste Seite ▶');
  btnNext.type = 'button';
  btnNext.disabled = meta.page >= meta.totalPages - 1;
  btnNext.addEventListener('click', () => onPageChange(meta.page + 1));

  const info = el('span', 'pager-info', infoText);
  const btns = el('div', 'pager-btns');
  btns.append(btnPrev, btnNext);
  navEl.replaceChildren(info, btns);
}

function paginateTextToContainer(text, containerEl, reservedPx = 0) {
  const raw = String(text ?? '').trim() || '(leer)';
  if (!state.pagedMode) {
    return { pages: [raw], totalLines: raw.split(/\r?\n/).length };
  }
  const widthPx = Math.max(280, (containerEl?.clientWidth || 620) - 36);
  const heightPx = Math.max(90, (containerEl?.clientHeight || 340) - reservedPx - 24);
  const charsPerLine = Math.max(36, Math.floor(widthPx / 7.5));
  const linesPerPage = Math.max(5, Math.floor(heightPx / 17.6));

  const wrapped = [];
  for (const para of raw.split(/\r?\n/)) {
    if (!para.length) {
      wrapped.push('');
      continue;
    }
    for (let i = 0; i < para.length; i += charsPerLine) {
      wrapped.push(para.slice(i, i + charsPerLine));
    }
  }

  const pages = [];
  for (let i = 0; i < wrapped.length; i += linesPerPage) {
    pages.push(wrapped.slice(i, i + linesPerPage).join('\n'));
  }
  return {
    pages: pages.length ? pages : ['(leer)'],
    totalLines: wrapped.length,
  };
}

function switchTab(panelId) {
  state.activeTab = panelId;
  for (const btn of document.querySelectorAll('.tab-btn')) {
    const active = btn.dataset.panel === panelId;
    btn.classList.toggle('active', active);
    btn.setAttribute('aria-selected', String(active));
  }
  for (const panel of document.querySelectorAll('.tab-panel')) {
    const active = panel.id === panelId;
    panel.classList.toggle('active', active);
    panel.hidden = !active;
    if (active) panel.setAttribute('tabindex', '0');
    else panel.removeAttribute('tabindex');
  }
  window.requestAnimationFrame(() => rerenderVisibleView());
}

function switchEvalSubView(viewName) {
  state.evalSubView = viewName;
  const isSummary = viewName === 'summary';
  const sumPanel = document.getElementById('evalSummaryPanel');
  const protoPanel = document.getElementById('evalProtoPanel');
  const btnSum = document.getElementById('btnEvalSubSummary');
  const btnProto = document.getElementById('btnEvalSubProto');

  sumPanel.hidden = state.pagedMode ? !isSummary : false;
  protoPanel.hidden = state.pagedMode ? isSummary : false;
  btnSum.className = `btn ${isSummary ? 'primary' : 'secondary'}`;
  btnSum.setAttribute('aria-pressed', String(isSummary));
  btnProto.className = `btn ${!isSummary ? 'primary' : 'secondary'}`;
  btnProto.setAttribute('aria-pressed', String(!isSummary));

  renderEvaluationsViews();
}

function renderEvaluations(ev) {
  state.evalData = ev;
  const kpis = ev.kpis || {};
  document.getElementById('kpiTotal').textContent = String(kpis.total ?? 0);
  document.getElementById('kpiOk').textContent = String(kpis.verified_success ?? 0);
  document.getElementById('kpiGaps').textContent = String(kpis.gaps ?? 0);
  document.getElementById('kpiArchGaps').textContent = `Archiv: ${kpis.archived_gaps ?? 0}`;
  document.getElementById('kpiErr').textContent = String(kpis.errors ?? 0);
  document.getElementById('kpiWindowSub').textContent = `Stand: ${formatTs(ev.generated_at)} · Neueste oben`;

  const counts = ev.db_stats?.counts || {};
  const dbPill = document.getElementById('dbStatsPill');
  dbPill.textContent = `🗄️ DB: ${counts.log_entries ?? '-'} Logs · ${counts.tools_catalog ?? '-'} Tools · ${counts.character_profiles ?? '-'} Rollen`;
  dbPill.className = `pill ${counts.log_entries != null ? 'ok' : 'warn'}`;

  const coord = ev.coordination?.state || {};
  const lt = coord.light?.last_task_id || '-';
  const rt = coord.rig?.last_task_id || '-';
  document.getElementById('coordPill').textContent = `🤝 Light: ${lt} | Rig: ${rt}`;

  renderEvaluationsViews();
}

function renderEvaluationsViews() {
  const ev = state.evalData;
  if (!ev) return;

  // 1) Agenten-Übersicht (paginiert nach verfügbarer Höhe)
  const tbody = document.getElementById('agentEvalBody');
  const tableWrap = document.getElementById('evalTableWrap');
  const summaries = ev.agent_summaries || [];
  if (!summaries.length) {
    const tr = el('tr');
    const td = el('td', 'muted', 'Keine aktiven Agenten-Auswertungen gefunden.');
    td.colSpan = 10;
    tr.appendChild(td);
    tbody.replaceChildren(tr);
    renderPagerBar(document.getElementById('evalAgentPagerBar'), slicePage([], 0, 1), () => {}, 'Agenten');
  } else {
    const rowPx = (tableWrap?.clientWidth || 900) < 680 ? 230 : 38;
    const overheadPx = rowPx > 100 ? 12 : 44;
    const rowCap = computeItemCapacity(tableWrap, rowPx, overheadPx, 7);
    const meta = slicePage(summaries, state.evalSummaryPage, rowCap);
    state.evalSummaryPage = meta.page;

    const rows = meta.slice.map((row) => {
      const tr = el('tr');
      tr.appendChild(el('th', '', `@${row.agent}`));
      tr.appendChild(el('td', '', `${Math.min(MAX_ACTIVE_PER_AGENT, row.active_logs_count ?? 0)} / ${MAX_ACTIVE_PER_AGENT}`));
      tr.appendChild(el('td', '', `${row.tasks_count ?? 0} / ${row.logfiles_count ?? 0}`));
      tr.appendChild(el('td', '', String(row.log_success_count ?? 0)));
      tr.appendChild(el('td', '', String(row.log_error_count ?? 0)));
      tr.appendChild(el('td', '', String(row.open_gaps_count ?? row.protocol_gaps ?? 0)));
      tr.appendChild(el('td', '', row.success_rate_pct != null ? `${row.success_rate_pct}%` : '-'));
      tr.appendChild(el('td', '', row.active_character_id || '-'));
      tr.appendChild(el('td', '', formatTs(row.latest_timestamp, row.latest_timestamp_local)));
      const stTd = el('td');
      stTd.appendChild(el('span', `badge ${badgeClassForStatus(row.latest_status)}`, row.latest_status || '-'));
      tr.appendChild(stTd);

      tr.addEventListener('click', () => {
        const sel = document.getElementById('logAgentFilter');
        if ([...sel.options].some((o) => o.value === row.agent)) sel.value = row.agent;
        switchTab('panelLogs');
        void loadLogs();
      });
      return tr;
    });
    tbody.replaceChildren(...rows);
    renderPagerBar(
      document.getElementById('evalAgentPagerBar'),
      meta,
      (nextPage) => {
        state.evalSummaryPage = nextPage;
        renderEvaluationsViews();
      },
      'Agenten',
    );
  }

  // 2) Leitstand-Protokoll (paginiert nach verfügbarer Höhe)
  const protoEntries = sortAndCapPerAgent(ev.recent_protocol || [], MAX_ACTIVE_PER_AGENT);
  document.getElementById('protoEvalCountPill').textContent = `${protoEntries.length} Einträge (max. 30/Agent)`;
  const protoBox = document.getElementById('protoEvalList');
  if (!protoEntries.length) {
    protoBox.replaceChildren(el('div', 'muted', 'Keine Protokoll-Auswertungen vorhanden.'));
    renderPagerBar(document.getElementById('evalProtoPagerBar'), slicePage([], 0, 1), () => {}, 'Protokolle');
    return;
  }

  const cardCap = computeItemCapacity(protoBox, 86, 8, 4);
  const protoMeta = slicePage(protoEntries, state.evalProtoPage, cardCap);
  state.evalProtoPage = protoMeta.page;

  const cards = protoMeta.slice.map((item) => {
    const btn = el('button', 'log-card');
    btn.type = 'button';

    const top = el('div', 'log-card-top');
    const chain = Array.isArray(item.chain) && item.chain.length ? ` (${item.chain.join(' → ')})` : '';
    top.appendChild(el('strong', '', `${item.task_id || '-'}${chain}`));
    top.appendChild(el('span', `badge ${badgeClassForStatus(item.final_status)}`, item.final_status || 'Unknown'));

    const meta = el('div', 'log-card-meta');
    meta.appendChild(el('span', '', `🧰 ${item.tool_used || item.executed_handler || '-'} | 🖥️ ${item.hardware_node || '-'}`));
    meta.appendChild(el('span', '', formatTs(item.timestamp)));

    const prev = el('div', 'log-card-preview', item.summary || item.prompt || '-');
    btn.append(top, meta, prev);
    btn.addEventListener('click', () => void openProtoDrill(item.task_id));
    return btn;
  });
  protoBox.replaceChildren(...cards);
  renderPagerBar(
    document.getElementById('evalProtoPagerBar'),
    protoMeta,
    (nextPage) => {
      state.evalProtoPage = nextPage;
      renderEvaluationsViews();
    },
    'Protokolle',
  );
}

async function loadEvaluations() {
  const conn = document.getElementById('connPill');
  try {
    const data = await fetchJson('/api/logs/evaluations?per_agent_limit=30', 22_000);
    conn.textContent = `🟢 Pitwall verbunden (${state.baseUrl || window.location.host})`;
    conn.className = 'pill ok';
    renderEvaluations(data);
  } catch (err) {
    conn.textContent = `🔴 Pitwall nicht erreichbar: ${err.message}`;
    conn.className = 'pill err';
  }
}

async function loadLogs() {
  const ag = document.getElementById('logAgentFilter').value || 'all';
  const kd = document.getElementById('logKindFilter').value || 'all';
  const st = document.getElementById('logStatusFilter').value || 'all';
  const q = document.getElementById('logSearchInput').value.trim();
  const limitInput = document.getElementById('perAgentLimitInput');
  const perAgent = Math.max(1, Math.min(MAX_ACTIVE_PER_AGENT, Number(limitInput.value) || MAX_ACTIVE_PER_AGENT));
  limitInput.value = String(perAgent);

  const listBox = document.getElementById('logsListBox');
  listBox.replaceChildren(el('div', 'muted', 'Lade Agenten-Logs aus Pitwall…'));
  document.getElementById('logsSourceHint').textContent = '/api/logs/history';

  const qs = new URLSearchParams({
    agent: ag,
    kind: kd,
    status: st,
    q,
    limit: '240',
    per_agent_limit: String(perAgent),
  });
  try {
    const data = await fetchJson(`/api/logs/history?${qs.toString()}`, 22_000);
    const capped = sortAndCapPerAgent(data.entries || [], perAgent);
    state.logs = capped;
    state.logsPage = 0;
    state.selectedLogIndex = capped.length ? 0 : -1;
    document.getElementById('logsCountPill').textContent = `${capped.length} Einträge (max. ${perAgent}/Agent · Neueste oben)`;
    renderLogsList();
    if (capped.length) void selectLogEntry(0);
    else renderLogDetailPane();
  } catch (err) {
    listBox.replaceChildren(el('div', 'muted', `Fehler beim Laden: ${err.message}`));
  }
}

async function runFtsSearch() {
  const q = document.getElementById('ftsQueryInput').value.trim();
  if (!q) return;
  const limitInput = document.getElementById('perAgentLimitInput');
  const perAgent = Math.max(1, Math.min(MAX_ACTIVE_PER_AGENT, Number(limitInput.value) || MAX_ACTIVE_PER_AGENT));
  const listBox = document.getElementById('logsListBox');
  listBox.replaceChildren(el('div', 'muted', `Durchsuche leitstand.db per FTS5 nach "${q}"…`));
  document.getElementById('logsSourceHint').textContent = '/api/leitstand/db/search';

  try {
    const qs = new URLSearchParams({ q, per_agent_limit: String(perAgent) });
    const data = await fetchJson(`/api/leitstand/db/search?${qs.toString()}`, 15_000);
    const rows = (data.results || []).map((r) => ({
      ...r,
      agent: r.agent || r.agent_id || '-',
      kind: r.source_kind || 'db',
      action: r.tool_used || r.source_kind || 'FTS5',
      hardware_node: r.reported_via || 'leitstand.db',
      output: r.summary || r.problem_reason || '',
    }));
    const capped = sortAndCapPerAgent(rows, perAgent);
    state.logs = capped;
    state.logsPage = 0;
    state.selectedLogIndex = capped.length ? 0 : -1;
    document.getElementById('logsCountPill').textContent = `${capped.length} FTS5-Treffer (max. ${perAgent}/Agent)`;
    renderLogsList();
    if (capped.length) void selectLogEntry(0);
    else renderLogDetailPane();
  } catch (err) {
    listBox.replaceChildren(el('div', 'muted', `FTS5-Fehler: ${err.message}`));
  }
}

function renderLogsList() {
  const listBox = document.getElementById('logsListBox');
  if (!state.logs.length) {
    listBox.replaceChildren(el('div', 'muted', 'Keine passenden Log-Einträge gefunden.'));
    renderPagerBar(document.getElementById('logsPagerBar'), slicePage([], 0, 1), () => {}, 'Logs');
    return;
  }

  const cap = computeItemCapacity(listBox, 86, 8, 4);
  const meta = slicePage(state.logs, state.logsPage, cap);
  state.logsPage = meta.page;

  const nodes = meta.slice.map((entry, localIdx) => {
    const globalIdx = meta.start + localIdx;
    const btn = el('button', `log-card${globalIdx === state.selectedLogIndex ? ' selected' : ''}`);
    btn.type = 'button';

    const top = el('div', 'log-card-top');
    top.appendChild(el('strong', '', `@${entry.agent || '-'} · ${entry.action || entry.task_id || '-'}`));
    top.appendChild(el('span', `badge ${badgeClassForStatus(entry.status)}`, entry.status || '-'));

    const metaRow = el('div', 'log-card-meta');
    metaRow.appendChild(el('span', '', `🖥️ ${entry.hardware_node || '-'}`));
    metaRow.appendChild(el('span', '', formatTs(entry.timestamp, entry.timestamp_local)));

    const previewTxt = String(entry.prompt || entry.output || '').replace(/\s+/g, ' ').slice(0, 110);
    const prev = el('div', 'log-card-preview', previewTxt || '(ohne Vorschautext)');
    btn.append(top, metaRow, prev);

    btn.addEventListener('click', () => {
      void selectLogEntry(globalIdx);
      renderLogsList();
    });
    return btn;
  });

  listBox.replaceChildren(...nodes);
  renderPagerBar(
    document.getElementById('logsPagerBar'),
    meta,
    (nextPage) => {
      state.logsPage = nextPage;
      const firstOnPage = nextPage * cap;
      if (firstOnPage < state.logs.length) void selectLogEntry(firstOnPage);
      renderLogsList();
    },
    'Logs',
  );
}

function switchLogDetailTab(tabName) {
  state.logDetailTab = tabName;
  state.logDetailPage = 0;
  const map = [
    ['btnLogTabMeta', 'meta'],
    ['btnLogTabOutput', 'output'],
    ['btnLogTabTaskLog', 'tasklog'],
  ];
  for (const [id, key] of map) {
    const b = document.getElementById(id);
    if (!b) continue;
    const active = key === tabName;
    b.className = `btn ${active ? 'primary' : 'secondary'}`;
    b.setAttribute('aria-pressed', String(active));
  }
  renderLogDetailPane();
}

async function selectLogEntry(idx) {
  state.selectedLogIndex = idx;
  state.selectedTaskLogText = '';
  state.logDetailPage = 0;
  renderLogDetailPane();

  const entry = state.logs[idx];
  if (entry && entry.kind === 'task' && entry.task_id && entry.agent) {
    try {
      const detail = await fetchJson(
        `/api/logs/task/${encodeURIComponent(entry.agent)}/${encodeURIComponent(entry.task_id)}`,
        10_000,
      );
      if (state.selectedLogIndex === idx && detail?.task_log) {
        state.selectedTaskLogText = String(detail.task_log);
        renderLogDetailPane();
      }
    } catch {
      // Optionales Task-Logfile
    }
  }
}

function renderLogDetailPane() {
  const entry = state.logs[state.selectedLogIndex];
  const box = document.getElementById('logsDetailBox');
  const pagerNav = document.getElementById('logDetailPagerBar');
  const protoBtn = document.getElementById('btnOpenProtoDrill');

  if (!entry) {
    protoBtn.hidden = true;
    box.replaceChildren(el('div', 'muted', 'Links einen Log-Eintrag wählen.'));
    renderPagerBar(pagerNav, slicePage([], 0, 1), () => {}, 'Textseiten');
    return;
  }

  state.activeProtoTaskId = entry.task_id || '';
  protoBtn.hidden = !state.activeProtoTaskId;

  const fragments = [];
  let textToPaginate = '';
  let textTitle = '';
  let reservedPx = 0;

  if (state.logDetailTab === 'meta') {
    const kv = el('div', 'kv-box');
    const fields = [
      ['Agent / Task-ID', `@${entry.agent || '-'} · ${entry.task_id || '-'}`],
      ['Zeit (lokal / roh)', `${formatTs(entry.timestamp, entry.timestamp_local)} (${entry.timestamp || '-'})`],
      ['Status / Aktion', `${entry.status || '-'} (${entry.action || '-'})`],
      ['Knoten / Absender', `${entry.hardware_node || '-'} · ${entry.sender || '-'} (${entry.requester || '-'})`],
      ['Quelldatei', entry.source_file || '-'],
    ];
    for (const [k, v] of fields) {
      kv.appendChild(el('span', '', `${k}:`));
      kv.appendChild(el('strong', '', v));
    }
    fragments.push(kv);
    reservedPx = 152;
    textTitle = 'Auftrag / Prompt';
    textToPaginate = entry.prompt || '(kein Prompt hinterlegt — wechsle zu „Ergebnis“)';
  } else if (state.logDetailTab === 'output') {
    textTitle = `Ausgabe / Ergebnis (@${entry.agent} · ${entry.task_id || '-'})`;
    textToPaginate = entry.output || '(keine Ausgabe hinterlegt)';
    reservedPx = 22;
  } else {
    textTitle = `Task-Log (${entry.task_id || '-'}.log)`;
    textToPaginate = state.selectedTaskLogText || '(kein separates Task-Logfile vorhanden)';
    reservedPx = 22;
  }

  const textMeta = paginateTextToContainer(textToPaginate, box, reservedPx);
  const pageInfo = slicePage(textMeta.pages, state.logDetailPage, 1);
  state.logDetailPage = pageInfo.page;

  fragments.push(el('div', 'muted', textTitle));
  const pre = el('pre', 'log-pre');
  pre.tabIndex = 0;
  pre.appendChild(el('code', '', pageInfo.slice[0] || '(leer)'));
  fragments.push(pre);

  box.replaceChildren(...fragments);
  renderPagerBar(
    pagerNav,
    pageInfo,
    (nextPage) => {
      state.logDetailPage = nextPage;
      renderLogDetailPane();
    },
    'Textseiten',
  );
}

function switchProtoDialogTab(tabName) {
  state.protoDialogTab = tabName;
  state.protoDialogPage = 0;
  const map = [
    ['btnDlgViewInfo', 'info'],
    ['btnDlgViewSummary', 'summary'],
    ['btnDlgViewRaw', 'raw'],
  ];
  for (const [id, key] of map) {
    const b = document.getElementById(id);
    if (!b) continue;
    const active = key === tabName;
    b.className = `btn ${active ? 'primary' : 'secondary'}`;
    b.setAttribute('aria-pressed', String(active));
  }
  renderProtoDialogBody();
}

function renderProtoDialogBody() {
  const body = document.getElementById('protoDialogBody');
  const pagerNav = document.getElementById('protoDialogPagerBar');
  const rec = state.protoDialogRecord;
  if (!rec) {
    renderPagerBar(pagerNav, slicePage([], 0, 1), () => {}, 'Seiten');
    return;
  }

  if (state.protoDialogTab === 'info') {
    const kv = el('div', 'kv-box');
    const items = [
      ['Kette', Array.isArray(rec.chain) ? rec.chain.join(' → ') : '-'],
      ['Final Status', `${rec.final_status || '-'} (${rec.error_code || 'NONE'})`],
      ['Leitstand bestätigt', String(rec.leitstand_confirmed ?? '-')],
      ['Werkzeug / Handler', rec.tool_used || rec.executed_handler || '-'],
      ['Hardware-Knoten', rec.hardware_node || '-'],
      ['Zeitstempel', formatTs(rec.timestamp)],
      ['Backup', rec.backup_file || '-'],
    ];
    for (const [k, v] of items) {
      kv.appendChild(el('span', '', `${k}:`));
      kv.appendChild(el('strong', '', v));
    }
    body.replaceChildren(kv);
    renderPagerBar(pagerNav, slicePage([], 0, 1), () => {}, 'Seiten');
    return;
  }

  const txt = state.protoDialogTab === 'summary'
    ? `${rec.prompt ? `Prompt:\n${rec.prompt}\n\n` : ''}Summary:\n${rec.summary || '-'}`
    : (state.protoDialogTaskLog || '(kein Roh-Log vorhanden)');
  const textMeta = paginateTextToContainer(txt, body, 16);
  const pageInfo = slicePage(textMeta.pages, state.protoDialogPage, 1);
  state.protoDialogPage = pageInfo.page;

  const pre = el('pre', 'log-pre');
  pre.appendChild(el('code', '', pageInfo.slice[0] || '(leer)'));
  body.replaceChildren(pre);
  renderPagerBar(
    pagerNav,
    pageInfo,
    (nextPage) => {
      state.protoDialogPage = nextPage;
      renderProtoDialogBody();
    },
    'Textseiten',
  );
}

async function openProtoDrill(taskId) {
  if (!taskId) return;
  const dlg = document.getElementById('protoDetailDialog');
  const body = document.getElementById('protoDialogBody');
  document.getElementById('protoDialogTitle').textContent = `Leitstand-Diagnose: ${taskId}`;
  state.protoDialogRecord = null;
  state.protoDialogTaskLog = '';
  body.replaceChildren(el('div', 'muted', 'Lade Detaildiagnose aus Pitwall…'));
  dlg.showModal();

  try {
    const d = await fetchJson(`/api/leitstand/protocol/${encodeURIComponent(taskId)}`, 15_000);
    state.protoDialogRecord = d.record || {};
    state.protoDialogTaskLog = d.task_log || '';
    switchProtoDialogTab('info');
  } catch (err) {
    body.replaceChildren(el('div', 'muted', `Kein Leitstand-Eintrag für ${taskId}: ${err.message}`));
    renderPagerBar(document.getElementById('protoDialogPagerBar'), slicePage([], 0, 1), () => {}, 'Seiten');
  }
}

async function searchDocs() {
  const q = document.getElementById('docsQueryInput').value.trim() || 'BERICHT_VERBUNDTEST';
  const cat = document.getElementById('docsCategorySelect').value || 'all';
  const box = document.getElementById('docsResultsBox');
  box.replaceChildren(el('div', 'muted', 'Suche in Wissensdatenbank…'));

  try {
    const qs = new URLSearchParams({ q, category: cat, limit: '30' });
    const data = await fetchJson(`/api/docs/search?${qs.toString()}`, 10_000);
    const hits = data.results || [];
    state.docsHits = hits;
    state.docsHitsPage = 0;
    state.selectedDocHitIndex = 0;
    document.getElementById('docsResultCountPill').textContent = `${hits.length} Treffer`;
    renderDocsHits();
    if (hits.length) void readDocSection(hits[0].doc_id, hits[0].section_id);
  } catch (err) {
    box.replaceChildren(el('div', 'muted', `Doku-Suche fehlgeschlagen: ${err.message}`));
  }
}

function renderDocsHits() {
  const box = document.getElementById('docsResultsBox');
  if (!state.docsHits.length) {
    box.replaceChildren(el('div', 'muted', 'Keine Doku-Treffer gefunden.'));
    renderPagerBar(document.getElementById('docsHitsPagerBar'), slicePage([], 0, 1), () => {}, 'Treffer');
    return;
  }

  const cap = computeItemCapacity(box, 86, 8, 4);
  const meta = slicePage(state.docsHits, state.docsHitsPage, cap);
  state.docsHitsPage = meta.page;

  const cards = meta.slice.map((hit, localIdx) => {
    const globalIdx = meta.start + localIdx;
    const btn = el('button', `log-card${globalIdx === state.selectedDocHitIndex ? ' selected' : ''}`);
    btn.type = 'button';

    const top = el('div', 'log-card-top');
    top.appendChild(el('strong', '', hit.title || hit.doc_id));
    top.appendChild(el('span', 'badge ok', hit.category || 'doku'));

    const metaRow = el('div', 'log-card-meta');
    metaRow.appendChild(el('span', '', `${hit.section_id}: ${hit.heading || ''}`));
    metaRow.appendChild(el('span', '', `Score ${hit.score ?? '-'}`));

    btn.append(top, metaRow, el('div', 'log-card-preview', hit.snippet || ''));
    btn.addEventListener('click', () => {
      state.selectedDocHitIndex = globalIdx;
      renderDocsHits();
      void readDocSection(hit.doc_id, hit.section_id);
    });
    return btn;
  });

  box.replaceChildren(...cards);
  renderPagerBar(
    document.getElementById('docsHitsPagerBar'),
    meta,
    (nextPage) => {
      state.docsHitsPage = nextPage;
      const firstIdx = nextPage * cap;
      if (firstIdx < state.docsHits.length) {
        state.selectedDocHitIndex = firstIdx;
        const h = state.docsHits[firstIdx];
        void readDocSection(h.doc_id, h.section_id);
      }
      renderDocsHits();
    },
    'Treffer',
  );
}

async function readDocSection(docId, sectionId) {
  const titleEl = document.getElementById('docsReaderTitle');
  const metaEl = document.getElementById('docsReaderMeta');
  const box = document.getElementById('docsReaderBox');
  box.replaceChildren(el('div', 'muted', 'Lade Doku-Abschnitt…'));

  try {
    const qs = new URLSearchParams({ doc: docId, section: sectionId || '', max_chars: '24000' });
    const data = await fetchJson(`/api/docs/read?${qs.toString()}`, 10_000);
    state.docSectionData = data;
    state.docTextPage = 0;
    titleEl.textContent = `${data.title || docId} — ${data.heading || sectionId || ''}`;
    metaEl.textContent = `${data.doc_id} · ${data.section_id || '-'}`;
    renderDocReaderControls();
    renderDocReaderBody();
  } catch (err) {
    box.replaceChildren(el('div', 'muted', `Abschnitt nicht ladbar: ${err.message}`));
    renderPagerBar(document.getElementById('docsTextPagerBar'), slicePage([], 0, 1), () => {}, 'Seiten');
  }
}

function renderDocReaderControls() {
  const data = state.docSectionData;
  const sel = document.getElementById('docsSectionSelect');
  const btnPrev = document.getElementById('btnDocPrevSec');
  const btnNext = document.getElementById('btnDocNextSec');
  const sections = data?.available_sections || [];

  const opts = sections.map((sec) => {
    const o = document.createElement('option');
    o.value = sec.section_id;
    o.textContent = `${sec.section_id}: ${sec.heading}`;
    o.selected = sec.section_id === data.section_id;
    return o;
  });
  sel.replaceChildren(...opts);

  const curIdx = sections.findIndex((s) => s.section_id === data.section_id);
  btnPrev.disabled = curIdx <= 0;
  btnNext.disabled = curIdx < 0 || curIdx >= sections.length - 1;
}

function renderDocReaderBody() {
  const data = state.docSectionData;
  const box = document.getElementById('docsReaderBox');
  const pagerNav = document.getElementById('docsTextPagerBar');
  if (!data) {
    renderPagerBar(pagerNav, slicePage([], 0, 1), () => {}, 'Seiten');
    return;
  }

  const textMeta = paginateTextToContainer(data.content || '(leer)', box, 8);
  const pageInfo = slicePage(textMeta.pages, state.docTextPage, 1);
  state.docTextPage = pageInfo.page;

  const pre = el('pre', 'log-pre');
  pre.tabIndex = 0;
  pre.appendChild(el('code', '', pageInfo.slice[0] || '(leer)'));
  box.replaceChildren(pre);

  renderPagerBar(
    pagerNav,
    pageInfo,
    (nextPage) => {
      state.docTextPage = nextPage;
      renderDocReaderBody();
    },
    'Doku-Seiten',
  );
}

function rerenderVisibleView() {
  if (state.activeTab === 'panelEval') renderEvaluationsViews();
  else if (state.activeTab === 'panelLogs') {
    renderLogsList();
    renderLogDetailPane();
  } else if (state.activeTab === 'panelDocs') {
    renderDocsHits();
    renderDocReaderBody();
  }
}

async function refreshAll() {
  await Promise.all([loadEvaluations(), loadLogs()]);
}

function resetAutoTimer() {
  if (state.autoTimer) {
    window.clearInterval(state.autoTimer);
    state.autoTimer = null;
  }
  const chk = document.getElementById('chkAutoRefresh');
  if (chk.checked) {
    state.autoTimer = window.setInterval(() => void refreshAll(), 15_000);
  }
}

function setupTabKeyboardNav() {
  const tabBtns = [...document.querySelectorAll('.tab-btn')];
  for (let i = 0; i < tabBtns.length; i += 1) {
    const btn = tabBtns[i];
    btn.addEventListener('click', () => {
      switchTab(btn.dataset.panel);
      if (btn.dataset.panel === 'panelDocs' && !document.getElementById('docsResultsBox').dataset.loaded) {
        document.getElementById('docsResultsBox').dataset.loaded = '1';
        void searchDocs();
      }
    });
    btn.addEventListener('keydown', (ev) => {
      let nextIdx = -1;
      if (ev.key === 'ArrowRight') nextIdx = (i + 1) % tabBtns.length;
      else if (ev.key === 'ArrowLeft') nextIdx = (i - 1 + tabBtns.length) % tabBtns.length;
      else if (ev.key === 'Home') nextIdx = 0;
      else if (ev.key === 'End') nextIdx = tabBtns.length - 1;
      if (nextIdx >= 0) {
        ev.preventDefault();
        tabBtns[nextIdx].focus();
        tabBtns[nextIdx].click();
      }
    });
  }
}

function init() {
  state.pagedMode = loadPagedModePref();
  applyPagedMode();

  state.baseUrl = detectDefaultBaseUrl();
  const baseInput = document.getElementById('pitwallBaseInput');
  baseInput.value = state.baseUrl;

  if (state.baseUrl) {
    document.getElementById('linkPitwallUi').href = `${state.baseUrl}/pitwall/`;
    document.getElementById('linkWebHub').href = `${state.baseUrl}/`;
  }

  document.getElementById('btnTogglePagedMode').addEventListener('click', () => {
    state.pagedMode = !state.pagedMode;
    localStorage.setItem(STORAGE_KEY_PAGED, state.pagedMode ? '1' : '0');
    applyPagedMode();
    switchEvalSubView(state.evalSubView);
    rerenderVisibleView();
  });

  document.getElementById('btnToggleSourceCfg').addEventListener('click', (ev) => {
    const wrap = document.getElementById('sourceConfigWrap');
    const nextOpen = wrap.hidden;
    wrap.hidden = !nextOpen;
    ev.currentTarget.setAttribute('aria-expanded', String(nextOpen));
  });

  setupTabKeyboardNav();

  document.getElementById('btnEvalSubSummary').addEventListener('click', () => switchEvalSubView('summary'));
  document.getElementById('btnEvalSubProto').addEventListener('click', () => switchEvalSubView('proto'));

  document.getElementById('btnLogTabMeta').addEventListener('click', () => switchLogDetailTab('meta'));
  document.getElementById('btnLogTabOutput').addEventListener('click', () => switchLogDetailTab('output'));
  document.getElementById('btnLogTabTaskLog').addEventListener('click', () => switchLogDetailTab('tasklog'));

  document.getElementById('btnDlgViewInfo').addEventListener('click', () => switchProtoDialogTab('info'));
  document.getElementById('btnDlgViewSummary').addEventListener('click', () => switchProtoDialogTab('summary'));
  document.getElementById('btnDlgViewRaw').addEventListener('click', () => switchProtoDialogTab('raw'));

  document.getElementById('docsSectionSelect').addEventListener('change', (ev) => {
    if (state.docSectionData?.doc_id && ev.target.value) {
      void readDocSection(state.docSectionData.doc_id, ev.target.value);
    }
  });
  document.getElementById('btnDocPrevSec').addEventListener('click', () => {
    const secs = state.docSectionData?.available_sections || [];
    const idx = secs.findIndex((s) => s.section_id === state.docSectionData?.section_id);
    if (idx > 0) void readDocSection(state.docSectionData.doc_id, secs[idx - 1].section_id);
  });
  document.getElementById('btnDocNextSec').addEventListener('click', () => {
    const secs = state.docSectionData?.available_sections || [];
    const idx = secs.findIndex((s) => s.section_id === state.docSectionData?.section_id);
    if (idx >= 0 && idx < secs.length - 1) void readDocSection(state.docSectionData.doc_id, secs[idx + 1].section_id);
  });

  document.getElementById('btnApplyBase').addEventListener('click', () => {
    const val = baseInput.value.trim().replace(/\/+$/, '');
    localStorage.setItem(STORAGE_KEY_BASE, val);
    state.baseUrl = detectDefaultBaseUrl();
    if (state.baseUrl) {
      document.getElementById('linkPitwallUi').href = `${state.baseUrl}/pitwall/`;
      document.getElementById('linkWebHub').href = `${state.baseUrl}/`;
    }
    void refreshAll();
  });

  document.getElementById('btnRefreshAll').addEventListener('click', () => void refreshAll());
  document.getElementById('chkAutoRefresh').addEventListener('change', resetAutoTimer);

  document.getElementById('logsFilterForm').addEventListener('submit', (ev) => {
    ev.preventDefault();
    void loadLogs();
  });
  for (const id of ['logAgentFilter', 'logKindFilter', 'logStatusFilter', 'perAgentLimitInput']) {
    document.getElementById(id).addEventListener('change', () => void loadLogs());
  }

  document.getElementById('ftsSearchForm').addEventListener('submit', (ev) => {
    ev.preventDefault();
    void runFtsSearch();
  });

  document.getElementById('docsSearchForm').addEventListener('submit', (ev) => {
    ev.preventDefault();
    void searchDocs();
  });

  document.getElementById('btnOpenProtoDrill').addEventListener('click', () => {
    if (state.activeProtoTaskId) void openProtoDrill(state.activeProtoTaskId);
  });

  if (typeof ResizeObserver !== 'undefined') {
    const ro = new ResizeObserver(() => {
      if (state.resizeRaf) window.cancelAnimationFrame(state.resizeRaf);
      state.resizeRaf = window.requestAnimationFrame(() => rerenderVisibleView());
    });
    for (const sel of ['.main-wrap', '#evalTableWrap', '#protoEvalList', '#logsListBox', '#logsDetailBox', '#docsResultsBox', '#docsReaderBox']) {
      const target = document.querySelector(sel);
      if (target) ro.observe(target);
    }
  }

  switchEvalSubView('summary');
  resetAutoTimer();
  void refreshAll();
}

init();

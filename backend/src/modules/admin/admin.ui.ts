export const ADMIN_PANEL_HTML = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Vitafolio Super Admin Panel</title>
  <style>
    :root {
      --bg: #0b101b;
      --surface: #121a2b;
      --surface-2: #182338;
      --border: #26344f;
      --text: #eef3ff;
      --muted: #98a6c4;
      --primary: #f59e0b;
      --primary-hover: #d97706;
      --danger: #ef4444;
      --success: #10b981;
      --info: #3b82f6;
      --warn: #f97316;
      --radius: 14px;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: Inter, ui-sans-serif, system-ui, -apple-system, Segoe UI, Roboto, sans-serif;
      background: var(--bg);
      color: var(--text);
      min-height: 100vh;
    }
    .hidden { display: none !important; }
    .btn {
      border: 1px solid var(--border);
      background: var(--surface-2);
      color: var(--text);
      padding: 9px 14px;
      border-radius: 10px;
      font-weight: 600;
      font-size: 13px;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      gap: 6px;
    }
    .btn:hover { filter: brightness(1.1); }
    .btn-primary {
      background: var(--primary);
      border-color: var(--primary);
      color: #111827;
    }
    .btn-danger {
      background: rgba(239,68,68,.15);
      border-color: rgba(239,68,68,.4);
      color: #fca5a5;
    }
    .btn-sm { padding: 6px 10px; font-size: 12px; }
    input, select, textarea {
      width: 100%;
      background: #0d1422;
      color: var(--text);
      border: 1px solid var(--border);
      border-radius: 10px;
      padding: 10px 12px;
      font-size: 14px;
      font-family: inherit;
    }
    input:focus, select:focus, textarea:focus {
      outline: 2px solid rgba(245,158,11,.4);
      border-color: var(--primary);
    }
    label { display: block; font-size: 12px; color: var(--muted); margin-bottom: 6px; font-weight: 600; }
    .login-wrap {
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .login-card {
      width: 100%;
      max-width: 420px;
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 18px;
      padding: 28px;
      box-shadow: 0 24px 60px rgba(0,0,0,.45);
    }
    .login-card h1 { margin: 0 0 6px; font-size: 22px; }
    .login-card p { margin: 0 0 20px; color: var(--muted); font-size: 14px; }
    .field { margin-bottom: 14px; }
    .alert {
      padding: 10px 12px;
      border-radius: 10px;
      font-size: 13px;
      margin-bottom: 14px;
      background: rgba(239,68,68,.15);
      border: 1px solid rgba(239,68,68,.4);
      color: #fecaca;
    }
    .layout { display: flex; min-height: 100vh; }
    .sidebar {
      width: 240px;
      background: var(--surface);
      border-right: 1px solid var(--border);
      padding: 20px 14px;
      display: flex;
      flex-direction: column;
      gap: 6px;
    }
    .brand {
      font-weight: 800;
      font-size: 18px;
      padding: 8px 12px 18px;
      border-bottom: 1px solid var(--border);
      margin-bottom: 10px;
      display: flex;
      align-items: center;
      justify-content: space-between;
    }
    .brand span { color: var(--primary); }
    .nav-btn {
      text-align: left;
      background: transparent;
      border: 1px solid transparent;
      color: var(--muted);
      padding: 10px 12px;
      border-radius: 10px;
      font-weight: 600;
      cursor: pointer;
      font-size: 14px;
    }
    .nav-btn.active {
      background: rgba(245,158,11,.14);
      border-color: rgba(245,158,11,.35);
      color: var(--primary);
    }
    .main { flex: 1; padding: 24px 28px; overflow-x: auto; }
    .topbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 16px;
      margin-bottom: 22px;
      flex-wrap: wrap;
    }
    .topbar h2 { margin: 0; font-size: 22px; }
    .grid-4 {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(190px, 1fr));
      gap: 14px;
      margin-bottom: 22px;
    }
    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: var(--radius);
      padding: 18px;
    }
    .kpi-label { font-size: 12px; color: var(--muted); font-weight: 600; }
    .kpi-val { font-size: 28px; font-weight: 800; margin-top: 6px; }
    .split {
      display: grid;
      grid-template-columns: 380px 1fr;
      gap: 18px;
      align-items: start;
    }
    @media (max-width: 1024px) {
      .layout { flex-direction: column; }
      .sidebar { width: 100%; flex-direction: row; overflow-x: auto; }
      .split { grid-template-columns: 1fr; }
    }
    .tpl-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(230px, 1fr));
      gap: 14px;
    }
    .tpl-card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: var(--radius);
      overflow: hidden;
      display: flex;
      flex-direction: column;
    }
    .tpl-img {
      height: 190px;
      background: #0d1422;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 10px;
    }
    .tpl-img img { max-width: 100%; max-height: 100%; object-fit: contain; border-radius: 6px; }
    .tpl-body { padding: 14px; flex: 1; display: flex; flex-direction: column; gap: 8px; }
    .badge {
      display: inline-block;
      padding: 3px 8px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 700;
      text-transform: uppercase;
    }
    .b-green { background: rgba(16,185,129,.18); color: #6ee7b7; }
    .b-gray { background: rgba(148,163,184,.18); color: #cbd5e1; }
    .b-red { background: rgba(239,68,68,.2); color: #fca5a5; }
    .b-orange { background: rgba(249,115,22,.2); color: #fdba74; }
    .b-blue { background: rgba(59,130,246,.2); color: #93c5fd; }
    table { width: 100%; border-collapse: collapse; font-size: 13px; }
    th, td {
      text-align: left;
      padding: 11px 10px;
      border-bottom: 1px solid var(--border);
      vertical-align: top;
    }
    th { color: var(--muted); font-size: 12px; font-weight: 700; }
    .filters { display: flex; gap: 10px; flex-wrap: wrap; margin-bottom: 14px; }
    .filters > * { max-width: 200px; }
    .modal-backdrop {
      position: fixed;
      inset: 0;
      background: rgba(0,0,0,.68);
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
      z-index: 50;
    }
    .modal {
      width: 100%;
      max-width: 680px;
      max-height: 90vh;
      overflow-y: auto;
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 16px;
      padding: 22px;
    }
    pre {
      background: #090e18;
      border: 1px solid var(--border);
      border-radius: 10px;
      padding: 12px;
      overflow-x: auto;
      font-size: 12px;
      color: #cbd5e1;
      white-space: pre-wrap;
    }
    .row-actions { display: flex; gap: 6px; flex-wrap: wrap; }
    .preview-box {
      border: 1px dashed var(--border);
      border-radius: 10px;
      padding: 10px;
      text-align: center;
      background: #0d1422;
      margin-top: 8px;
    }
    .preview-box img { max-height: 140px; max-width: 100%; object-fit: contain; }
  </style>
</head>
<body>
  <div id="loginView" class="login-wrap">
    <form id="loginForm" class="login-card">
      <h1>Vitafolio <span style="color:var(--primary)">Super Admin</span></h1>
      <p>Sign in with your super admin credentials to manage offline resume templates and application bug reports.</p>
      <div id="loginError" class="alert hidden"></div>
      <div class="field">
        <label for="loginEmail">Email</label>
        <input id="loginEmail" type="email" required placeholder="admin@vitafolio.local" />
      </div>
      <div class="field">
        <label for="loginPassword">Password</label>
        <input id="loginPassword" type="password" required placeholder="••••••••" />
      </div>
      <button type="submit" class="btn btn-primary" style="width:100%;justify-content:center;">Sign In to Admin Panel</button>
    </form>
  </div>

  <div id="appView" class="layout hidden">
    <aside class="sidebar">
      <div class="brand">Vitafolio <span>Admin</span></div>
      <button class="nav-btn active" data-tab="overview">Overview</button>
      <button class="nav-btn" data-tab="templates">Resume Templates</button>
      <button class="nav-btn" data-tab="bugs">Bugs &amp; Reports</button>
      <button class="nav-btn" data-tab="users">Users</button>
      <div style="margin-top:auto;padding-top:14px;border-top:1px solid var(--border);">
        <div id="adminEmailLabel" style="font-size:12px;color:var(--muted);margin-bottom:8px;word-break:break-all;"></div>
        <button id="logoutBtn" class="btn btn-danger btn-sm" style="width:100%;justify-content:center;">Sign Out</button>
      </div>
    </aside>

    <main class="main">
      <div class="topbar">
        <h2 id="pageTitle">Overview</h2>
        <button id="refreshBtn" class="btn">Refresh Data</button>
      </div>

      <section id="tab-overview">
        <div class="grid-4" id="kpiGrid"></div>
        <div class="card">
          <h3 style="margin-top:0;">Recent Critical / Open Bugs</h3>
          <div id="overviewBugs">Loading...</div>
        </div>
      </section>

      <section id="tab-templates" class="hidden">
        <div class="split">
          <form id="templateForm" class="card">
            <h3 style="margin-top:0;">Upload Resume Template</h3>
            <p style="color:var(--muted);font-size:12px;margin-top:-6px;">Uploaded templates are synced by the mobile app and cached for offline use.</p>
            <div id="tplFormMsg" class="alert hidden"></div>
            <div class="field">
              <label for="tplName">Template Name *</label>
              <input id="tplName" required placeholder="e.g. Aurora Executive" />
            </div>
            <div class="field">
              <label for="tplSlug">Slug *</label>
              <input id="tplSlug" required placeholder="e.g. aurora-executive" />
            </div>
            <div class="field">
              <label for="tplDesc">Description *</label>
              <textarea id="tplDesc" rows="2" required placeholder="Short summary of the template layout"></textarea>
            </div>
            <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
              <div class="field">
                <label for="tplCategory">Category</label>
                <select id="tplCategory">
                  <option value="professional">Professional</option>
                  <option value="ats">ATS</option>
                  <option value="executive">Executive</option>
                  <option value="academic">Academic</option>
                </select>
              </div>
              <div class="field">
                <label for="tplRenderer">Base PDF Renderer</label>
                <select id="tplRenderer">
                  <option value="modern">Modern</option>
                  <option value="ats">ATS</option>
                  <option value="executive">Executive</option>
                  <option value="creative">Creative</option>
                  <option value="minimal">Minimal</option>
                </select>
              </div>
            </div>
            <div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">
              <div class="field">
                <label for="tplAts">ATS Rating (1-5)</label>
                <input id="tplAts" type="number" min="1" max="5" value="5" />
              </div>
              <div class="field">
                <label for="tplColor">Accent Color</label>
                <input id="tplColor" type="color" value="#1565C0" style="height:40px;padding:4px;" />
              </div>
            </div>
            <div class="field">
              <label for="tplFile">Template Preview Image (PNG / JPG / WebP) *</label>
              <input id="tplFile" type="file" accept="image/png,image/jpeg,image/webp" required />
              <div id="tplPreviewBox" class="preview-box hidden"><img id="tplPreviewImg" alt="Preview" /></div>
            </div>
            <div style="display:flex;gap:14px;margin-bottom:14px;font-size:13px;">
              <label style="display:flex;align-items:center;gap:6px;margin:0;color:var(--text);">
                <input id="tplActive" type="checkbox" checked style="width:auto;" /> Active
              </label>
              <label style="display:flex;align-items:center;gap:6px;margin:0;color:var(--text);">
                <input id="tplPhoto" type="checkbox" style="width:auto;" /> Requires Photo
              </label>
            </div>
            <button type="submit" class="btn btn-primary" style="width:100%;justify-content:center;">Upload Template</button>
          </form>

          <div>
            <div class="tpl-grid" id="templatesGrid"></div>
          </div>
        </div>
      </section>

      <section id="tab-bugs" class="hidden">
        <div class="card">
          <div class="filters">
            <select id="bugFilterStatus">
              <option value="all">All Statuses</option>
              <option value="open">Open</option>
              <option value="investigating">Investigating</option>
              <option value="resolved">Resolved</option>
              <option value="dismissed">Dismissed</option>
            </select>
            <select id="bugFilterSeverity">
              <option value="all">All Severities</option>
              <option value="critical">Critical</option>
              <option value="high">High</option>
              <option value="medium">Medium</option>
              <option value="low">Low</option>
            </select>
            <select id="bugFilterSource">
              <option value="all">All Sources</option>
              <option value="auto">Auto-Captured</option>
              <option value="user">User Report</option>
            </select>
            <input id="bugSearch" placeholder="Search bugs..." />
          </div>
          <div style="overflow-x:auto;">
            <table>
              <thead>
                <tr>
                  <th>Severity</th>
                  <th>Title &amp; Context</th>
                  <th>Source</th>
                  <th>Hits</th>
                  <th>Status</th>
                  <th>Last Seen</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody id="bugsTableBody"></tbody>
            </table>
          </div>
        </div>
      </section>

      <section id="tab-users" class="hidden">
        <div class="card" style="overflow-x:auto;">
          <table>
            <thead>
              <tr>
                <th>Name</th>
                <th>Email</th>
                <th>Role</th>
                <th>Verified</th>
                <th>Joined</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody id="usersTableBody"></tbody>
          </table>
        </div>
      </section>
    </main>
  </div>

  <div id="bugModal" class="modal-backdrop hidden">
    <div class="modal">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px;">
        <h3 id="bugModalTitle" style="margin:0;">Bug Details</h3>
        <button class="btn btn-sm" onclick="closeBugModal()">Close</button>
      </div>
      <div id="bugModalBody"></div>
    </div>
  </div>

  <script>
    const TOKEN_KEY = 'vitafolio_admin_access_token';
    const REFRESH_KEY = 'vitafolio_admin_refresh_token';
    let currentTab = 'overview';
    let uploadedBase64 = '';
    let uploadedMime = 'image/png';
    let cachedBugs = [];

    function esc(v) {
      return String(v ?? '').replace(/[&<>"']/g, (c) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    }

    async function api(path, opts = {}) {
      const token = localStorage.getItem(TOKEN_KEY);
      const headers = { ...(opts.headers || {}) };
      if (opts.body && !headers['Content-Type']) headers['Content-Type'] = 'application/json';
      if (token) headers['Authorization'] = 'Bearer ' + token;
      const res = await fetch(path, { ...opts, headers });
      if (res.status === 204) return null;
      const data = await res.json().catch(() => ({}));
      if (!res.ok) {
        const msg = data?.error?.message || ('Request failed (' + res.status + ')');
        throw new Error(msg);
      }
      return data;
    }

    async function checkSession() {
      const token = localStorage.getItem(TOKEN_KEY);
      if (!token) return showLogin();
      try {
        const me = await api('/api/v1/auth/me');
        if (me.user?.role !== 'super_admin') {
          throw new Error('Super admin access required.');
        }
        document.getElementById('adminEmailLabel').textContent = me.user.email;
        document.getElementById('loginView').classList.add('hidden');
        document.getElementById('appView').classList.remove('hidden');
        await loadTab(currentTab);
      } catch {
        localStorage.removeItem(TOKEN_KEY);
        localStorage.removeItem(REFRESH_KEY);
        showLogin();
      }
    }

    function showLogin(msg) {
      document.getElementById('appView').classList.add('hidden');
      document.getElementById('loginView').classList.remove('hidden');
      const err = document.getElementById('loginError');
      if (msg) { err.textContent = msg; err.classList.remove('hidden'); }
      else err.classList.add('hidden');
    }

    document.getElementById('loginForm').addEventListener('submit', async (e) => {
      e.preventDefault();
      const email = document.getElementById('loginEmail').value.trim();
      const password = document.getElementById('loginPassword').value;
      try {
        const res = await api('/api/v1/auth/login', {
          method: 'POST',
          body: JSON.stringify({ email, password, deviceInfo: 'Super Admin Web Panel' }),
        });
        if (res.user?.role !== 'super_admin') {
          throw new Error('This account does not have super_admin privileges.');
        }
        localStorage.setItem(TOKEN_KEY, res.accessToken);
        localStorage.setItem(REFRESH_KEY, res.refreshToken);
        await checkSession();
      } catch (err) {
        showLogin(err.message);
      }
    });

    document.getElementById('logoutBtn').addEventListener('click', () => {
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(REFRESH_KEY);
      showLogin();
    });

    document.querySelectorAll('.nav-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        currentTab = btn.dataset.tab;
        document.querySelectorAll('.nav-btn').forEach((b) => b.classList.toggle('active', b === btn));
        document.querySelectorAll('main > section').forEach((sec) => sec.classList.add('hidden'));
        document.getElementById('tab-' + currentTab).classList.remove('hidden');
        document.getElementById('pageTitle').textContent = btn.textContent;
        loadTab(currentTab);
      });
    });

    document.getElementById('refreshBtn').addEventListener('click', () => loadTab(currentTab));

    async function loadTab(tab) {
      if (tab === 'overview') return loadOverview();
      if (tab === 'templates') return loadTemplates();
      if (tab === 'bugs') return loadBugs();
      if (tab === 'users') return loadUsers();
    }

    async function loadOverview() {
      const data = await api('/api/v1/admin/overview');
      const kpis = [
        ['Total Users', data.usersCount],
        ['Active Templates', data.activeTemplatesCount + ' / ' + data.templatesCount],
        ['Open Bugs', data.bugStats.open + data.bugStats.investigating],
        ['Critical Open', data.bugStats.criticalOpen],
      ];
      document.getElementById('kpiGrid').innerHTML = kpis.map(([label, val]) =>
        '<div class="card"><div class="kpi-label">' + esc(label) + '</div><div class="kpi-val">' + esc(val) + '</div></div>'
      ).join('');

      const bugs = data.recentBugs || [];
      document.getElementById('overviewBugs').innerHTML = bugs.length === 0
        ? '<p style="color:var(--muted)">No bugs reported yet.</p>'
        : '<table><thead><tr><th>Severity</th><th>Title</th><th>Hits</th><th>Status</th></tr></thead><tbody>' +
          bugs.map((b) => '<tr><td>' + severityBadge(b.severity) + '</td><td>' + esc(b.title) + '</td><td>' + esc(b.occurrenceCount) + '</td><td>' + statusBadge(b.status) + '</td></tr>').join('') +
          '</tbody></table>';
    }

    document.getElementById('tplName').addEventListener('input', (e) => {
      const slugInput = document.getElementById('tplSlug');
      if (!slugInput.dataset.touched) {
        slugInput.value = e.target.value.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 48);
      }
    });
    document.getElementById('tplSlug').addEventListener('input', (e) => {
      e.target.dataset.touched = '1';
    });

    document.getElementById('tplFile').addEventListener('change', (e) => {
      const file = e.target.files?.[0];
      if (!file) return;
      uploadedMime = file.type || 'image/png';
      const reader = new FileReader();
      reader.onload = () => {
        uploadedBase64 = String(reader.result || '');
        document.getElementById('tplPreviewImg').src = uploadedBase64;
        document.getElementById('tplPreviewBox').classList.remove('hidden');
      };
      reader.readAsDataURL(file);
    });

    document.getElementById('templateForm').addEventListener('submit', async (e) => {
      e.preventDefault();
      const msgBox = document.getElementById('tplFormMsg');
      msgBox.classList.add('hidden');
      try {
        await api('/api/v1/admin/templates', {
          method: 'POST',
          body: JSON.stringify({
            name: document.getElementById('tplName').value.trim(),
            slug: document.getElementById('tplSlug').value.trim(),
            description: document.getElementById('tplDesc').value.trim(),
            category: document.getElementById('tplCategory').value,
            baseRenderer: document.getElementById('tplRenderer').value,
            atsRating: Number(document.getElementById('tplAts').value),
            accentColorHex: document.getElementById('tplColor').value,
            previewImageBase64: uploadedBase64,
            previewMimeType: uploadedMime,
            isActive: document.getElementById('tplActive').checked,
            requiresProfileImage: document.getElementById('tplPhoto').checked,
          }),
        });
        e.target.reset();
        delete document.getElementById('tplSlug').dataset.touched;
        uploadedBase64 = '';
        document.getElementById('tplPreviewBox').classList.add('hidden');
        await loadTemplates();
      } catch (err) {
        msgBox.textContent = err.message;
        msgBox.classList.remove('hidden');
      }
    });

    async function loadTemplates() {
      const data = await api('/api/v1/admin/templates');
      const list = data.templates || [];
      const grid = document.getElementById('templatesGrid');
      if (list.length === 0) {
        grid.innerHTML = '<div class="card"><p style="color:var(--muted);margin:0;">No uploaded templates yet. Use the form to upload a resume template.</p></div>';
        return;
      }
      grid.innerHTML = list.map((t) =>
        '<div class="tpl-card">' +
          '<div class="tpl-img"><img src="' + esc(t.previewUrl) + '" alt="' + esc(t.name) + '" /></div>' +
          '<div class="tpl-body">' +
            '<div style="display:flex;justify-content:space-between;align-items:center;gap:6px;">' +
              '<strong>' + esc(t.name) + '</strong>' +
              '<span class="badge ' + (t.isActive ? 'b-green' : 'b-gray') + '">' + (t.isActive ? 'Active' : 'Hidden') + '</span>' +
            '</div>' +
            '<div style="font-size:12px;color:var(--muted);">' + esc(t.slug) + ' • ' + esc(t.category) + ' • ATS ' + esc(t.atsRating) + '/5</div>' +
            '<div style="font-size:12px;color:var(--muted);flex:1;">' + esc(t.description) + '</div>' +
            '<div class="row-actions">' +
              '<button class="btn btn-sm" onclick="toggleTemplate(\\'' + esc(t.id) + '\\',' + (!t.isActive) + ')">' + (t.isActive ? 'Disable' : 'Enable') + '</button>' +
              '<button class="btn btn-danger btn-sm" onclick="deleteTemplate(\\'' + esc(t.id) + '\\')">Delete</button>' +
            '</div>' +
          '</div>' +
        '</div>'
      ).join('');
    }

    window.toggleTemplate = async (id, nextActive) => {
      await api('/api/v1/admin/templates/' + id, {
        method: 'PATCH',
        body: JSON.stringify({ isActive: nextActive }),
      });
      await loadTemplates();
    };

    window.deleteTemplate = async (id) => {
      if (!confirm('Delete this resume template?')) return;
      await api('/api/v1/admin/templates/' + id, { method: 'DELETE' });
      await loadTemplates();
    };

    function severityBadge(s) {
      const cls = s === 'critical' ? 'b-red' : s === 'high' ? 'b-orange' : s === 'medium' ? 'b-blue' : 'b-gray';
      return '<span class="badge ' + cls + '">' + esc(s) + '</span>';
    }
    function statusBadge(s) {
      const cls = s === 'resolved' ? 'b-green' : s === 'investigating' ? 'b-blue' : s === 'open' ? 'b-orange' : 'b-gray';
      return '<span class="badge ' + cls + '">' + esc(s) + '</span>';
    }

    async function loadBugs() {
      const params = new URLSearchParams({
        status: document.getElementById('bugFilterStatus').value,
        severity: document.getElementById('bugFilterSeverity').value,
        source: document.getElementById('bugFilterSource').value,
        search: document.getElementById('bugSearch').value.trim(),
      });
      const data = await api('/api/v1/admin/bugs?' + params.toString());
      cachedBugs = data.bugs || [];
      const tbody = document.getElementById('bugsTableBody');
      if (cachedBugs.length === 0) {
        tbody.innerHTML = '<tr><td colspan="7" style="color:var(--muted);">No matching bug reports.</td></tr>';
        return;
      }
      tbody.innerHTML = cachedBugs.map((b) =>
        '<tr>' +
          '<td>' + severityBadge(b.severity) + '</td>' +
          '<td><strong>' + esc(b.title) + '</strong><div style="color:var(--muted);font-size:12px;">' + esc(b.context || 'app') + ' • ' + esc(b.platform || '-') + '</div></td>' +
          '<td><span class="badge b-gray">' + esc(b.source) + '</span></td>' +
          '<td>' + esc(b.occurrenceCount) + '</td>' +
          '<td>' + statusBadge(b.status) + '</td>' +
          '<td style="font-size:12px;color:var(--muted);">' + esc(new Date(b.lastOccurredAt).toLocaleString()) + '</td>' +
          '<td class="row-actions">' +
            '<button class="btn btn-sm" onclick="openBugModal(\\'' + esc(b.id) + '\\')">Inspect</button>' +
            '<button class="btn btn-danger btn-sm" onclick="deleteBug(\\'' + esc(b.id) + '\\')">Delete</button>' +
          '</td>' +
        '</tr>'
      ).join('');
    }

    ['bugFilterStatus', 'bugFilterSeverity', 'bugFilterSource'].forEach((id) => {
      document.getElementById(id).addEventListener('change', loadBugs);
    });
    document.getElementById('bugSearch').addEventListener('input', () => loadBugs());

    window.openBugModal = (id) => {
      const b = cachedBugs.find((x) => x.id === id);
      if (!b) return;
      document.getElementById('bugModalTitle').textContent = b.title;
      document.getElementById('bugModalBody').innerHTML =
        '<p style="color:var(--muted);font-size:13px;">Platform: ' + esc(b.platform || '-') + ' • App: ' + esc(b.appVersion || '-') + ' • Hits: ' + esc(b.occurrenceCount) + ' • User: ' + esc(b.userEmail || 'Anonymous') + '</p>' +
        '<div class="field"><label>Message</label><pre>' + esc(b.message) + '</pre></div>' +
        (b.stackTrace ? '<div class="field"><label>Stack Trace</label><pre>' + esc(b.stackTrace) + '</pre></div>' : '') +
        '<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px;">' +
          '<div class="field"><label>Status</label><select id="modalBugStatus">' +
            ['open','investigating','resolved','dismissed'].map((s) => '<option value="' + s + '"' + (b.status === s ? ' selected' : '') + '>' + s + '</option>').join('') +
          '</select></div>' +
          '<div class="field"><label>Severity</label><select id="modalBugSeverity">' +
            ['low','medium','high','critical'].map((s) => '<option value="' + s + '"' + (b.severity === s ? ' selected' : '') + '>' + s + '</option>').join('') +
          '</select></div>' +
        '</div>' +
        '<div class="field"><label>Admin Notes</label><textarea id="modalBugNotes" rows="3">' + esc(b.adminNotes || '') + '</textarea></div>' +
        '<button class="btn btn-primary" onclick="saveBugUpdate(\\'' + esc(b.id) + '\\')">Save Changes</button>';
      document.getElementById('bugModal').classList.remove('hidden');
    };
    window.closeBugModal = () => document.getElementById('bugModal').classList.add('hidden');
    window.saveBugUpdate = async (id) => {
      await api('/api/v1/admin/bugs/' + id, {
        method: 'PATCH',
        body: JSON.stringify({
          status: document.getElementById('modalBugStatus').value,
          severity: document.getElementById('modalBugSeverity').value,
          adminNotes: document.getElementById('modalBugNotes').value,
        }),
      });
      closeBugModal();
      await loadBugs();
    };
    window.deleteBug = async (id) => {
      if (!confirm('Delete this bug report?')) return;
      await api('/api/v1/admin/bugs/' + id, { method: 'DELETE' });
      await loadBugs();
    };

    async function loadUsers() {
      const data = await api('/api/v1/admin/users');
      const list = data.users || [];
      document.getElementById('usersTableBody').innerHTML = list.map((u) =>
        '<tr>' +
          '<td>' + esc(u.fullName) + '</td>' +
          '<td>' + esc(u.email) + '</td>' +
          '<td><span class="badge ' + (u.role === 'super_admin' ? 'b-green' : 'b-gray') + '">' + esc(u.role) + '</span></td>' +
          '<td>' + (u.emailVerifiedAt ? 'Yes' : 'No') + '</td>' +
          '<td style="font-size:12px;color:var(--muted);">' + esc(new Date(u.createdAt).toLocaleDateString()) + '</td>' +
          '<td><button class="btn btn-sm" onclick="toggleUserRole(\\'' + esc(u.id) + '\\',\\'' + (u.role === 'super_admin' ? 'user' : 'super_admin') + '\\')">' +
            (u.role === 'super_admin' ? 'Make User' : 'Make Super Admin') +
          '</button></td>' +
        '</tr>'
      ).join('');
    }
    window.toggleUserRole = async (id, role) => {
      await api('/api/v1/admin/users/' + id + '/role', {
        method: 'PATCH',
        body: JSON.stringify({ role }),
      });
      await loadUsers();
    };

    checkSession();
  </script>
</body>
</html>`;

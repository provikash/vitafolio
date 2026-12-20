export const ADMIN_PANEL_HTML = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Vitafolio • Super Admin Console</title>
  <style>
    :root {
      --bg: #070b14;
      --bg-glow: rgba(232, 160, 36, 0.14);
      --surface: #0f172a;
      --surface-2: #162036;
      --surface-3: #1e293b;
      --border: #26334d;
      --text: #f1f5f9;
      --muted: #94a3b8;
      --primary: #e8a024;
      --primary-hover: #f5b038;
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
      background:
        radial-gradient(circle at 15% 10%, var(--bg-glow), transparent 42%),
        radial-gradient(circle at 85% 90%, rgba(59,130,246,0.10), transparent 45%),
        var(--bg);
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
      justify-content: center;
      gap: 7px;
      transition: all .15s ease;
    }
    .btn:hover:not(:disabled) { border-color: #3b4d70; background: var(--surface-3); }
    .btn:disabled { opacity: 0.6; cursor: not-allowed; }
    .btn-primary {
      background: linear-gradient(135deg, var(--primary), #d9820b);
      border-color: var(--primary);
      color: #0b0f19;
      font-weight: 700;
    }
    .btn-primary:hover:not(:disabled) { filter: brightness(1.06); background: linear-gradient(135deg, var(--primary-hover), var(--primary)); }
    .btn-danger {
      background: rgba(239,68,68,.12);
      border-color: rgba(239,68,68,.35);
      color: #fca5a5;
    }
    .btn-sm { padding: 6px 10px; font-size: 12px; }
    input, select, textarea {
      width: 100%;
      background: #0a101f;
      color: var(--text);
      border: 1px solid var(--border);
      border-radius: 10px;
      padding: 10px 12px;
      font-size: 13.5px;
      font-family: inherit;
      transition: border-color .15s ease, box-shadow .15s ease;
    }
    input:focus, select:focus, textarea:focus {
      outline: none;
      border-color: var(--primary);
      box-shadow: 0 0 0 3px rgba(232,160,36,.18);
    }
    label { display: block; font-size: 12px; color: var(--muted); margin-bottom: 6px; font-weight: 600; }

    /* Super Admin Login Screen */
    .login-wrap {
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .login-shell {
      width: 100%;
      max-width: 900px;
      display: grid;
      grid-template-columns: 1.05fr 1fr;
      background: rgba(15, 23, 42, 0.9);
      backdrop-filter: blur(16px);
      border: 1px solid var(--border);
      border-radius: 22px;
      overflow: hidden;
      box-shadow: 0 30px 80px rgba(0,0,0,.6);
    }
    .login-brand-pane {
      padding: 40px 36px;
      background: linear-gradient(160deg, rgba(232,160,36,.14), rgba(15,23,42,.95) 65%);
      border-right: 1px solid var(--border);
      display: flex;
      flex-direction: column;
      justify-content: space-between;
    }
    .shield-badge {
      width: 52px;
      height: 52px;
      border-radius: 14px;
      background: rgba(232,160,36,.16);
      border: 1px solid rgba(232,160,36,.4);
      display: flex;
      align-items: center;
      justify-content: center;
      color: var(--primary);
      font-size: 24px;
      font-weight: 800;
      margin-bottom: 20px;
    }
    .feature-list { list-style: none; padding: 0; margin: 24px 0 0; display: grid; gap: 12px; }
    .feature-list li { font-size: 13px; color: #cbd5e1; display: flex; gap: 10px; align-items: flex-start; }
    .feature-dot { width: 8px; height: 8px; border-radius: 99px; background: var(--primary); margin-top: 5px; flex-shrink: 0; }
    .login-form-pane { padding: 40px 36px; display: flex; flex-direction: column; justify-content: center; }
    .login-form-pane h2 { margin: 0 0 6px; font-size: 22px; }
    .login-form-pane p { margin: 0 0 22px; color: var(--muted); font-size: 13.5px; }
    .pw-wrap { position: relative; }
    .pw-toggle {
      position: absolute; right: 10px; top: 50%; transform: translateY(-50%);
      background: transparent; border: none; color: var(--muted); cursor: pointer; font-size: 12px; font-weight: 600;
    }
    @media (max-width: 820px) {
      .login-shell { grid-template-columns: 1fr; }
      .login-brand-pane { display: none; }
      .login-form-pane { padding: 28px 22px; }
    }

    .form-row-2 {
      display: grid;
      grid-template-columns: 1fr 1fr;
      gap: 10px;
    }
    @media (max-width: 600px) {
      .form-row-2 { grid-template-columns: 1fr; }
    }

    .field { margin-bottom: 14px; }
    .alert {
      padding: 10px 12px;
      border-radius: 10px;
      font-size: 13px;
      margin-bottom: 14px;
      background: rgba(239,68,68,.14);
      border: 1px solid rgba(239,68,68,.4);
      color: #fecaca;
    }
    .alert-success {
      background: rgba(16,185,129,.14);
      border-color: rgba(16,185,129,.4);
      color: #a7f3d0;
    }

    /* Main Admin Layout */
    .layout { display: flex; min-height: 100vh; }
    .mobile-header {
      display: none;
      align-items: center;
      justify-content: space-between;
      padding: 12px 16px;
      background: var(--surface);
      border-bottom: 1px solid var(--border);
      position: sticky;
      top: 0;
      z-index: 30;
    }
    .sidebar {
      width: 256px;
      background: rgba(15, 23, 42, 0.98);
      border-right: 1px solid var(--border);
      padding: 20px 14px;
      display: flex;
      flex-direction: column;
      gap: 6px;
      flex-shrink: 0;
    }
    .sidebar-backdrop {
      display: none;
      position: fixed;
      inset: 0;
      background: rgba(0,0,0,.6);
      z-index: 39;
    }
    .sidebar-backdrop.open { display: block; }
    .brand {
      font-weight: 800;
      font-size: 17px;
      padding: 6px 10px 16px;
      border-bottom: 1px solid var(--border);
      margin-bottom: 10px;
      display: flex;
      align-items: center;
      justify-content: space-between;
    }
    .brand span { color: var(--primary); }
    .pill-live {
      font-size: 10px; font-weight: 700; padding: 3px 8px; border-radius: 999px;
      background: rgba(16,185,129,.16); color: #6ee7b7; border: 1px solid rgba(16,185,129,.35);
    }
    .nav-btn {
      text-align: left;
      background: transparent;
      border: 1px solid transparent;
      color: var(--muted);
      padding: 10px 12px;
      border-radius: 10px;
      font-weight: 600;
      cursor: pointer;
      font-size: 13.5px;
      display: flex;
      align-items: center;
      justify-content: space-between;
    }
    .nav-btn:hover { color: var(--text); background: rgba(255,255,255,.03); }
    .nav-btn.active {
      background: rgba(232,160,36,.14);
      border-color: rgba(232,160,36,.38);
      color: var(--primary);
    }
    .main { flex: 1; min-width: 0; padding: 24px 30px; overflow-x: hidden; }
    .topbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      margin-bottom: 20px;
      padding-bottom: 14px;
      border-bottom: 1px solid var(--border);
      flex-wrap: wrap;
    }
    .topbar h2 { margin: 0; font-size: 22px; font-weight: 800; letter-spacing: -0.3px; }
    .topbar-sub { color: var(--muted); font-size: 13px; margin-top: 2px; }
    .grid-4 {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(155px, 1fr));
      gap: 12px;
      margin-bottom: 20px;
    }
    .card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: var(--radius);
      padding: 18px;
      min-width: 0;
    }
    .kpi-label { font-size: 12px; color: var(--muted); font-weight: 600; }
    .kpi-val { font-size: 28px; font-weight: 800; margin-top: 6px; letter-spacing: -0.5px; }
    .split {
      display: grid;
      grid-template-columns: minmax(340px, 430px) 1fr;
      gap: 20px;
      align-items: start;
    }
    .table-wrap {
      width: 100%;
      overflow-x: auto;
      -webkit-overflow-scrolling: touch;
    }
    .table-wrap table { min-width: 560px; }
    @media (max-width: 1080px) {
      .split { grid-template-columns: 1fr; }
    }
    @media (max-width: 900px) {
      .layout { flex-direction: column; }
      .mobile-header { display: flex; }
      .sidebar {
        position: fixed;
        top: 0;
        left: 0;
        bottom: 0;
        width: 265px;
        z-index: 40;
        transform: translateX(-100%);
        transition: transform .2s ease;
      }
      .sidebar.open { transform: translateX(0); }
      .main { padding: 16px; }
      .card { padding: 14px; }
      .topbar h2 { font-size: 19px; }
    }
    @media (max-width: 600px) {
      .filters > * { max-width: 100% !important; flex: 1 1 100%; }
      .tpl-grid { grid-template-columns: 1fr; }
      .kpi-val { font-size: 24px; }
    }
    .section-divider {
      font-size: 11px;
      text-transform: uppercase;
      letter-spacing: 0.8px;
      color: var(--primary);
      font-weight: 700;
      margin: 16px 0 10px;
      padding-top: 12px;
      border-top: 1px solid var(--border);
    }
    .section-order-list {
      display: flex;
      flex-wrap: wrap;
      gap: 6px;
      margin-top: 4px;
    }
    .sec-chip {
      display: inline-flex; align-items: center; gap: 5px;
      padding: 5px 9px; border-radius: 8px; font-size: 12px; font-weight: 600;
      background: var(--surface-2); border: 1px solid var(--border); color: var(--text);
      cursor: pointer; user-select: none;
    }
    .sec-chip.on { background: rgba(232,160,36,.15); border-color: rgba(232,160,36,.45); color: var(--primary); }
    .tpl-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(245px, 1fr));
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
      height: 196px;
      background: #0a101f;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 10px;
      border-bottom: 1px solid var(--border);
    }
    .tpl-img img { max-width: 100%; max-height: 100%; object-fit: contain; border-radius: 6px; }
    .tpl-body { padding: 14px; flex: 1; display: flex; flex-direction: column; gap: 8px; }
    .badge {
      display: inline-block;
      padding: 3px 8px;
      border-radius: 999px;
      font-size: 10.5px;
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
      background: rgba(0,0,0,.72);
      backdrop-filter: blur(4px);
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
      background: #080d19;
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
      background: #0a101f;
      margin-top: 8px;
    }
    .preview-box img { max-height: 150px; max-width: 100%; object-fit: contain; }
  </style>
</head>
<body>
  <div id="loginView" class="login-wrap">
    <div class="login-shell">
      <div class="login-brand-pane">
        <div>
          <div class="shield-badge">V</div>
          <h1 style="margin:0 0 8px;font-size:26px;font-weight:800;">Vitafolio <span style="color:var(--primary)">Super Admin</span></h1>
          <p style="margin:0;color:var(--muted);font-size:14px;line-height:1.5;">Centralized operations console for offline resume templates, layout format validation, and real-time crash &amp; bug telemetry.</p>
          <ul class="feature-list">
            <li><span class="feature-dot"></span><span>Upload structured resume templates synced offline to mobile devices</span></li>
            <li><span class="feature-dot"></span><span>Validate header, column, typography, and section order formats</span></li>
            <li><span class="feature-dot"></span><span>Monitor auto-captured app exceptions and user bug reports</span></li>
          </ul>
        </div>
        <div style="font-size:12px;color:var(--muted);">Protected by Argon2id + Role-Verified JWT</div>
      </div>

      <form id="loginForm" class="login-form-pane">
        <h2>Administrator Sign In</h2>
        <p>Enter your super admin credentials to access the console.</p>
        <div id="loginError" class="alert hidden"></div>
        <div class="field">
          <label for="loginEmail">Admin Email</label>
          <input id="loginEmail" type="email" required autocomplete="email" placeholder="admin@vitafolio.local" />
        </div>
        <div class="field">
          <label for="loginPassword">Password</label>
          <div class="pw-wrap">
            <input id="loginPassword" type="password" required autocomplete="current-password" placeholder="Enter your password" style="padding-right:58px;" />
            <button type="button" id="togglePwBtn" class="pw-toggle">Show</button>
          </div>
        </div>
        <button id="loginSubmitBtn" type="submit" class="btn btn-primary" style="width:100%;height:44px;margin-top:6px;">Sign In to Console</button>
      </form>
    </div>
  </div>

  <div id="appView" class="layout hidden">
    <header class="mobile-header">
      <div style="display:flex;align-items:center;gap:10px;">
        <button id="mobileMenuBtn" type="button" class="btn btn-sm" aria-label="Open menu">☰ Menu</button>
        <strong style="font-size:16px;">Vitafolio <span style="color:var(--primary)">Admin</span></strong>
      </div>
      <span class="pill-live">ONLINE</span>
    </header>
    <div id="sidebarBackdrop" class="sidebar-backdrop"></div>
    <aside id="sidebarNav" class="sidebar">
      <div class="brand">
        <div>Vitafolio <span>Admin</span></div>
        <span class="pill-live">ONLINE</span>
      </div>
      <button class="nav-btn active" data-tab="overview">Overview</button>
      <button class="nav-btn" data-tab="templates">Resume Templates</button>
      <button class="nav-btn" data-tab="bugs">Bugs &amp; Reports</button>
      <button class="nav-btn" data-tab="users">Users</button>
      <div style="margin-top:auto;padding-top:14px;border-top:1px solid var(--border);">
        <div style="font-size:11px;color:var(--muted);margin-bottom:2px;">Signed in as</div>
        <div id="adminEmailLabel" style="font-size:12.5px;font-weight:600;margin-bottom:10px;word-break:break-all;"></div>
        <button id="logoutBtn" class="btn btn-danger btn-sm" style="width:100%;">Sign Out</button>
      </div>
    </aside>

    <main class="main">
      <div class="topbar">
        <div>
          <h2 id="pageTitle">Overview</h2>
          <div id="pageSubtitle" class="topbar-sub">System health, template sync status, and active telemetry</div>
        </div>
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
            <h3 id="tplFormTitle" style="margin:0 0 4px;">Create &amp; Upload Template</h3>
            <p style="color:var(--muted);font-size:12px;margin:0 0 12px;">Define metadata, structured PDF layout format, and preview image for offline sync.</p>
            <div id="tplFormMsg" class="alert hidden"></div>
            <input type="hidden" id="editingTemplateId" value="" />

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
            <div class="form-row-2">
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
                <label for="tplRenderer">Base Fallback Renderer</label>
                <select id="tplRenderer">
                  <option value="modern">Modern</option>
                  <option value="ats">ATS</option>
                  <option value="executive">Executive</option>
                  <option value="creative">Creative</option>
                  <option value="minimal">Minimal</option>
                </select>
              </div>
            </div>
            <div class="form-row-2">
              <div class="field">
                <label for="tplAts">ATS Rating (1-5)</label>
                <input id="tplAts" type="number" min="1" max="5" value="5" />
              </div>
              <div class="field">
                <label for="tplColor">Accent Color</label>
                <input id="tplColor" type="color" value="#1565C0" style="height:40px;padding:4px;" />
              </div>
            </div>

            <div class="section-divider">Template Format &amp; Structure (PDF Output)</div>
            <div class="form-row-2">
              <div class="field">
                <label for="cfgHeader">Header Style</label>
                <select id="cfgHeader">
                  <option value="left_aligned">Left Aligned</option>
                  <option value="centered">Centered</option>
                  <option value="banner">Accent Banner</option>
                  <option value="split">Split Header</option>
                </select>
              </div>
              <div class="field">
                <label for="cfgColumns">Column Layout</label>
                <select id="cfgColumns">
                  <option value="single_column">Single Column</option>
                  <option value="two_column_left">Two Column (Left Sidebar)</option>
                  <option value="two_column_right">Two Column (Right Sidebar)</option>
                </select>
              </div>
            </div>
            <div class="form-row-2">
              <div class="field">
                <label for="cfgFont">Font Family</label>
                <select id="cfgFont">
                  <option value="inter">Inter</option>
                  <option value="roboto">Roboto</option>
                  <option value="open_sans">Open Sans</option>
                  <option value="helvetica">Helvetica</option>
                  <option value="times">Times Serif</option>
                </select>
              </div>
              <div class="field">
                <label for="cfgSkills">Skills Display</label>
                <select id="cfgSkills">
                  <option value="chips">Skill Chips</option>
                  <option value="comma_list">Comma List</option>
                  <option value="bullets">Bullet Points</option>
                </select>
              </div>
            </div>
            <div class="form-row-2">
              <div class="field">
                <label for="cfgMargin">Page Margin</label>
                <select id="cfgMargin">
                  <option value="normal">Normal</option>
                  <option value="compact">Compact</option>
                  <option value="spacious">Spacious</option>
                </select>
              </div>
              <div class="field">
                <label for="cfgScale">Font Scale (0.85 - 1.15)</label>
                <input id="cfgScale" type="number" step="0.05" min="0.85" max="1.15" value="1.00" />
              </div>
            </div>
            <div class="field">
              <label>Included Sections (click to toggle)</label>
              <div id="cfgSections" class="section-order-list"></div>
            </div>

            <div class="section-divider">Preview Asset</div>
            <div class="field">
              <label for="tplFile">Template Preview Image (PNG / JPG / WebP) <span id="tplFileReq">*</span></label>
              <input id="tplFile" type="file" accept="image/png,image/jpeg,image/webp" />
              <div id="tplPreviewBox" class="preview-box hidden"><img id="tplPreviewImg" alt="Preview" /></div>
            </div>
            <div style="display:flex;gap:14px;flex-wrap:wrap;margin-bottom:14px;font-size:13px;">
              <label style="display:flex;align-items:center;gap:6px;margin:0;color:var(--text);">
                <input id="tplActive" type="checkbox" checked style="width:auto;" /> Active
              </label>
              <label style="display:flex;align-items:center;gap:6px;margin:0;color:var(--text);">
                <input id="cfgDividers" type="checkbox" checked style="width:auto;" /> Section Dividers
              </label>
              <label style="display:flex;align-items:center;gap:6px;margin:0;color:var(--text);">
                <input id="tplPhoto" type="checkbox" style="width:auto;" /> Requires Photo
              </label>
            </div>
            <div style="display:flex;gap:8px;">
              <button type="submit" id="tplSubmitBtn" class="btn btn-primary" style="flex:1;">Save &amp; Publish Template</button>
              <button type="button" id="tplCancelEditBtn" class="btn hidden">Cancel</button>
            </div>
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
          <div class="table-wrap">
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
        <div class="card">
          <div class="table-wrap">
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
    const ALL_SECTIONS = ['summary','experience','education','skills','projects','certifications','languages'];
    let selectedSections = [...ALL_SECTIONS];
    let currentTab = 'overview';
    let uploadedBase64 = '';
    let uploadedMime = 'image/png';
    let cachedTemplates = [];
    let cachedBugs = [];

    function esc(v) {
      return String(v ?? '').replace(/[&<>"']/g, (c) => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
    }

    function renderSectionChips() {
      document.getElementById('cfgSections').innerHTML = ALL_SECTIONS.map((s) => {
        const active = selectedSections.includes(s);
        return '<span class="sec-chip ' + (active ? 'on' : '') + '" onclick="toggleSectionChip(\\'' + s + '\\')">' + (active ? '✓ ' : '+ ') + s + '</span>';
      }).join('');
    }
    window.toggleSectionChip = (sec) => {
      if (selectedSections.includes(sec)) {
        if (selectedSections.length === 1) return;
        selectedSections = selectedSections.filter((x) => x !== sec);
      } else {
        selectedSections.push(sec);
      }
      renderSectionChips();
    };
    renderSectionChips();

    document.getElementById('togglePwBtn').addEventListener('click', () => {
      const inp = document.getElementById('loginPassword');
      const btn = document.getElementById('togglePwBtn');
      const nextType = inp.type === 'password' ? 'text' : 'password';
      inp.type = nextType;
      btn.textContent = nextType === 'password' ? 'Show' : 'Hide';
    });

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
      const btn = document.getElementById('loginSubmitBtn');
      btn.disabled = true;
      btn.textContent = 'Signing in...';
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
      } finally {
        btn.disabled = false;
        btn.textContent = 'Sign In to Console';
      }
    });

    document.getElementById('logoutBtn').addEventListener('click', () => {
      localStorage.removeItem(TOKEN_KEY);
      localStorage.removeItem(REFRESH_KEY);
      showLogin();
    });

    const tabSubtitles = {
      overview: 'System health, template sync status, and active telemetry',
      templates: 'Structured resume template definitions cached offline on mobile devices',
      bugs: 'Auto-captured crashes and user-submitted issue reports',
      users: 'Registered accounts and role assignments',
    };

    function closeMobileNav() {
      document.getElementById('sidebarNav').classList.remove('open');
      document.getElementById('sidebarBackdrop').classList.remove('open');
    }
    document.getElementById('mobileMenuBtn').addEventListener('click', () => {
      document.getElementById('sidebarNav').classList.add('open');
      document.getElementById('sidebarBackdrop').classList.add('open');
    });
    document.getElementById('sidebarBackdrop').addEventListener('click', closeMobileNav);

    document.querySelectorAll('.nav-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        currentTab = btn.dataset.tab;
        document.querySelectorAll('.nav-btn').forEach((b) => b.classList.toggle('active', b === btn));
        document.querySelectorAll('main > section').forEach((sec) => sec.classList.add('hidden'));
        document.getElementById('tab-' + currentTab).classList.remove('hidden');
        document.getElementById('pageTitle').textContent = btn.textContent;
        document.getElementById('pageSubtitle').textContent = tabSubtitles[currentTab] || '';
        closeMobileNav();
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
      if (!slugInput.dataset.touched && !document.getElementById('editingTemplateId').value) {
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

    function buildLayoutConfigPayload() {
      return {
        headerStyle: document.getElementById('cfgHeader').value,
        columnLayout: document.getElementById('cfgColumns').value,
        fontFamily: document.getElementById('cfgFont').value,
        fontSizeScale: Number(document.getElementById('cfgScale').value),
        sectionOrder: selectedSections,
        showDividers: document.getElementById('cfgDividers').checked,
        showProfileImage: document.getElementById('tplPhoto').checked,
        skillStyle: document.getElementById('cfgSkills').value,
        pageMargin: document.getElementById('cfgMargin').value,
      };
    }

    function resetTemplateForm() {
      document.getElementById('templateForm').reset();
      document.getElementById('editingTemplateId').value = '';
      document.getElementById('tplSlug').disabled = false;
      delete document.getElementById('tplSlug').dataset.touched;
      document.getElementById('tplFormTitle').textContent = 'Create & Upload Template';
      document.getElementById('tplSubmitBtn').textContent = 'Save & Publish Template';
      document.getElementById('tplFileReq').textContent = '*';
      document.getElementById('tplCancelEditBtn').classList.add('hidden');
      uploadedBase64 = '';
      document.getElementById('tplPreviewBox').classList.add('hidden');
      selectedSections = [...ALL_SECTIONS];
      renderSectionChips();
    }
    document.getElementById('tplCancelEditBtn').addEventListener('click', resetTemplateForm);

    document.getElementById('templateForm').addEventListener('submit', async (e) => {
      e.preventDefault();
      const msgBox = document.getElementById('tplFormMsg');
      msgBox.classList.add('hidden');
      msgBox.classList.remove('alert-success');
      const editingId = document.getElementById('editingTemplateId').value;

      if (!editingId && !uploadedBase64) {
        msgBox.textContent = 'Please select a preview image (PNG, JPG, or WebP).';
        msgBox.classList.remove('hidden');
        return;
      }

      const payload = {
        name: document.getElementById('tplName').value.trim(),
        description: document.getElementById('tplDesc').value.trim(),
        category: document.getElementById('tplCategory').value,
        baseRenderer: document.getElementById('tplRenderer').value,
        atsRating: Number(document.getElementById('tplAts').value),
        accentColorHex: document.getElementById('tplColor').value,
        layoutConfig: buildLayoutConfigPayload(),
        isActive: document.getElementById('tplActive').checked,
        requiresProfileImage: document.getElementById('tplPhoto').checked,
      };
      if (!editingId) {
        payload.slug = document.getElementById('tplSlug').value.trim();
      }
      if (uploadedBase64) {
        payload.previewImageBase64 = uploadedBase64;
        payload.previewMimeType = uploadedMime;
      }

      try {
        if (editingId) {
          await api('/api/v1/admin/templates/' + editingId, {
            method: 'PATCH',
            body: JSON.stringify(payload),
          });
        } else {
          await api('/api/v1/admin/templates', {
            method: 'POST',
            body: JSON.stringify(payload),
          });
        }
        resetTemplateForm();
        msgBox.textContent = editingId ? 'Template updated and version bumped.' : 'Template published for offline sync.';
        msgBox.classList.add('alert-success');
        msgBox.classList.remove('hidden');
        await loadTemplates();
      } catch (err) {
        msgBox.textContent = err.message;
        msgBox.classList.remove('hidden');
      }
    });

    window.editTemplate = (id) => {
      const t = cachedTemplates.find((x) => x.id === id);
      if (!t) return;
      document.getElementById('editingTemplateId').value = t.id;
      document.getElementById('tplName').value = t.name;
      document.getElementById('tplSlug').value = t.slug;
      document.getElementById('tplSlug').disabled = true;
      document.getElementById('tplDesc').value = t.description;
      document.getElementById('tplCategory').value = t.category;
      document.getElementById('tplRenderer').value = t.baseRenderer;
      document.getElementById('tplAts').value = t.atsRating;
      document.getElementById('tplColor').value = t.accentColorHex;
      document.getElementById('tplActive').checked = t.isActive;
      document.getElementById('tplPhoto').checked = t.requiresProfileImage;

      const cfg = t.layoutConfig || {};
      document.getElementById('cfgHeader').value = cfg.headerStyle || 'left_aligned';
      document.getElementById('cfgColumns').value = cfg.columnLayout || 'single_column';
      document.getElementById('cfgFont').value = cfg.fontFamily || 'inter';
      document.getElementById('cfgScale').value = cfg.fontSizeScale || 1.0;
      document.getElementById('cfgSkills').value = cfg.skillStyle || 'chips';
      document.getElementById('cfgMargin').value = cfg.pageMargin || 'normal';
      document.getElementById('cfgDividers').checked = cfg.showDividers !== false;
      selectedSections = Array.isArray(cfg.sectionOrder) && cfg.sectionOrder.length > 0 ? [...cfg.sectionOrder] : [...ALL_SECTIONS];
      renderSectionChips();

      document.getElementById('tplFormTitle').textContent = 'Edit Template: ' + t.name;
      document.getElementById('tplSubmitBtn').textContent = 'Update Template (v' + (t.version + 1) + ')';
      document.getElementById('tplFileReq').textContent = '(optional)';
      document.getElementById('tplCancelEditBtn').classList.remove('hidden');
      uploadedBase64 = '';
      document.getElementById('tplPreviewImg').src = t.previewUrl;
      document.getElementById('tplPreviewBox').classList.remove('hidden');
      window.scrollTo({ top: 0, behavior: 'smooth' });
    };

    async function loadTemplates() {
      const data = await api('/api/v1/admin/templates');
      cachedTemplates = data.templates || [];
      const grid = document.getElementById('templatesGrid');
      if (cachedTemplates.length === 0) {
        grid.innerHTML = '<div class="card"><p style="color:var(--muted);margin:0;">No uploaded templates yet. Use the structured form to publish a template.</p></div>';
        return;
      }
      grid.innerHTML = cachedTemplates.map((t) => {
        const cfg = t.layoutConfig || {};
        const formatText = (cfg.headerStyle || 'left_aligned') + ' • ' + (cfg.columnLayout || 'single_column') + ' • ' + (cfg.fontFamily || 'inter');
        return '<div class="tpl-card">' +
          '<div class="tpl-img"><img src="' + esc(t.previewUrl) + '" alt="' + esc(t.name) + '" /></div>' +
          '<div class="tpl-body">' +
            '<div style="display:flex;justify-content:space-between;align-items:center;gap:6px;">' +
              '<strong>' + esc(t.name) + '</strong>' +
              '<span class="badge ' + (t.isActive ? 'b-green' : 'b-gray') + '">' + (t.isActive ? 'Active v' + esc(t.version) : 'Hidden') + '</span>' +
            '</div>' +
            '<div style="font-size:11.5px;color:var(--primary);font-weight:600;">' + esc(formatText) + '</div>' +
            '<div style="font-size:12px;color:var(--muted);">' + esc(t.slug) + ' • ' + esc(t.category) + ' • ATS ' + esc(t.atsRating) + '/5</div>' +
            '<div style="font-size:12px;color:var(--muted);flex:1;">' + esc(t.description) + '</div>' +
            '<div class="row-actions">' +
              '<button class="btn btn-sm" onclick="editTemplate(\\'' + esc(t.id) + '\\')">Edit</button>' +
              '<button class="btn btn-sm" onclick="toggleTemplate(\\'' + esc(t.id) + '\\',' + (!t.isActive) + ')">' + (t.isActive ? 'Disable' : 'Enable') + '</button>' +
              '<button class="btn btn-danger btn-sm" onclick="deleteTemplate(\\'' + esc(t.id) + '\\')">Delete</button>' +
            '</div>' +
          '</div>' +
        '</div>';
      }).join('');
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
        '<div class="form-row-2">' +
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

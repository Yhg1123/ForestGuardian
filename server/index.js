/**
 * 本机 MySQL 后端 API，供 ForestGuardian 手机/TV 两端同步
 * 运行：npm install && 复制 .env.example 为 .env 并填 MySQL 密码，然后 npm start
 */
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 3000;
const UPLOAD_DIR = path.join(__dirname, 'uploads');

try {
  if (!fs.existsSync(UPLOAD_DIR)) {
    fs.mkdirSync(UPLOAD_DIR, { recursive: true });
  }
} catch (_) {}

app.use(cors());
app.use(express.json({ limit: '10mb' }));
app.use('/uploads', express.static(UPLOAD_DIR));

// GET /upload — 电脑浏览器打开此页，可选择电脑里的图片上传到 server，供手机/模拟器在 App 内「从 server 文件夹选择」
const UPLOAD_HTML = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>从电脑上传图片</title>
  <style>
    * { box-sizing: border-box; }
    body { font-family: system-ui, sans-serif; max-width: 400px; margin: 40px auto; padding: 20px; background: #f5f5f5; }
    h1 { font-size: 18px; color: #333; margin-bottom: 8px; }
    p { font-size: 13px; color: #666; margin-bottom: 16px; }
    input[type=file] { display: block; margin-bottom: 12px; font-size: 14px; }
    button { background: #1976d2; color: #fff; border: none; padding: 12px 24px; font-size: 15px; border-radius: 8px; cursor: pointer; }
    button:disabled { opacity: 0.6; cursor: not-allowed; }
    .msg { margin-top: 16px; font-size: 13px; padding: 10px; border-radius: 8px; }
    .ok { background: #e8f5e9; color: #2e7d32; }
    .err { background: #ffebee; color: #c62828; }
  </style>
</head>
<body>
  <h1>从电脑选择图片上传</h1>
  <p>选择后点击「上传」，图片会保存到 server/uploads。然后在手机/模拟器 App 里点「上传图片」→「从 server 文件夹选择」→ 刷新即可选到。</p>
  <input type="file" id="f" accept="image/*">
  <button id="btn" disabled>上传</button>
  <div id="msg"></div>
  <script>
    var f = document.getElementById('f');
    var btn = document.getElementById('btn');
    var msg = document.getElementById('msg');
    f.addEventListener('change', function() { btn.disabled = !f.files.length; });
    btn.addEventListener('click', function() {
      if (!f.files.length) return;
      btn.disabled = true;
      var r = new FileReader();
      r.onload = function() {
        var base64 = r.result;
        fetch('/api/upload', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({ image: base64 })
        }).then(function(res) { return res.json(); })
          .then(function(data) {
            if (data.path) {
              msg.className = 'msg ok';
              msg.textContent = '上传成功：' + data.path + '，可在 App 中选择。';
              f.value = '';
            } else {
              msg.className = 'msg err';
              msg.textContent = data.error || '上传失败';
            }
          })
          .catch(function(e) {
            msg.className = 'msg err';
            msg.textContent = '请求失败：' + e.message;
          })
          .finally(function() { btn.disabled = !f.files.length; });
      };
      r.readAsDataURL(f.files[0]);
    });
  </script>
</body>
</html>
`;
app.get('/upload', (req, res) => {
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.send(UPLOAD_HTML);
});

// GET /api/upload/list — 列出电脑上 server/uploads 里的图片文件名（模拟器从电脑选图用）
const IMAGE_EXT = ['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'];
app.get('/api/upload/list', (req, res) => {
  try {
    if (!fs.existsSync(UPLOAD_DIR)) {
      return res.json([]);
    }
    const names = fs.readdirSync(UPLOAD_DIR);
    const images = names.filter((n) => {
      const lower = n.toLowerCase();
      return IMAGE_EXT.some((ext) => lower.endsWith(ext));
    });
    res.json(images);
  } catch (e) {
    console.error('GET /api/upload/list', e);
    res.status(500).json([]);
  }
});

let pool = null;

async function getPool() {
  if (pool) return pool;
  pool = mysql.createPool({
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT || '3306', 10),
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_DATABASE || 'forest_guardian',
    waitForConnections: true,
    connectionLimit: 10,
  });
  return pool;
}

// POST /api/upload — 上传图片（body: { image: base64 字符串 }），返回 { path: 'uploads/xxx.jpg' }
app.post('/api/upload', (req, res) => {
  try {
    const { image } = req.body;
    if (!image || typeof image !== 'string') {
      return res.status(400).json({ error: '缺少 image 字段（base64）' });
    }
    let base64 = image.trim();
    const dataUrlMatch = /^data:image\/\w+;base64,(.+)$/.exec(base64);
    if (dataUrlMatch) base64 = dataUrlMatch[1];
    const ext = (req.body.ext === 'png') ? 'png' : 'jpg';
    const name = `img_${Date.now()}_${Math.floor(Math.random() * 10000)}.${ext}`;
    const filePath = path.join(UPLOAD_DIR, name);
    fs.writeFileSync(filePath, Buffer.from(base64, 'base64'));
    const relativePath = `uploads/${name}`;
    res.json({ path: relativePath });
  } catch (e) {
    console.error('POST /api/upload', e);
    res.status(500).json({ error: e.message || '上传失败' });
  }
});

// GET /api/events — 拉取事件列表（含上传人、图片）
app.get('/api/events', async (req, res) => {
  try {
    const db = await getPool();
    const [rows] = await db.query(
      'SELECT id, time, lat, lng, level, source, `desc`, status, created_by, image_path FROM fire_events ORDER BY time DESC'
    );
    res.json(rows.map(r => ({
      id: r.id,
      time: Number(r.time),
      lat: Number(r.lat),
      lng: Number(r.lng),
      level: r.level,
      source: r.source,
      desc: r.desc,
      status: r.status,
      createdBy: r.created_by || '',
      imagePath: r.image_path || '',
    })));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: e.message });
  }
});

// POST /api/events — 新增事件（含上传人、图片）
app.post('/api/events', async (req, res) => {
  try {
    const { lat, lng, level, source, desc, createdBy, imagePath } = req.body;
    const id = `e_${Date.now()}_${Math.floor(Math.random() * 10000)}`;
    const time = Date.now();
    const status = '待核实';
    const db = await getPool();
    await db.query(
      'INSERT INTO fire_events (id, time, lat, lng, level, source, `desc`, status, created_by, image_path) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      [id, time, lat, lng, level, source, desc || '', status, String(createdBy || '').trim(), String(imagePath || '').trim()]
    );
    const lev = Number(level) || 1;
    const windValue = 4;
    const humidityValue = 5;
    const ev = evaluateRisk(lev, windValue, humidityValue);
    try {
      await db.query(
        'INSERT INTO event_risk (event_id, risk_score, level_score, wind_score, humidity_score, wind_value, humidity_value) VALUES (?, ?, ?, ?, ?, ?, ?)',
        [id, ev.riskScore, ev.levelScore, ev.windScore, ev.humidityScore, windValue, humidityValue]
      );
    } catch (_) {}
    res.json({ id, time, lat, lng, level, source, desc: desc || '', status, createdBy: createdBy || '', imagePath: imagePath || '' });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: e.message });
  }
});

// PUT /api/events/:id/status — 更新状态
app.put('/api/events/:id/status', async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;
    if (!status) return res.status(400).json({ error: 'missing status' });
    const db = await getPool();
    const [r] = await db.query('UPDATE fire_events SET status = ? WHERE id = ?', [status, id]);
    if (r.affectedRows === 0) return res.status(404).json({ error: 'not found' });
    res.json({ id, status });
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: e.message });
  }
});

// DELETE /api/events/:id — 删除事件（同时删 event_risk 中关联记录，若有）
app.delete('/api/events/:id', async (req, res) => {
  try {
    const { id } = req.params;
    if (!id) return res.status(400).json({ error: 'missing id' });
    const db = await getPool();
    try {
      await db.query('DELETE FROM event_risk WHERE event_id = ?', [id]);
    } catch (_) {}
    const [r] = await db.query('DELETE FROM fire_events WHERE id = ?', [id]);
    if (r.affectedRows === 0) return res.status(404).json({ error: 'not found' });
    res.json({ ok: true, id });
  } catch (e) {
    console.error('DELETE /api/events/:id', e);
    res.status(500).json({ error: e.message });
  }
});

// ---------- 事件火势风险（按事件存储，系统自动评估） ----------
function evaluateRisk(level, windValue, humidityValue) {
  const levelScore = level * 28;
  const windScore = (10 - Math.min(10, windValue)) * 3;
  const humidityScore = (10 - Math.min(10, humidityValue)) * 2;
  const riskScore = Math.min(100, Math.round(levelScore + windScore + humidityScore));
  return { riskScore, levelScore, windScore, humidityScore };
}

// GET /api/events/:id/risk — 获取事件风险；若库中无则自动评估并写入后返回
app.get('/api/events/:id/risk', async (req, res) => {
  try {
    const { id } = req.params;
    const db = await getPool();
    const [rows] = await db.query(
      'SELECT event_id, risk_score, level_score, wind_score, humidity_score, wind_value, humidity_value FROM event_risk WHERE event_id = ?',
      [id]
    );
    if (rows && rows.length > 0) {
      const r = rows[0];
      return res.json({
        eventId: r.event_id,
        riskScore: Number(r.risk_score),
        levelScore: Number(r.level_score),
        windScore: Number(r.wind_score),
        humidityScore: Number(r.humidity_score),
        windValue: Number(r.wind_value),
        humidityValue: Number(r.humidity_value),
      });
    }
    const [events] = await db.query('SELECT id, level FROM fire_events WHERE id = ?', [id]);
    if (!events || events.length === 0) return res.status(404).json({ error: 'event not found' });
    const level = Number(events[0].level) || 1;
    const windValue = 4;
    const humidityValue = 5;
    const ev = evaluateRisk(level, windValue, humidityValue);
    await db.query(
      'INSERT INTO event_risk (event_id, risk_score, level_score, wind_score, humidity_score, wind_value, humidity_value) VALUES (?, ?, ?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE risk_score = VALUES(risk_score), level_score = VALUES(level_score), wind_score = VALUES(wind_score), humidity_score = VALUES(humidity_score), wind_value = VALUES(wind_value), humidity_value = VALUES(humidity_value)',
      [id, ev.riskScore, ev.levelScore, ev.windScore, ev.humidityScore, windValue, humidityValue]
    );
    res.json({
      eventId: id,
      riskScore: ev.riskScore,
      levelScore: ev.levelScore,
      windScore: ev.windScore,
      humidityScore: ev.humidityScore,
      windValue,
      humidityValue,
    });
  } catch (e) {
    console.error('GET /api/events/:id/risk', e);
    res.status(500).json({ error: e.message });
  }
});

// ---------- 用户管理（指挥中心发放账号） ----------
// GET /api/admin/users — 已发放账号列表（仅指挥中心账号，不含巡护/处置/观察员）
app.get('/api/admin/users', async (req, res) => {
  try {
    const db = await getPool();
    const [rows] = await db.query(
      "SELECT id, account, name, phone, email, created_at FROM users WHERE role = 'COMMAND' OR role IS NULL OR role = '' ORDER BY id DESC"
    );
    res.json(rows.map(r => ({
      id: r.id,
      account: r.account,
      name: r.name || '',
      phone: r.phone || '',
      email: r.email || '',
      created_at: r.created_at,
    })));
  } catch (e) {
    console.error(e);
    res.status(500).json({ error: e.message });
  }
});

// POST /api/admin/users — 发放账号（账号、密码、被授权人电话、邮箱）
app.post('/api/admin/users', async (req, res) => {
  try {
    const { account, password, name, phone, email } = req.body;
    if (!account || !password) return res.status(400).json({ error: 'account and password required' });
    const db = await getPool();
    await db.query(
      'INSERT INTO users (account, password, name, phone, email, role) VALUES (?, ?, ?, ?, ?, ?)',
      [String(account).trim(), String(password), String(name || '').trim(), String(phone || '').trim(), String(email || '').trim(), 'COMMAND']
    );
    res.json({ ok: true, message: '发放成功' });
  } catch (e) {
    if (e.code === 'ER_DUP_ENTRY') return res.status(400).json({ error: '账号已存在' });
    console.error(e);
    res.status(500).json({ error: e.message });
  }
});

// PUT /api/admin/users/:id — 编辑已发放账号（授权人姓名、电话、邮箱、可选新密码）
app.put('/api/admin/users/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (isNaN(id)) return res.status(400).json({ ok: false, error: 'invalid id' });
    const { name, phone, email, password } = req.body;
    const db = await getPool();
    let result;
    if (password && String(password).trim().length > 0) {
      [result] = await db.query(
        'UPDATE users SET name = ?, phone = ?, email = ?, password = ? WHERE id = ?',
        [String(name || '').trim(), String(phone || '').trim(), String(email || '').trim(), String(password).trim(), id]
      );
    } else {
      [result] = await db.query(
        'UPDATE users SET name = ?, phone = ?, email = ? WHERE id = ?',
        [String(name || '').trim(), String(phone || '').trim(), String(email || '').trim(), id]
      );
    }
    if (result.affectedRows === 0) {
      return res.json({ ok: false, error: '未找到该用户，请刷新列表后重试' });
    }
    res.json({ ok: true, message: '修改成功' });
  } catch (e) {
    console.error('PUT /api/admin/users/:id', e);
    res.json({ ok: false, error: (e.message || '服务器错误') });
  }
});

// POST /api/auth/login — 登录校验（账号密码由指挥中心发放）
app.post('/api/auth/login', async (req, res) => {
  try {
    const { account, password } = req.body;
    if (!account || !password) return res.status(400).json({ ok: false, error: 'account and password required' });
    const db = await getPool();
    const [rows] = await db.query('SELECT id FROM users WHERE account = ? AND password = ?', [String(account).trim(), String(password)]);
    if (rows && rows.length > 0) {
      res.json({ ok: true });
    } else {
      res.json({ ok: false, error: '账号或密码错误' });
    }
  } catch (e) {
    console.error(e);
    res.status(500).json({ ok: false, error: e.message });
  }
});

// ---------- 协同设备（数据库） ----------
// GET /api/devices — 设备列表
app.get('/api/devices', async (req, res) => {
  try {
    const db = await getPool();
    const [rows] = await db.query(
      'SELECT id, name, online, last_heartbeat FROM collab_devices ORDER BY id'
    );
    const list = (rows || []).map(r => ({
      id: r.id,
      name: r.name || '',
      online: Boolean(r.online),
      lastHeartbeat: Number(r.last_heartbeat) || 0,
    }));
    res.json(list);
  } catch (e) {
    console.error('GET /api/devices', e);
    res.status(500).json({ error: e.message });
  }
});

// POST /api/devices — 添加设备（body: { id, name? }）
app.post('/api/devices', async (req, res) => {
  try {
    const { id, name } = req.body;
    const deviceId = String(id || '').trim();
    if (!deviceId) return res.status(400).json({ error: 'id required' });
    const displayName = (name && String(name).trim()) ? String(name).trim() : `设备 ${deviceId}`;
    const db = await getPool();
    await db.query(
      'INSERT INTO collab_devices (id, name, online, last_heartbeat) VALUES (?, ?, 1, ?) ON DUPLICATE KEY UPDATE name = VALUES(name), online = 1, last_heartbeat = VALUES(last_heartbeat)',
      [deviceId, displayName, Date.now()]
    );
    res.json({ ok: true, id: deviceId, name: displayName });
  } catch (e) {
    console.error('POST /api/devices', e);
    res.status(500).json({ error: e.message });
  }
});

// DELETE /api/devices/:id — 移除设备
app.delete('/api/devices/:id', async (req, res) => {
  try {
    const id = String(req.params.id || '').trim();
    if (!id) return res.status(400).json({ error: 'id required' });
    const db = await getPool();
    const [r] = await db.query('DELETE FROM collab_devices WHERE id = ?', [id]);
    if (r.affectedRows === 0) return res.status(404).json({ error: 'not found' });
    res.json({ ok: true });
  } catch (e) {
    console.error('DELETE /api/devices/:id', e);
    res.status(500).json({ error: e.message });
  }
});

// PUT /api/devices/refresh — 刷新心跳（可选：重连时调用以更新各设备 last_heartbeat）
app.put('/api/devices/refresh', async (req, res) => {
  try {
    const db = await getPool();
    const now = Date.now();
    const [rows] = await db.query('SELECT id, online FROM collab_devices ORDER BY id');
    if (!rows || rows.length === 0) return res.json({ ok: true });
    for (let i = 0; i < rows.length; i++) {
      if (!rows[i].online) continue;
      const offset = i * 15000;
      await db.query('UPDATE collab_devices SET last_heartbeat = ? WHERE id = ?', [now - offset, rows[i].id]);
    }
    res.json({ ok: true });
  } catch (e) {
    console.error('PUT /api/devices/refresh', e);
    res.status(500).json({ error: e.message });
  }
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`ForestGuardian API: http://0.0.0.0:${PORT}`);
  console.log('本机访问: http://localhost:' + PORT + '/api/events');
  console.log('从电脑选图：在电脑浏览器打开 → http://localhost:' + PORT + '/upload → 选择电脑里的图片上传');
  console.log('  然后在 App 中点击「从 server 文件夹选择」→ 刷新即可选到');
  console.log('  uploads 目录: ' + UPLOAD_DIR);
});

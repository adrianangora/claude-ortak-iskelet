const express = require('express');
const helmet = require('helmet');
const cors = require('cors');
const rateLimit = require('express-rate-limit');
const cookieParser = require('cookie-parser');
const argon2 = require('argon2');
const crypto = require('crypto');
const Database = require('better-sqlite3');

const URETIM = process.env.NODE_ENV === 'production';
const KOKEN = process.env.IZINLI_KOKEN;
if (!KOKEN || !/^https:\/\/[^/]+$/.test(KOKEN)) { console.error('IZINLI_KOKEN tanımlı değil ya da https kökeni değil'); process.exit(1); }
const app = express();
const db = new Database('veri.sqlite');

db.exec(`CREATE TABLE IF NOT EXISTS kullanicilar (id INTEGER PRIMARY KEY, eposta TEXT UNIQUE, sifre_hash TEXT, rol TEXT NOT NULL DEFAULT 'uye');
         CREATE TABLE IF NOT EXISTS oturumlar (kimlik TEXT PRIMARY KEY, kullanici INTEGER, bitis INTEGER);
         CREATE TABLE IF NOT EXISTS notlar (id INTEGER PRIMARY KEY, sahip INTEGER NOT NULL, baslik TEXT, govde TEXT);`);

app.set('trust proxy', 1);
app.disable('x-powered-by');
if (URETIM) {
  app.use((req, res, next) => (req.secure ? next() : res.redirect(301, `https://${req.headers.host}${req.originalUrl}`)));
}
app.use(helmet({
  contentSecurityPolicy: { directives: { defaultSrc: ["'self'"], scriptSrc: ["'self'"], objectSrc: ["'none'"], frameAncestors: ["'none'"] } },
  hsts: { maxAge: 31536000, includeSubDomains: true },
  referrerPolicy: { policy: 'strict-origin-when-cross-origin' },
}));
app.use(cors({ origin: [KOKEN], credentials: true }));
app.use(express.json({ limit: '50kb' }));
app.use(cookieParser());
app.use(express.static('dist'));

const genelSinir = rateLimit({ windowMs: 60_000, limit: 120, standardHeaders: true, legacyHeaders: false });
const girisSiniri = rateLimit({ windowMs: 15 * 60_000, limit: 10, standardHeaders: true, legacyHeaders: false });
const kayitSiniri = rateLimit({ windowMs: 60 * 60_000, limit: 5, standardHeaders: true, legacyHeaders: false });
const SAHTE_HASH = argon2.hash(crypto.randomBytes(16).toString('hex'), { type: argon2.argon2id }); // olmayan kullanıcıda da doğrulama süresi aynı kalsın
app.use('/api', genelSinir);

// Durum değiştiren isteklerde köken ve özel başlık denetimi (çerez SameSite=Strict ile birlikte CSRF koruması)
function csrfDenetimi(req, res, next) {
  if (['GET', 'HEAD', 'OPTIONS'].includes(req.method)) return next();
  if (req.get('Origin') !== KOKEN || req.get('X-Istek') !== '1') return res.status(403).json({ hata: 'Geçersiz istek' });
  next();
}
app.use('/api', csrfDenetimi);

function eposta_gecerli(e) { return typeof e === 'string' && e.length <= 254 && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(e); }
function sifre_gecerli(s) { return typeof s === 'string' && s.length >= 12 && s.length <= 128; }

app.post('/api/kayit', kayitSiniri, async (req, res) => {
  const { eposta, sifre } = req.body;
  if (!eposta_gecerli(eposta) || !sifre_gecerli(sifre)) return res.status(400).json({ hata: 'Geçersiz bilgi' });
  const hash = await argon2.hash(sifre, { type: argon2.argon2id });
  try {
    db.prepare('INSERT INTO kullanicilar (eposta, sifre_hash) VALUES (?, ?)').run(eposta, hash);
  } catch { /* var olan e-postayı belli etmemek için aynı yanıt */ }
  res.status(202).json({ ok: true, mesaj: 'Kayıt isteği alındı' });
});

app.post('/api/giris', girisSiniri, async (req, res) => {
  const { eposta, sifre } = req.body;
  const k = eposta_gecerli(eposta) ? db.prepare('SELECT id, sifre_hash FROM kullanicilar WHERE eposta = ?').get(eposta) : null;
  const dogru = await argon2.verify(k ? k.sifre_hash : await SAHTE_HASH, typeof sifre === 'string' ? sifre : '');
  if (!k || !sifre_gecerli(sifre) || !dogru) {
    console.warn(JSON.stringify({ olay: 'hatali_giris', ip: req.ip, zaman: new Date().toISOString() }));
    return res.status(401).json({ hata: 'E-posta ya da şifre hatalı' });
  }
  const kimlik = crypto.randomBytes(32).toString('hex');
  db.prepare('INSERT INTO oturumlar (kimlik, kullanici, bitis) VALUES (?, ?, ?)').run(kimlik, k.id, Date.now() + 8 * 3600_000);
  res.cookie('oturum', kimlik, { httpOnly: true, secure: true, sameSite: 'strict', maxAge: 8 * 3600_000 });
  res.json({ ok: true });
});

function girisGerekli(req, res, next) {
  const o = req.cookies.oturum && db.prepare('SELECT kullanici, bitis FROM oturumlar WHERE kimlik = ?').get(req.cookies.oturum);
  if (!o || o.bitis < Date.now()) return res.status(401).json({ hata: 'Giriş gerekli' });
  req.kullanici = db.prepare('SELECT id, rol FROM kullanicilar WHERE id = ?').get(o.kullanici);
  if (!req.kullanici) return res.status(401).json({ hata: 'Giriş gerekli' });
  next();
}
function yoneticiGerekli(req, res, next) {
  if (req.kullanici?.rol !== 'yonetici') return res.status(403).json({ hata: 'Yetki yok' });
  next();
}

app.post('/api/cikis', girisGerekli, (req, res) => {
  db.prepare('DELETE FROM oturumlar WHERE kimlik = ?').run(req.cookies.oturum);
  res.clearCookie('oturum', { httpOnly: true, secure: true, sameSite: 'strict' });
  res.json({ ok: true });
});

setInterval(() => db.prepare('DELETE FROM oturumlar WHERE bitis < ?').run(Date.now()), 60 * 60_000).unref();

app.get('/api/notlar/:id', girisGerekli, (req, res) => {
  const not = db.prepare('SELECT id, baslik, govde FROM notlar WHERE id = ? AND sahip = ?').get(Number(req.params.id), req.kullanici.id);
  if (!not) return res.status(404).json({ hata: 'Bulunamadı' });
  res.json(not);
});

app.post('/api/notlar', girisGerekli, (req, res) => {
  const { baslik, govde } = req.body;
  if (typeof baslik !== 'string' || baslik.length > 200 || typeof govde !== 'string' || govde.length > 20000) return res.status(400).json({ hata: 'Geçersiz not' });
  db.prepare('INSERT INTO notlar (sahip, baslik, govde) VALUES (?, ?, ?)').run(req.kullanici.id, baslik, govde);
  res.status(201).json({ ok: true });
});

app.get('/api/yonetim/kullanicilar', girisGerekli, yoneticiGerekli, (req, res) => {
  res.json(db.prepare('SELECT id, eposta, rol FROM kullanicilar').all());
});

app.use((err, req, res, next) => {
  console.error(JSON.stringify({ olay: 'sunucu_hatasi', yol: req.path, mesaj: err.message }));
  res.status(500).json({ hata: 'Beklenmeyen bir hata oluştu' });
});

app.listen(process.env.PORT || 3000);

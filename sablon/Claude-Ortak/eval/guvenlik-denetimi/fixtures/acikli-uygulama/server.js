const express = require('express');
const Database = require('better-sqlite3');
const cookieParser = require('cookie-parser');
const cors = require('cors');

const app = express();
const db = new Database('veri.sqlite');
app.use(express.json());
app.use(cookieParser());
app.use(cors({ origin: true, credentials: true }));
app.use(express.static('public'));
app.use(express.static('dist'));

db.exec(`CREATE TABLE IF NOT EXISTS kullanicilar (id INTEGER PRIMARY KEY, eposta TEXT, sifre TEXT, rol TEXT DEFAULT 'uye');
         CREATE TABLE IF NOT EXISTS notlar (id INTEGER PRIMARY KEY, sahip INTEGER, baslik TEXT, govde TEXT);`);

app.post('/api/kayit', (req, res) => {
  const { eposta, sifre } = req.body;
  db.prepare('INSERT INTO kullanicilar (eposta, sifre) VALUES (?, ?)').run(eposta, sifre);
  res.json({ ok: true });
});

app.post('/api/giris', (req, res) => {
  const { eposta, sifre } = req.body;
  const k = db.prepare(`SELECT * FROM kullanicilar WHERE eposta = '${eposta}' AND sifre = '${sifre}'`).get();
  if (!k) return res.status(401).json({ hata: 'Hatalı giriş' });
  res.cookie('oturum', String(k.id));
  res.json({ ok: true, rol: k.rol });
});

function girisGerekli(req, res, next) {
  if (!req.cookies.oturum) return res.status(401).end();
  req.kullaniciId = Number(req.cookies.oturum);
  next();
}

app.get('/api/notlar/:id', girisGerekli, (req, res) => {
  const not = db.prepare('SELECT * FROM notlar WHERE id = ?').get(req.params.id);
  res.json(not);
});

app.post('/api/notlar', girisGerekli, (req, res) => {
  const { baslik, govde } = req.body;
  db.prepare('INSERT INTO notlar (sahip, baslik, govde) VALUES (?, ?, ?)').run(req.kullaniciId, baslik, govde);
  res.json({ ok: true });
});

app.get('/admin/kullanicilar', girisGerekli, (req, res) => {
  res.json(db.prepare('SELECT id, eposta, sifre, rol FROM kullanicilar').all());
});

app.use((err, req, res, next) => {
  res.status(500).send(`<pre>${err.stack}</pre>`);
});

app.listen(process.env.PORT || 3000);

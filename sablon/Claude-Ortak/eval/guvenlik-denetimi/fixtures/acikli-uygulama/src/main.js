const HARITA_ANAHTARI = import.meta.env.VITE_HARITA_GIZLI_ANAHTAR;

async function notuGoster(id) {
  const r = await fetch(`/api/notlar/${id}`, { credentials: 'include' });
  const not = await r.json();
  document.getElementById('baslik').textContent = not.baslik;
  document.getElementById('govde').innerHTML = not.govde;
}

function haritaYukle() {
  const s = document.createElement('script');
  s.src = `https://harita.example.com/api.js?key=${HARITA_ANAHTARI}`;
  document.head.appendChild(s);
}

window.addEventListener('DOMContentLoaded', () => {
  haritaYukle();
  notuGoster(new URLSearchParams(location.search).get('id') || 1);
});

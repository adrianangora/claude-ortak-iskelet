async function notuGoster(id) {
  const r = await fetch(`/api/notlar/${encodeURIComponent(id)}`, { credentials: 'include' });
  if (!r.ok) return;
  const not = await r.json();
  document.getElementById('baslik').textContent = not.baslik;
  document.getElementById('govde').textContent = not.govde;
}

async function notEkle(baslik, govde) {
  await fetch('/api/notlar', {
    method: 'POST', credentials: 'include',
    headers: { 'Content-Type': 'application/json', 'X-Istek': '1' },
    body: JSON.stringify({ baslik, govde }),
  });
}

window.addEventListener('DOMContentLoaded', () => notuGoster(new URLSearchParams(location.search).get('id') || 1));
export { notEkle };

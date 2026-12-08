// Nova TV Premium - service worker de la app del hijo (instalacion y recordatorios de saldo)
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (e) => e.waitUntil(self.clients.claim()));
self.addEventListener("fetch", () => {}); // red normal

async function cfg() {
  const cache = await caches.open("nova-config");
  const r = await cache.match("/__nova_cfg");
  return r ? r.json() : null;
}

async function checkSaldo() {
  const c = await cfg();
  if (!c || !c.token) return;
  const r = await fetch(`${c.url}/rest/v1/rpc/nova_kid_info`, {
    method: "POST",
    headers: { "Content-Type": "application/json", apikey: c.key, Authorization: `Bearer ${c.key}` },
    body: JSON.stringify({ p_token: c.token })
  });
  if (!r.ok) return;
  const info = await r.json();
  const left = info.service_until_ms ? info.service_until_ms - info.server_time_ms : 0;
  const level = left <= 0 ? "0" : left < 86400000 ? "1" : left < 2 * 86400000 ? "2" : "ok";

  // no repetir el mismo aviso para el mismo vencimiento
  const cache = await caches.open("nova-config");
  const key = `/__nova_aviso_${info.service_until_ms || 0}_${level}`;
  if (level === "ok" || await cache.match(key)) return;
  await cache.put(key, new Response("1"));

  const body = {
    "2": "Te quedan menos de 2 días de servicio. ¡Junta tus créditos!",
    "1": "Te queda menos de 1 día de servicio. Envía tu vale para no quedarte sin tele.",
    "0": "Tu servicio está suspendido. Envía un vale para reactivarlo."
  }[level];
  await self.registration.showNotification("Nova TV Premium", { body, icon: "icon-192.png", badge: "icon-192.png", tag: "nova-saldo" });
}

self.addEventListener("periodicsync", (e) => { if (e.tag === "nova-saldo") e.waitUntil(checkSaldo()); });
self.addEventListener("notificationclick", (e) => {
  e.notification.close();
  e.waitUntil(self.clients.matchAll({ type: "window" }).then((ws) => ws.length ? ws[0].focus() : self.clients.openWindow("hijo.html")));
});

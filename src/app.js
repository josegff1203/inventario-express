const express = require('express')
const app = express()
const products = [
  { id: 1, name: 'Arroz', stock: 25 },
  { id: 2, name: 'Aceite', stock: 10 }
]
app.get('/health', (_, res) => res.json({
  status: 'ok',
  message: 'Sistema de inventario activo',
  revision: process.env.APP_REVISION || 'local'
}))
app.get('/products', (_, res) => res.json(products))
app.get('/', (_, res) => res.send(`<!doctype html><html lang="es"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Inventario Express</title>
<style>body{margin:9vh auto;padding:1em;max-width:38rem;font:18px system-ui;color:#173454;background:#edf6f4}
table{width:100%;border-collapse:collapse;background:white}td,th{padding:1em;text-align:left;border-bottom:1px solid #cee2df}
a{color:#006c5e;margin-right:1em}</style>
<h1>Inventario Express</h1><p>Existencias en bodega</p>
<table><tr><th>ID</th><th>Producto</th><th>Unidades</th></tr>
${products.map(p => `<tr><td>${p.id}</td><td>${p.name}</td><td>${p.stock}</td></tr>`).join('')}
</table><p><a href="/health">Estado del sistema</a><a href="/products">Consultar JSON</a></p></html>`))
app.use((_, res) => res.status(404).json({ error: 'Ruta inexistente' }))
if (require.main === module) app.listen(Number(process.env.PORT || 3000))
module.exports = app

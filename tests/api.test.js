const test = require('node:test')
const assert = require('node:assert/strict')
const { IncomingMessage, ServerResponse } = require('node:http')
const { Duplex } = require('node:stream')
const { once } = require('node:events')
const app = require('../src/app')

// Captura la respuesta HTTP completa sin reservar un puerto TCP.
async function get(url, status = 200) {
  const chunks = []
  const socket = new Duplex({
    read() {},
    write(chunk, _, done) { chunks.push(chunk); done() }
  })
  const req = Object.assign(new IncomingMessage(socket), {
    method: 'GET', url, httpVersion: '1.1', httpVersionMajor: 1, httpVersionMinor: 1
  })
  const res = new ServerResponse(req)
  res.assignSocket(socket)
  const finished = once(res, 'finish')
  app(req, res)
  await finished
  socket.destroy()
  assert.equal(res.statusCode, status)
  const body = Buffer.concat(chunks).toString().split('\r\n\r\n')[1]
  if (url === '/') return body
  assert.match(res.getHeader('content-type'), /application\/json/)
  return JSON.parse(body)
}
test('GET /health devuelve 200 y el mensaje esperado', async () => {
  assert.deepEqual(await get('/health'), {
    status: 'ok', message: 'Sistema de inventario activo', revision: 'local'
  })
})
test('GET /products devuelve arroz y aceite con su stock', async () => {
  assert.deepEqual(await get('/products'), [
    { id: 1, name: 'Arroz', stock: 25 }, { id: 2, name: 'Aceite', stock: 10 }
  ])
})
test('GET / muestra los dos productos', async () => {
  assert.match(await get('/'), /Inventario Express.*Arroz.*Aceite/s)
})
test('Una ruta inexistente devuelve 404', async () => {
  assert.equal((await get('/otra', 404)).error, 'Ruta inexistente')
})

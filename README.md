# Inventario Express

## Despliegue en AWS EC2

El flujo real de CI/CD se encuentra en `.github/workflows/deploy.yml` y la infraestructura en `infra/ec2.yml`. La guía completa de creación, verificación y evidencias está en [docs/despliegue-ec2.md](docs/despliegue-ec2.md). El Jenkinsfile y los scripts `scripts/stage.sh` de la tarea anterior siguen siendo una demostración local y simulada.

API de consulta con datos fijos. Requisitos del agente local macOS o Linux: Git, Node.js 24 con npm, shell POSIX y Docker para construir la imagen real. Ejecutar desde la raíz del repositorio.

Si recibiste el ZIP, descomprímelo y entra en inventario-express. Si Git indica que falta el repositorio, recupera el historial desde la carpeta superior con `git clone historial.bundle inventario-recuperado` y trabaja en inventario-recuperado.

## Ejecución manual

```sh
npm ci
npm test
npm start
```

Abre http://localhost:3000 o desde otra terminal ejecuta:

```sh
curl http://localhost:3000/health
curl http://localhost:3000/products
```

Se esperan estado ok y mensaje «Sistema de inventario activo», y dos productos (Arroz 25, Aceite 10). Detén el servidor con Ctrl+C. Las pruebas usan objetos HTTP de Node en memoria.

## Flujo completo

Trabaja con los cambios confirmados en Git. Elige una opción:

```sh
sh scripts/local.sh
# Sin motor Docker:
SIMULAR_DOCKER=true sh scripts/local.sh
```

Ambos modos simulan el despliegue. El primero ejecuta npm ci, pruebas, empaquetado e imagen real después de validar la sintaxis. El segundo imprime el comando Docker. Consulta evidence/deploy.txt. Una etapa fallida detiene la secuencia. Para probar la imagen construida realmente:

```sh
docker run --rm -p 127.0.0.1:3000:3000 inventario-express:$(git rev-parse HEAD)
```

## Jenkins local en macOS

1. Con Homebrew disponible, ejecuta `brew install jenkins-lts` y `brew services start jenkins-lts`. Abre http://localhost:8080, desbloquea con la clave indicada en pantalla e instala Pipeline y Git. Comprueba que el agente tenga git, node, npm y docker en su PATH. Inicia Docker Desktop para el modo real.
2. Para acceder al repositorio local sin habilitar rutas file en Jenkins, abre otra terminal en la raíz del proyecto y ejecuta `git daemon --reuseaddr --export-all --listen=127.0.0.1 --port=9418 --base-path="$(dirname "$PWD")" "$PWD"`. Mantén la terminal abierta. Solo se sirve la copia local en modo lectura. El controlador y el agente deben estar en el mismo Mac, fuera de contenedores.
3. Crea una tarea Pipeline. En Pipeline script from SCM selecciona Git, URL `git://127.0.0.1:9418/inventario-express`, rama `*/main`, Script Path `Jenkinsfile`. Si recuperaste el historial, sustituye inventario-express por el nombre de la carpeta. Guarda y ejecuta Build Now. El primer intento usa Docker real. Una vez cargado el Jenkinsfile, Build with Parameters permite seleccionar SIMULAR_DOCKER.
4. Consulta Console Output y los artefactos. Tras la primera ejecución Jenkins consulta cambios cada cinco minutos. Para comprobarlo, modifica README.md y ejecuta `git add README.md` y `git commit -m "Actualizar documentación"`. Las ejecuciones automáticas usan el valor predeterminado. Detén git daemon con Ctrl+C al terminar y Jenkins con `brew services stop jenkins-lts`.

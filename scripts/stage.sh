#!/bin/sh
set -eu
rev=$(git rev-parse HEAD)
tag=inventario-express:$rev
mode=${SIMULAR_DOCKER:-false}
mkdir -p evidence
case "$1" in
  validate)
    rm -f evidence/image.txt evidence/deploy.txt
    echo "Commit $rev"
    for f in src/*.js tests/*.js scripts/*.js; do node --check "$f"; done
    echo "Sintaxis correcta" ;;
  install) npm ci --no-audit --no-fund ;;
  test) npm test ;;
  build) npm run build ;;
  image)
    test -s dist/app.js && test -s Dockerfile || exit 1
    if [ "$mode" = true ]; then
      echo "SIMULACIÓN | docker build -t $tag ."
      echo "No se generó una imagen local."
    else
      docker build -t "$tag" .
      docker image inspect --format '{{.Id}}' "$tag"
    fi
    echo "$tag $mode" > evidence/image.txt ;;
  deploy)
    test "$(cat evidence/image.txt)" = "$tag $mode"
    {
      echo "DESPLIEGUE SIMULADO | ambiente de pruebas"
      echo "Versión: $tag"
      echo "Docker simulado: $mode | Ejecución: ${BUILD_NUMBER:-local}"
      date -u '+%Y-%m-%d %H:%M:%S UTC'
    } > evidence/deploy.txt
    cat evidence/deploy.txt ;;
  *) exit 2 ;;
esac

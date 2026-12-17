pipeline {
  agent any
  options { disableConcurrentBuilds() }
  triggers { pollSCM('H/5 * * * *') }
  parameters {
    booleanParam(name: 'SIMULAR_DOCKER', defaultValue: false, description: 'Solo imprimir el comando de construcción')
  }
  stages {
    stage('Validación del código') { steps { sh 'sh scripts/stage.sh validate' } }
    stage('Instalación de dependencias') { steps { sh 'sh scripts/stage.sh install' } }
    stage('Pruebas') { steps { sh 'sh scripts/stage.sh test' } }
    stage('Construcción del proyecto') { steps { sh 'sh scripts/stage.sh build' } }
    stage('Imagen Docker') { steps { sh 'sh scripts/stage.sh image' } }
    stage('Despliegue simulado') {
      steps {
        sh 'sh scripts/stage.sh deploy'
        archiveArtifacts artifacts: 'evidence/*.txt', fingerprint: true
      }
    }
  }
}

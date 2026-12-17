# Despliegue automático de Inventario Express en EC2

## Arquitectura

```text
Push a main -> GitHub Actions -> npm test + build -> imagen Docker -> Amazon ECR
                                                 -> SSM Run Command -> EC2 + Docker
                                                                         |
Internet -> HTTP puerto 80 -> IP pública --------------------------------+
```

La plantilla `infra/ec2.yml` crea una instancia Amazon Linux 2023 en una subred pública, un repositorio ECR, un grupo de seguridad que expone únicamente HTTP (80), y roles IAM. La instancia obtiene imágenes de ECR y recibe órdenes por Systems Manager (SSM); no necesita acceso SSH. GitHub Actions obtiene credenciales temporales mediante OIDC, restringidas a este repositorio y a la rama `main`. La aplicación expone `/`, `/products` y `/health`.

AWS documenta la [restricción de confianza OIDC al repositorio y rama](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_create_for-idp_oidc.html), el [agente SSM preinstalado en Amazon Linux 2023](https://docs.aws.amazon.com/systems-manager/latest/userguide/ami-preinstalled-agent.html) y la [instalación de Docker en Amazon Linux 2023](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-docker.html).

## Preparación de las cuentas

1. Crear una cuenta AWS. El repositorio público es [josegff1203/inventario-express](https://github.com/josegff1203/inventario-express). En AWS, elegir una región y una VPC con subred pública y salida a Internet. Anotar `VPC_ID`, `SUBNET_ID` y `REGION`. La cuenta AWS requiere permisos para crear CloudFormation, EC2, IAM, ECR y grupos de seguridad.
2. Desde [AWS CloudShell](https://console.aws.amazon.com/cloudshell/) o un equipo con AWS CLI autenticado, colocar el archivo `infra/ec2.yml` y ejecutar (sustituir los valores):

   ```sh
   aws cloudformation deploy \
     --region REGION \
     --stack-name inventario-express \
     --template-file infra/ec2.yml \
     --capabilities CAPABILITY_IAM \
     --parameter-overrides \
       GitHubOwner=josegff1203 GitHubRepo=inventario-express GitHubBranch=main \
       VpcId=VPC_ID PublicSubnetId=SUBNET_ID
   ```

   Si la cuenta ya tiene el proveedor OIDC `token.actions.githubusercontent.com`, añadir `ExistingOidcProviderArn=ARN_EXISTENTE`. El nombre `inventario-express` de ECR debe estar libre en la región. La plantilla crea recursos con costo, en particular la instancia y la IPv4 pública. Revisar los precios de la región antes de dejarla encendida.

3. Obtener los valores de salida:

   ```sh
   aws cloudformation describe-stacks \
     --region REGION --stack-name inventario-express \
     --query 'Stacks[0].Outputs[].[OutputKey,OutputValue]' --output table
   ```

4. En GitHub, abrir **Settings → Secrets and variables → Actions → Variables** y agregar:

   | Variable | Valor |
   | --- | --- |
   | `AWS_REGION` | Región elegida, por ejemplo `us-east-1` |
   | `AWS_ROLE_ARN` | Salida `DeploymentRoleArn` |
   | `EC2_INSTANCE_ID` | Salida `InstanceId` |
   | `ECR_REPOSITORY` | Salida `EcrRepository` |

   Esperar a que la instancia aparezca como **managed node** en Systems Manager. El primer inicio instala Docker mediante user data.

5. Publicar el proyecto desde la carpeta `inventario-express`:

   ```sh
   git remote add origin https://github.com/josegff1203/inventario-express.git
   git push -u origin main
   ```

   La publicación en `main` dispara `.github/workflows/deploy.yml`. También se puede usar **Actions → Probar y desplegar en EC2 → Run workflow**. GitHub debe tener Actions habilitado. Si todavía faltan variables de AWS, el flujo realiza las pruebas y omite el despliegue; volver a ejecutarlo manualmente cuando estén configuradas.

## Verificación y evidencia

El flujo instala dependencias, ejecuta pruebas, construye una imagen identificada por el SHA del commit, la publica en ECR y ordena su ejecución en EC2 mediante SSM. El script del servidor revisa `/health` y, si la nueva versión falla, reinicia el contenedor anterior. El flujo comprueba además `/health` y `/products` desde la IP pública y confirma que `revision` coincide con el SHA enviado. Una ejecución exitosa imprime la URL, el SHA y el ID del comando SSM en el resumen de GitHub Actions. El artefacto `evidencia-ec2-N` guarda la salida del despliegue.

Para la entrega, guardar capturas legibles de:

- CloudFormation con estado `CREATE_COMPLETE` y salidas `PublicUrl` e `InstanceId`.
- La ejecución exitosa de GitHub Actions, sus etapas y el artefacto de evidencia.
- La instancia EC2 en ejecución y el comando SSM exitoso.
- El navegador con `PublicUrl` y la respuesta de `PublicUrl/health`.

Completar estos datos **después** del despliegue real:

| Entregable | Valor |
| --- | --- |
| Repositorio | https://github.com/josegff1203/inventario-express |
| Aplicación pública | Pendiente de crear la cuenta AWS y desplegar |
| Ejecución de Actions | Pendiente |
| ID de instancia y región | Pendiente |

Para la exposición, mostrar la arquitectura anterior, la plantilla de EC2/IAM/ECR, una ejecución de Actions y la aplicación pública. Repartir entre todos los integrantes una parte de la explicación y la demostración; cada integrante debe poder explicar cómo se actualiza la versión tras un `push`.

## Validación local realizada

`npm test` pasó 4 pruebas; `npm run build` generó y verificó `dist/app.js`. Se comprobó la sintaxis YAML y Bash de la infraestructura y del flujo. Esto valida la preparación local; la creación de recursos, el `push` a ECR y la comprobación pública siguen pendientes de contar con las cuentas.

## Operación

Una instancia EC2 puede cambiar de IP pública al detenerse y arrancar. Consultar de nuevo la salida de EC2 y el resumen del último flujo; para un enlace estable, asociar una Elastic IP o un dominio. Este ejemplo usa HTTP para una actividad académica; antes de recibir datos reales, añadir un dominio y TLS. La aplicación actual usa datos fijos y no persiste cambios.

Para detener los costos al terminar la actividad, eliminar la pila de CloudFormation. Antes de ello, vaciar el repositorio ECR (o habilitar borrado forzoso); guardar primero las evidencias necesarias.

# IAC repository for SARA Application

Mientras que Docker Compose le dice a Docker cómo levantar los contenedores en tu máquina local, **Terraform** (Infrastructure as Code o IaC) crea y configura todos los recursos de AWS (redes, servidores, bases de datos, permisos) donde esos contenedores van a vivir.

---

### ¿Cómo se aplica Terraform para los tres contenedores y sus bases de datos?

Para el caso específico de tus tres proyectos y servicios asociados (`sara_app`, `sara_api`, `sara_rag`, Postgres y Neo4j), Terraform automatiza todo el aprovisionamiento en AWS siguiendo este enfoque:

1. **Crea la Red (VPC y Subredes):** Configura el aislamiento de red para que tus bases de datos no estén expuestas a internet, pero sí accesibles por los contenedores.
2. **Crea la Base de Datos (RDS PostgreSQL):** Despliega el motor de Postgres con la extensión `pgvector` ya lista.
3. **Crea el Cómputo (ECS o EC2):**
* Si usas **AWS ECS (Fargate)**, Terraform define las tareas usando las imágenes de tus contenedores.
* Si usas una **Instancia EC2**, Terraform crea la máquina virtual, le instala Docker automáticamente y puede copiar o levantar tu infraestructura.


4. **Gestiona los Secretos:** Configura de forma segura las credenciales y variables de entorno para que el RAG y la API se conecten a las bases de datos.

---

### ¿Es Terraform la mejor manera?

**Sí, es el estándar de la industria** para entornos profesionales (DevOps). Te da ventajas clave:

* **Reproducibilidad:** Si algo falla o quieres replicar el ambiente en producción y pruebas, ejecutas un comando y se despliega idéntico.
* **Control de versiones:** Sabes exactamente qué infraestructura tienes escrita en código.

Sin embargo, hay que ser honestos con la curva de aprendizaje: **si es tu primera vez en AWS**, escribir todo el código de Terraform desde cero para red, balanceadores, ECS y bases de datos puede ser un poco complejo.

---

### ¿Cómo dar los primeros pasos con Terraform aquí?

Una estrategia recomendada para empezar sin frustrarte es **comenzar por la infraestructura base** (red y base de datos con Terraform) y manejar el despliegue de los contenedores de forma directa o asistida.

1. **Definir el Proveedor y la Red:** Paso 1.
Escribes un archivo `main.tf` configurando el proveedor de AWS y creando la VPC junto con sus subredes públicas y privadas.


2. **Aprovisionar AWS RDS (Postgres):** Paso 2.
Agregas a tu código de Terraform el recurso `aws_db_instance` para que AWS levante automáticamente tu base de datos PostgreSQL con soporte para pgvector.


3. **Configurar el Cómputo (ECS / Fargate o EC2):** Paso 3.
Mediante recursos de Terraform para ECS (o definiendo una instancia EC2 única si prefieres mantener la simplicidad de tu Docker Compose local), conectas tus imágenes de Docker a la infraestructura creada.


# Estructura Modular Recomendada
Vamos a separar el código en los siguientes archivos dentro de una misma carpeta de Terraform:

* **providers.tf**: Configuración del proveedor de AWS y versión de Terraform.

* **variables.tf**: Definición de todas las variables de configuración personalizables (región, tipo de instancia, rangos de red, etc.).

* **terraform.tfvars**: Los valores reales de esas variables (ideal para no hardcodear y no subir contraseñas/datos sensibles si usas .gitignore).

* **network.tf**: Recursos de red (VPC, Subnet, Internet Gateway y tablas de ruteo).

* **security.tf**: Reglas de firewall (Security Groups).

* **compute.tf**: Creación de la instancia EC2 y el script de automatización (user_data).

* **outputs.tf**: Datos útiles que Terraform devuelve al finalizar (IP pública, comandos de conexión).# 
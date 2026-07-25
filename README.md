# Centro Médico UNI — Sistema de Gestión

Sistema de gestión para el centro médico de la Universidad Nacional de Ingeniería (UNI), entregado como aplicación de **escritorio** y como aplicación **web**, ambas sobre la misma base de datos.

## Problem

El centro médico de la UNI gestiona citas, atenciones, recetas y stock de medicamentos para los estudiantes. Hacerlo en papel o en hojas de cálculo dispersa la información y no deja trazabilidad de quién atendió, qué se recetó ni cómo se movió el stock. Este sistema centraliza todo el flujo —del agendamiento del estudiante a la entrega del medicamento en farmacia— con roles diferenciados y una única fuente de datos compartida entre el escritorio y la web.

## Tech Stack

`Java 21` `Spring Boot 3.2` `Spring Security + JWT` `React 18` `Swing (FlatLaf)` `SQL Server 2022` `Docker Compose` `Caddy (HTTPS)` `n8n` `Nginx` `Maven`

## Features

- **Cuatro roles** con menú y permisos propios (autorización por JWT + `@PreAuthorize`): **Estudiante**, **Doctor**, **Admin** y **Farmacia**.
- **Agendamiento sobre horarios reales**: el doctor publica su disponibilidad, el sistema la parte en *slots* de 30 min y el estudiante reserva sobre los libres; los ocupados se bloquean al instante.
- **Atención médica** con búsqueda de diagnósticos **CIE-10** (autocompletado), receta con medicamentos/dosis/duración y comentarios.
- **Flujo receta → farmacia → stock**: al atender se genera una receta pendiente; farmacia ve el detalle, confirma la entrega y el stock se descuenta automáticamente (con vista previa "stock actual → stock después").
- **Gestión de stock** con estados NORMAL / BAJO / AGOTADO y auditoría de movimientos; los medicamentos sin stock no se pueden recetar.
- **Receta en PDF** (openhtmltopdf) descargable por el estudiante y **notificación por correo** opcional vía n8n.
- **Misma base de datos** (SQL Server) para el escritorio y la web: lo que hace uno se ve en el otro.
- **Documentación de la API** en Swagger UI y **colección Postman** lista para probar.

## Screenshots

**Inicio de sesión** — branding institucional UNI y credenciales de prueba a la vista:

![Login](docs/img/login.jpg)

**Admin · Gestión de pacientes** — listado de estudiantes con búsqueda y filtro por carrera:

![Panel de administración — pacientes](docs/img/admin_pacientes.jpg)

**Estudiante · Horarios disponibles** — médicos por especialidad y día, con los slots libres de 30 minutos:

![Horarios disponibles](docs/img/estudiante_horarios.jpg)

**Estudiante · Mis citas** — la cita recién agendada queda como PENDIENTE:

![Mis citas del estudiante](docs/img/estudiante_mis_citas.jpg)

**Doctor · Atender cita** — búsqueda de diagnóstico CIE-10 y receta:

![Atención médica con CIE-10](docs/img/doctor_atencion_cie10.jpg)

**Farmacia · Detalle de receta** — descuento de stock previsualizado antes de confirmar la entrega:

![Detalle de receta en farmacia](docs/img/farmacia_receta_detalle.jpg)

**Farmacia · Gestión de stock** — estados de inventario y auditoría de movimientos:

![Gestión de stock](docs/img/farmacia_gestion_stock.jpg)

## Installation

### Opción recomendada — Docker (toda la versión web en un comando)

Requiere Docker y Docker Compose. Levanta SQL Server + backend + frontend + Caddy (HTTPS) + n8n:

```bash
git clone https://github.com/Hector-0-0/Centro-medico-system.git
cd Centro-medico-system

# Dominio para el certificado de Caddy (en local, localhost)
cp .env.example .env
echo "DOMAIN=localhost" > .env

docker compose up -d --build
docker compose logs -f backend      # espera a "Base de datos SQL Server inicializada"
```

| Servicio | URL |
|----------|-----|
| Frontend (React, vía Caddy) | https://localhost |
| API REST (Spring Boot) | http://localhost:8080 |
| Swagger UI | http://localhost:8080/swagger-ui.html |
| Editor n8n | http://localhost:5678 (admin / admin) |
| SQL Server | localhost:1433 (sa / `Rodrigo3%`) |

> En local, Caddy usa su CA interna, así que el navegador mostrará una advertencia de certificado en `https://localhost`. Es esperado: acéptala para continuar (en Chrome, con la página de advertencia enfocada, escribe `thisisunsafe`).

Detener / limpiar:

```bash
docker compose down          # conserva los datos
docker compose down -v       # borra también el volumen de la BD
```

La base de datos se crea y siembra sola en el primer arranque (`config/DataInitializer.java` ejecuta `backend/src/main/resources/init_db.sql`). El esquema documentado está en [`docs/esquema-bd.sql`](docs/esquema-bd.sql) y el modelo de dominio en el [diagrama de clases](docs/diagrama-clases.md).

### Ejecución manual (sin Docker)

<details>
<summary>Requisitos: Java 21 · Node 18+ · SQL Server accesible en localhost:1433</summary>

```bash
# Backend (crea y siembra la BD al arrancar)
cd backend && ./mvnw spring-boot:run

# Frontend
cd frontend && npm install && npm start   # http://localhost:3000

# Escritorio (Java 21 + Swing)
cd desktop && mvn clean compile && mvn exec:java
```

Si tu contraseña local de SQL Server (`sa`) difiere, cámbiala en
`backend/src/main/resources/application.properties` **y** en la configuración del escritorio.
</details>

## Usage

Credenciales de prueba (texto plano, sembradas en `init_db.sql`):

| Rol | Usuario | Contraseña |
|-----|---------|-----------|
| Admin | `ADM001` | `adm123` |
| Doctor | `70123456` | `pass123` |
| Estudiante | `202000154A` | `1234` |
| Farmacia | `FAR001` | `far123` |

Flujo de demostración de punta a punta:

1. **Doctor** publica su disponibilidad (Disponibilidad → se generan los slots).
2. **Estudiante** entra a *Horarios*, reserva un slot libre e indica el motivo.
3. **Doctor** ve la cita como PENDIENTE, la atiende: agrega diagnóstico CIE-10, receta y comentarios.
4. **Farmacia** ve la receta pendiente, revisa el detalle y confirma la entrega → el stock se descuenta.
5. **Estudiante** descarga la receta en PDF (y recibe el correo si n8n está activo).

Para probar la API directamente, importa [`docs/postman-collection.json`](docs/postman-collection.json) en Postman: ejecuta primero *Auth › Login* (guarda el token solo) y luego cualquier petición.

La app de escritorio (Java Swing) replica el mismo dominio y datos; su guía propia está en [`desktop/README.md`](desktop/README.md).

## Demo

No hay una instancia pública permanente (el proyecto es una demo de curso). La guía para desplegarlo en un servidor con dominio y HTTPS automático está en [`DEPLOY.md`](DEPLOY.md).

## Author

Héctor David Flores Sánchez — [LinkedIn](https://www.linkedin.com/in/héctor-david-flores-sánchez-76b636354/) · [Portfolio](https://hector-0-0.github.io/) · [Email](mailto:hector.d.flores.s@gmail.com)
